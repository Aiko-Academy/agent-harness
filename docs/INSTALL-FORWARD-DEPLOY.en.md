# Forward-deploy install

*Francais : [INSTALL-FORWARD-DEPLOY.md](INSTALL-FORWARD-DEPLOY.md) | English (this page)*

An IDEMPOTENT runbook to install the harness layer into a client's environment, on the engine the client
authorizes. Re-runnable without drift; no secret in version control. Each step ends on a test.

Model: the product (this upstream) is installed as is, then customized AT THE EXTENSION POINTS (see
[CLIENT-SEAMS.en.md](../CLIENT-SEAMS.en.md)) through a thin, downstream client overlay that
survives upstream updates. You never touch the core.

## 0. Prerequisites (measure, do not assume)

| prerequisite | check |
|---|---|
| Python 3 (>= 3.8), stdlib only | `python3 --version` |
| bash, git | `bash --version`, `git --version` |
| the client's engine, OpenAI-compatible | a COMPLETION comes back (not just a 200), see step 3 |
| the client's agent runtime | the command that starts its tool loop (`HARNESS_RUNTIME_CMD` seam) |

No third-party npm/pip dependency: the default offering bundles no engine (see
[SBOM-provenance.en.md](SBOM-provenance.en.md)).

## 1. Install the harness layer (guardrails + skills)

```bash
git clone <product-repo> academy-agent-harness && cd academy-agent-harness
./scripts/install-harness.sh              # DRY RUN: what would be installed, writing nothing
./scripts/install-harness.sh --execute    # install, with a timestamped backup and self-test
```

The install goes by default into the `~/.claude` runtime; for another runtime, repoint it via the seam:

```bash
HARNESS_RUNTIME_DIR=/path/runtime ./scripts/install-harness.sh --execute
```

Test: the self-test exercises EACH guardrail with two cases (one that must REFUSE, one that must PASS) and
ends with `self-test vert`. A guardrail no case exercises is an intention, not a guardrail.

## 2. Configure the engine (neutral contract, OUT of version control)

```bash
mkdir -p ~/.harness
cp harness/engine/engine.env.example ~/.harness/moteur.env
chmod 600 ~/.harness/moteur.env
```

Fill `~/.harness/moteur.env` with the client engine's endpoint and key:

| variable | value | note |
|---|---|---|
| `ENGINE_BASE_URL` | the client engine's `/v1` endpoint | loopback/private = local; public = frontier (TLS + key) |
| `ENGINE_API_KEY` | the engine's key | sentinel `local` for a local engine with no auth; NEVER in version control |
| `ENGINE_SCOPE` | `local-only` (default) or `frontier` | explicit per-workspace opt-in |
| `HARNESS_RUNTIME_CMD` | the client's agent-runtime command | empty = preflight only validates (contract mode) |
| `HARNESS_HOST_ROLE` | the host's role (schedulers) | a single host holds them |

Environment seams (in `moteur.env` or a workspace overlay `~/.harness/workspaces/<name>.env`):
`HARNESS_RESEAU_PRIVE` (private-network prefixes treated as local), `HARNESS_WORKSPACES_SENSIBLES`
(regulated perimeters, local-ONLY, not overridable), `HARNESS_WORKSPACES_LOURDS` (routed to the compute
node). See [CLIENT-SEAMS.en.md](../CLIENT-SEAMS.en.md).

No secret enters the repo: `moteur.env` lives in `~/.harness` (out of version control), mode 600. Only
`engine.env.example` (placeholders) is versioned.

## 3. Validate the contract (launching nothing)

```bash
# A workspace overlay names the perimeter; in CHECK-ONLY its content is not executed.
HARNESS_PREFLIGHT_CHECK_ONLY=1 harness/engine/preflight.sh ~/.harness/workspaces/<workspace>.cordis.yml
```

Test: `preflight OK (...)` then `CHECK-ONLY: pas de lancement`. The preflight has proven the guardrail
mechanism (shim + executable guardrail), the engine policy (local-only by default, frontier on opt-in,
sensitive not overridable) and the quota. It REFUSES to hand off if a guardrail is missing.

To prove a COMPLETION comes back through the client engine (the right test, not a 200):

```bash
curl -s "$ENGINE_BASE_URL/chat/completions" \
  -H "Authorization: Bearer $ENGINE_API_KEY" -H 'Content-Type: application/json' \
  -d '{"model":"<model>","messages":[{"role":"user","content":"ok"}],"max_tokens":4}'
```

The engine-agnostic proof (a completion comes back AND a forbidden action is refused at dispatch, whatever
the engine) is automated in [../tests/simulated-third-party-install.sh](../tests/simulated-third-party-install.sh) against a
simulated engine.

## 4. Run

Once `HARNESS_RUNTIME_CMD` is set, the preflight hands off to the client runtime after proving the
guardrails:

```bash
harness/engine/preflight.sh ~/.harness/workspaces/<workspace>.cordis.yml
# or, for a single logged task (cost telemetry):
HARNESS_APP=headless harness/engine/preflight.sh ~/.harness/workspaces/<workspace>.cordis.yml "the task"
```

## 5. Idempotence and drift

- **Idempotent**: re-running `install-harness.sh --execute` does not drift (it compares fingerprints and
  only re-lays what differs). Test: a second pass reports `deja a jour` (already up to date).
- **Drift**: diff the deployment against the product's pristine v0 to see what the client overlay changed,
  and re-apply upstream updates cleanly.

```bash
./scripts/install-harness.sh | grep -c 'A POSER'   # 0 after an up-to-date install
```

## 6. Exit guardrails (before any update pushed to the client)

```bash
python3 scripts/ci/leak-guard.py     # no trace of a confidential estate
python3 scripts/ci/provenance-guard.py     # no engine-upstream package, no engine name
bash tests/idempotent-install.sh             # idempotent install + valid ENGINE_* contract, no secret
```
