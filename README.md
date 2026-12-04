# agent-harness

*English (this page) | Français : [README.fr.md](README.fr.md)*

A **sovereign**, on-prem **agent harness** built for **reliability**, aimed at **regulated** domains, and
shipped through **forward-deployed engineering (FDE)**: a version 0 that runs, deployed into the client's
own environment and then customized at planned extension points, never by hacking the core.

This is not one more orchestration framework. The horizontal, generic harness market is being absorbed by
the foundation-model labs. What survives is vertical, on-prem, governed, multi-provider, and proven on
regulated work. That is this product's angle.

## The problem it solves

A regulated institution (health, law, defense, finance) cannot send its data to a cloud model. It still
wants agents that do real work. The harness splits the work across
[four planes](docs/architecture/architecture-4-plans.md) so sensitive data stays on a local sovereign
model, while the frontier model only handles high-stakes, non-sensitive work.

## The moat

The skill catalogue is copyable. What is not:

- **Measurement discipline.** We measure the worst case, not the average. A green only proves its own
  scope; a good test is one the failure mode cannot fake; the contract is the source of truth. These rules
  are [layer 0](harness/CLAUDE.md).
- **Guardrails that deny an action.** A rule in prose enforces nothing; a hook does. The product ships
  measured, fail-closed guardrails (including a [leak guardrail](scripts/ci/leak-guard.py) that
  blocks any confidential trace from entering the code).

## Forward-deployed delivery

The delivery model is self-similar. This repository is the UPSTREAM: a pristine v0 that runs. Each
client deployment = this v0 plus a thin, downstream client overlay that survives upstream updates. Method
improvements flow down to every client; the pristine v0 is also the drift baseline (you diff a deployment
against it to see what it changed).

You only customize **at the extension points**: the `<...>` placeholders in layer 0 and the skills, listed
in [CLIENT-SEAMS.md](CLIENT-SEAMS.md) (client seams). Never the core.

## Design commitments for a regulated buyer

Three design commitments aim to make this harness deliverable to a regulated institution. Each says what checks
it today.

- **Worst-case reliability.** A case passes only if all k of its runs succeed: pass^k, the metric of Yao et al.
  (τ-bench, 2024, arXiv:2406.12045), measures the worst case, not the average. The [eval suite](evals/) is built on
  REAL failures (each layer-0 trap becomes a case), and a ratchet blocks any regression. Today `evals/run.py`
  plays the guardrail cases k times; the agent-trajectory cases are checked for format only, and scoring a
  trajectory needs an agent runtime. See [docs/agent-evals.md](docs/agent-evals.md).
- **Isolated execution.** Agent-generated code and commands run in a hardened [sandbox](sandbox/) (no
  network, read-only root filesystem, non-root, all capabilities dropped), never on the host. Skill
  `run-in-sandbox`, with an isolation test.
- **Multi-tenancy.** 1 client = 1 tenant: a hook enforces the write boundary (a tenant only touches its own
  perimeter, fail-closed if the perimeter is unknown), and secrets are namespaced per tenant, never mixed.
  See [docs/multi-tenant.md](docs/multi-tenant.md).

## Engine-agnostic, forward-deploy ready

The inference engine is a pluggable commodity behind a single contract: the default offering points at the
engine the client authorizes, through its OpenAI-compatible endpoint (neutral `ENGINE_*` contract), with no
engine bundled and no engine named in the product's identity. The safety invariant holds for any engine:
the fail-closed guardrails bite at the **tool-call dispatch point**, before execution, independently of the
model. Swapping engines bypasses no guardrail.

- **Engine layer** ([harness/engine/](harness/engine/)): the adapter (`ENGINE_*` contract), the fail-closed
  preflight (local/frontier engine policy, sensitive workspace pinned local-only, frontier-quota
  enforcement), the dispatch shim, capability-based task routing, and cost telemetry (cost per successful
  task). Engine-agnostic and runtime-agnostic.
- **Forward-deploy install** ([docs/INSTALL-FORWARD-DEPLOY.md](docs/INSTALL-FORWARD-DEPLOY.md)): an idempotent
  runbook, no secret in version control. Provenance is inventoried as an
  [SBOM](docs/SBOM-provenance.md) and enforced by a guardrail
  ([scripts/ci/provenance-guard.py](scripts/ci/provenance-guard.py)).
