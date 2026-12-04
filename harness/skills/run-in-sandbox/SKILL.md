---
name: run-in-sandbox
description: "Run untrusted code, a third-party binary or its MCP server without network or access to host secrets: hardened container, or seatbelt for macOS binaries. Use when an agent must run what it wrote, a foreign repository, a downloaded tool or MCP server, or when execution isolation comes up. (FR: bac a sable, binaire tiers)"
---

# Run in sandbox

An agent that writes code eventually wants to RUN it: compile, test, run a script, replay an unknown repo. Running
it on the agent's host is the dangerous default: the code then inherits all the runtime's rights (reading secrets,
network, other workspaces). The sandbox sets a frontier: untrusted code runs in a hardened container that sees only
a disposable working folder, without network, without rights, and which disappears at the end.

The house rule fits in one sentence: **code of uncertain origin never touches the host.**

## When to use it

- An agent GENERATED code and wants to run it to see if it works.
- Replay, test or measure a FOREIGN repo (unknown dependencies, install scripts).
- Run a command whose origin or effect is uncertain.
- Hook the execution step of the compute plan (see below).

When NOT to use it: code that YOU wrote and reviewed in this repo, under the house guards, does not need the
sandbox (it would pay a slowness for nothing). The sandbox is for what we cannot review by hand: generated,
foreign, provided.

## The pattern

Three files, in `sandbox/`:

| file | role |
|---|---|
| `sandbox/Dockerfile` | a MINIMAL image (busybox base, non-root user, no superfluous tooling) |
| `sandbox/run.sh` | the wrapper that launches a command in a hardened container |
| `sandbox/isolation-witness.sh` | the witness that PROVES isolation by three measured cases |

The flow:

1. The caller creates a DISPOSABLE and DEDICATED working folder (a tmp), and places the job inputs there.
2. `run.sh --scope <this folder> -- <command>` launches the command in the container. Only this folder is
   mounted read-write (on `/work`); nothing else of the host is visible.
3. The command returns its exit code; its artifacts are read back in the scope folder.
4. The container is destroyed (`--rm`). Only the content of the scope remains.

```
tmp=$(mktemp -d "$HOME/.cache/<produit>/job.XXXXXX")   # un scope jetable, sous un chemin monte
./sandbox/run.sh --scope "$tmp" -- sh -c 'votre commande non fiable ici'
#   --reseau to open the network (closed by default)
#   --memory / --pids / --cpus to bound the resources
#   --constat to see the exact docker command, without running anything
```

From an installed copy of this skill, the three files live in `<HARNESS_ROOT>/sandbox/`.

## macOS binaries and MCP servers: the seatbelt engine

A Linux container cannot run a macOS binary. Without this engine, a downloaded macOS tool runs with all the user's
rights, on a machine that holds keys and keyrings (measured on 2026-10-25: seven third-party CLIs tried that way).
`--moteur seatbelt` (or `SANDBOX_MOTEUR=seatbelt`) runs the command under `sandbox-exec`, behind the same interface:

```
S=$(mktemp -d "$HOME/.cache/<produit>/job.XXXXXX"); cp <inputs> "$S"/
<HARNESS_ROOT>/sandbox/run.sh --moteur seatbelt --scope "$S" --lecture <dossier du binaire> -- <binaire> <args>
```

| guarantee | how |
|---|---|
| no network | `(deny network*)`, open with `--reseau` |
| host secrets unreadable | no file CONTENT under `/Users`, `/Volumes`, `/private/tmp`, `/private/var/tmp`, `/private/var/folders` (names stay visible) |
| single write point | no write outside the scope; the scope is the current folder, `HOME` and `TMPDIR` |
| no keychain | the security mach services are denied |
| no inherited secret | empty environment (`env -i`): the caller's variables may carry keys |
| read-only extras | `--lecture <dir>` (repeatable) for a binary stored outside the scope |

Its limit is part of the contract: no memory, process or CPU bound, and the kernel and user are the host's. It is a
file and network frontier, not a separate machine; for frankly hostile code, take the microVM tier below.

An MCP server speaks on stdin: add `--stdin` and register the wrapper itself as the server command, the binary after
`--` (arguments: `--moteur seatbelt --stdin --scope <dir> --lecture <dir> -- <binaire> mcp ...`). Measured on
2026-10-25: a third-party PDF tool's MCP server answered `tools/list` and opened a file from inside, while a keyring
file of the home folder stayed unreadable and the environment held seven neutral variables.

## Isolation guarantees

`run.sh` applies, by default, guarantees that CUMULATE (one that fails is not enough to open a breach):

| guarantee | flag | what it prevents |
|---|---|---|
| no network | `--network none` | exfiltration and callback to the outside (open with `--reseau`) |
| read-only root | `--read-only` | modification of the image and persistence of an implant |
| non-root user | `--user <uid appelant>` | use of root rights in the container, root files left on the host |
| no capabilities | `--cap-drop ALL` | privileged operations (mount, raw socket, clock...) |
| no escalation | `--security-opt no-new-privileges` | gaining rights via a suid binary |
| resource limits | `--memory`, `--pids-limit`, `--cpus` | denial of service (fork bomb, memory saturation) |
| ephemeral scratch | `--tmpfs /tmp` (noexec) | writing outside scope and execution from `/tmp` |
| single write point | `-v <scope>:/work` | view of the rest of the host |

