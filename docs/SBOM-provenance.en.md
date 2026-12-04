# SBOM and provenance of the default offering

*Francais : [SBOM-provenance.md](SBOM-provenance.md) | English (this page)*

Inventory of what SHIPS to the client in the DEFAULT offering (the harness layer deployed onto the engine
the client authorizes, through its OpenAI-compatible endpoint), and its provenance. Goal: a security
review at a regulated institution reads this inventory and confirms that no engine-upstream package is
bundled, that no engine is named in the identity, and that every component has a clear license.

House rule: measure, do not assume. This inventory is ENFORCED by a guardrail
([scripts/ci/provenance-guard.py](../scripts/ci/provenance-guard.py)), not merely declared.

## Scope

The default offering = this repo (the owned harness layer), deployed into the client's environment,
pointed at the client's engine. It bundles NO engine. The local appliance (turnkey option,
[appliance-local.en.md](appliance-local.en.md)) is a SEPARATE offering that pins an engine downstream,
under the product's neutral identity; it has its own provenance guarantee (identity grep returns zero).

## Shipped components

| component | path | kind | license |
|---|---|---|---|
| Skills (method) | `harness/skills/*/SKILL.md` | Markdown | proprietary Aiko Academy; 9 adapted from an MIT upstream (see Attributions) |
| Guardrails (fail-closed hooks) | `harness/hooks/*.py` | Python (stdlib only) | proprietary Aiko Academy |
| Engine layer (adapter) | `harness/engine/*` | Python (stdlib), bash, JSON | proprietary Aiko Academy |
| Layer 0 and wiring | `harness/CLAUDE.md`, `harness/settings-hooks.json` | Markdown, JSON | proprietary Aiko Academy |
| Upstream skill recipes | `harness/skills-upstream.tsv`, `harness/skills-measure-baseline.tsv` | TSV | proprietary Aiko Academy |
| Install and CI guardrails | `scripts/*.sh`, `scripts/ci/*.py` | bash, Python (stdlib) | proprietary Aiko Academy |
| Evals (worst-case reliability) | `evals/run.py`, `evals/cases/*.json` | Python (stdlib), JSON | proprietary Aiko Academy |
| Sandbox | `sandbox/Dockerfile`, `sandbox/*.sh` | Dockerfile, bash | proprietary Aiko Academy; upstream base image (see Runtime) |
| Multi-tenant | `tenants/EXAMPLE/tenant.json` | JSON | proprietary Aiko Academy |
| Tests | `tests/*.sh` | bash, Python (stdlib) | proprietary Aiko Academy |
| VS Code extension (option) | `harness/vscode/*` | JavaScript, JSON | proprietary Aiko Academy; MIT devDependencies (see Build-time) |
| Documentation | `docs/*.md`, `README.md`, `LICENSE.md`, `NOTICE.md`, `CLIENT-SEAMS.md` | Markdown | proprietary Aiko Academy |

## Runtime dependencies

| dependency | role | provided by | note |
|---|---|---|---|
| Python 3 (>= 3.8) | guardrails, routing, telemetry, evals, CI guardrails | the client host | STDLIB only: no third-party pip package |
| bash, coreutils, git | install, preflight, tests | the client host | POSIX standard |
| Docker (optional) | isolated sandbox | the client host | only if the client uses the sandbox; degrades cleanly otherwise |
| an OpenAI-compatible engine | inference | **the client** (its endpoint + key, `ENGINE_*` contract) | the default offering bundles NO engine |
| an agent runtime | the tool loop | **the client** (`HARNESS_RUNTIME_CMD` seam) | the guardrails bite at this runtime's dispatch |

No npm dependency ships in the default offering: this repo has no root `package.json`, and no
`node_modules` is shipped.

## Build-time dependencies (NOT shipped to the runtime)

The optional VS Code extension ([harness/vscode/](../harness/vscode/)) is PACKAGED with developer tools
that are NOT in the client runtime:

| tool | role | license |
|---|---|---|
| `@vscode/vsce` | package the `.vsix` | MIT |
| `@vscode/test-electron` | integration bench (option, downloads VS Code) | MIT |
| `mocha` | the bench test runner | MIT |

The shipped `.vsix` contains only the extension (JavaScript + resources); its sole runtime dependency is
the `vscode` API provided by the VS Code host.

## Provenance

- **No engine-upstream package** is bundled or invoked (npm scope `@deepseek-ai`: zero occurrence outside
  the guardrails that name it to control it).
- **No engine name in the identity**: the config contract is neutral (`ENGINE_*`), the product's binaries
  and folders carry no engine name, and the frontier slots are named by CAPABILITY (`qualite`,
  `multimodal`, `code-masse`), not by provider.
- The engine stays a COMMODITY behind the adapter contract. Adapting to a given engine is pure
  configuration (`ENGINE_BASE_URL`, `ENGINE_API_KEY`), never a shipped package.

## Attributions

- 9 skills are adapted from `writing-for-agents` (Matt Pocock), MIT: terms and attribution in
  [harness/skills/UPSTREAM-MIT-mattpocock.md](../harness/skills/UPSTREAM-MIT-mattpocock.md), with a footer line
  in each affected `SKILL.md`.
- The office skills (documents, spreadsheets, presentations) come from a third-party upstream whose license
  forbids copying outside its service: they are NOT in this repo, only the RECIPE
  (`harness/skills-upstream.tsv`); the client runtime provides them.

## Verification (test)

```bash
python3 scripts/ci/provenance-guard.py   # GREEN: no engine-upstream package, no engine name
python3 scripts/ci/leak-guard.py    # GREEN: no trace of a confidential estate
```

Both guardrails run in CI ([.github/workflows/ci.yml](../.github/workflows/ci.yml)). Update this inventory
whenever a component or dependency changes; the guardrail stays the source of truth for provenance, this
document is its human-readable view.