- **Local appliance** (turnkey option, [docs/appliance-local.md](docs/appliance-local.md)): pins, vendors,
  and renames a local engine under the product's neutral identity (identity grep returns zero).
- **Native VS Code tabs** ([harness/vscode/](harness/vscode/)): one `WebviewPanel` per session, a
  reproducible `.vsix`, engine-agnostic.

## Layout

```
harness/
  CLAUDE.md          layer 0: the method rules (the moat), with extension points
  skills/            the skills: method (generic) and patterns (skeletons to customize)
  hooks/             the guardrails that STOP an action (commit, indexing, leak, tenant perimeter)
  engine/            the engine-agnostic adapter: ENGINE_* contract, preflight, dispatch, routing, telemetry
  brand/             the white-label brand slot (name, bin, title, favicon), neutral default
  vscode/            the native-tabs extension (webview), reproducible .vsix
  skills-upstream.tsv   recipe for third-party upstream skills (never their material)
docs/
  architecture/      the three pillars: 4 planes, per-workspace routing, portable memory
  SBOM-provenance.md the inventory of what ships + provenance
  INSTALL-FORWARD-DEPLOY.md  the idempotent deployment runbook
  appliance-local.md the turnkey offer (pinned engine, neutral identity)
  agent-evals.md   worst-case reliability: trajectory, pass^k, ratchet
  multi-tenant.md    1 client = 1 tenant: perimeter isolation
evals/               the real-failure suite, the pass^k runner, the baseline (ratchet)
sandbox/             isolated execution: hardened container, wrapper, isolation test
tenants/             the multi-tenant model: one folder per client, outside the upstream
tests/               the forward-deploy tests (dispatch, policy, install, appliance, vscode)
scripts/
  install-harness.sh   the install: lays the harness into the runtime, hooks self-test
  measure-skills.sh  the ratchet on skill description length
  appliance/         the turnkey local-appliance recipe
  ci/                the CI guardrails: leak (confidential estate) and provenance (engine)
CLIENT-SEAMS.md  the catalogue of extension points to fill at a client
```

## Install the harness

The harness is INSTALLED into the agent runtime (it is not imported as a library). The install copies the
skills, lays down the hooks, and proves it with a dry run before acting.

```
./scripts/install-harness.sh            # dry run: what would be installed, writing nothing
./scripts/install-harness.sh --execute  # install, with a timestamped backup and tests
```

The script expects `harness/` as a sibling: keep `scripts/` and `harness/` side by side.

## Customize at a client

1. Clone the upstream (this repo) as the pristine base.
2. Fill the extension points in [CLIENT-SEAMS.md](CLIENT-SEAMS.md) through a downstream
   overlay (repos, machines, per-workspace routing, regulated domain).
3. Install, check the tests, run the leak guardrail.
4. On each upstream update: rebase the overlay, replay the tests, diff against v0.

## The skills

Three categories:

- **Method** (generic, usable as is): code review, debugging, CI guardrails, bootstrapping a repo's
  guardrails, writing for an agent, deep modules, domain model, prototyping, source-grounded research,
  presentation, cost-per-task, agent evaluation, sandboxed execution, adding a skill to the harness,
  an agent team with a persona panel for a deck, and more.
- **Patterns** (skeletons to customize): served function, migration, API tests, static analysis of
  contracts, invariants and fuzzing, safe upgrade, parity between surfaces, machine synchronization
  (both directions), session handoff, mirroring a vendor export, delivering a training deck. Each
  carries its extension points.
- **Upstream** (third party): served by recipe (`skills-upstream.tsv`), never vendored, because their license
  forbids it. The client runtime provides them.

## License and attributions

Proprietary license, Aiko Academy: see [LICENSE.md](LICENSE.md) and [NOTICE.md](NOTICE.md). Owning a copy
grants no right of use; use is granted by agreement (training, engagement, deployment), with the client
customizing at the planned extension points. Some skills are adapted from an MIT upstream (files governed
by MIT): see [harness/skills/UPSTREAM-MIT-mattpocock.md](harness/skills/UPSTREAM-MIT-mattpocock.md).

---

Aiko Academy brand. Version 0.1 (measured reliability, isolated execution, multi-tenancy).