**Limit to know: the kernel is SHARED.** A container isolates namespaces and rights, not the kernel. A kernel flaw
(0-day, bad host config) can cross. For frankly adversarial code, see the upper tier.

### Upper tier: the microVM

When the threat includes kernel evasion (really hostile code, not just uncertain), a container is not enough: a
SEPARATE kernel is needed. On a Linux host (the compute node, `<MACHINE_GPU>` in the architecture), three tiers,
from lightest to strongest:

- **Interception kernel** (gVisor / `runsc`): a user-space kernel that filters system calls. Hooks in as a docker
  runtime (`--runtime=runsc`), so `run.sh` takes it via a seam without changing the pattern. Safer than a bare
  container, almost as light.
- **microVM** (Firecracker, krunvm, lima, Kata Containers): a tiny real virtual machine, separate kernel, boot in
  tens of milliseconds. This is the strong frontier: a kernel evasion stays in the VM. The cost is a Linux host
  with hardware virtualization.
- **Disposable machine**: for the worst case, a dedicated host, reset to zero after each job.

The pattern does not change: a scope, no network by default, we read back the artifacts at the end. Only the
frontier hardens. Choose the tier by the threat, not by reflex.

### Hook to the compute plan

In the [four-plan architecture](../../docs/architecture/architecture-4-plans.md), execution of untrusted code is a
job of the **compute plan**: it PRODUCES an artifact (a binary, a test result, a report), it does not ANSWER an
interactive request. The job launcher of the compute plan wraps each job in `run.sh`:

- the job's artifact folder IS the scope mounted read-write;
- the network remains closed unless the job declares it (as a workspace declares the frontier);
- the exit code and the scope's artifacts are the only thing that returns to the control plan;
- the control plan decides which job deserves the microVM tier, as it decides routing.

A compute job running outside the sandbox is a flaw: the control plan routes to the sandbox, it does not bypass it.

## Seams to customize (placeholders)

- `<HARNESS_ROOT>`: the checkout of this harness on the machine (where `sandbox/` lives).
- `<IMAGE_BAC>`: the base and the code runtime. `sandbox/Dockerfile` is deliberately bare (busybox only); a
  deployment ADDS the runtime its agents need (an interpreter, a compiler), non-root, nothing suid. Rebuild with
  `run.sh --rebuild`.
- `<LIMITES>`: `--memory`, `--pids`, `--cpus` according to the expected load (env `SANDBOX_MEMORY`, `SANDBOX_PIDS`,
  `SANDBOX_CPUS`). Too low suffocates a legitimate job; too high opens denial of service.
- `<DOSSIER_SCOPE>`: where the disposable tmp comes from (generally the compute job's artifact folder). A DEDICATED
  scope per job, never a shared or reused folder.
- `<RUNTIME_ISOLATION>`: the tier (container, interception kernel, microVM) according to the threat, installed on
  the compute node (`<MACHINE_GPU>`, a Linux host for strong tiers).

macOS note: the engine runs in a virtual machine that mounts only part of the host (by default the home folder).
Place the scope under this path, otherwise the writing stays in the VM. `run.sh` signals this.

## Witness

Isolation is not believed on label, it is MEASURED. `sandbox/isolation-witness.sh` proves it by three cases that the
failure cannot simulate, one whose answer must be REFUSED and one whose answer must be ALLOWED:

1. **REFUSED** reading a host file placed OUTSIDE the scope: it must remain invisible (no secret returned, non-zero
   code).
2. **REFUSED** reaching the network under `--network none`. Confound-killer: the SAME probe under `--reseau` must
   SUCCEED. If the refusal is observed but the contrast cannot be established (the host has no network egress), the
   case is INCONCLUSIVE, not green.
3. **ALLOWED** writing then reading back in the scope, the writing being visible from the host.

The witness concludes GREEN only if the three agree; otherwise it NAMES the gap. If the docker engine is absent or
unreachable, it DEGRADES honestly (it says that isolation is not proven here and gives the exact command to run
elsewhere), it never fakes a green. Codes: 0 green, 1 gap or leak, 2 inconclusive or engine absent.

The network probe is a TCP connect, not a ping: a ping would require a capability we removed and would fail for the
wrong reason (a witness that targets the wrong thing covers the failure that exists).

The same witness proves the seatbelt engine: `SANDBOX_MOTEUR=seatbelt ./sandbox/isolation-witness.sh`.

Before delivering a change to the sandbox: `./sandbox/isolation-witness.sh` green on a host with engine, the seatbelt
run green on a Mac, and `python3 scripts/ci/leak-guard.py sandbox` green.
