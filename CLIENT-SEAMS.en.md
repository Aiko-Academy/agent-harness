# Client extension points (the seams)

*Francais : [CLIENT-SEAMS.md](CLIENT-SEAMS.md) | English (this page)*

The product is customized HERE, never in the core. Each extension point is a `<NAME>` placeholder the
harness carries; a deployment fills them in a downstream overlay that survives upstream updates. After
filling, run the leak guardrail and the install tests.

## Estate

| extension point | what it names |
|---|---|
| `<DEPOT>`, `<DEPOT_A>`, `<DEPOT_B>` | the estate's repos; `A`/`B` for two twin surfaces |
| `<DEPOT_NOEUD>`, `<DEPOT_CONTRATS>` | specialized repos (service, contracts) if the estate has them |
| `<DEPOTS_PROTEGES>` | repos read by a third party, where any tooling trace is forbidden |
| `<MACHINES>`, `<VM_APP>`, `<VM_CHAINE>`, `<MACHINE_CONTROLE>`, `<MACHINE_GPU>` | the machines and their roles |
| `<POSTE_A>`, `<POSTE_B>` | the workstations (control plane) |

## Models and routing

| extension point | what it names |
|---|---|
| `<MODELE_LOCAL>` | the model served by the service plane (sovereign) |
| `<MODELE_FRONTIERE>` | the cloud model of the frontier plane |
| `<WORKSPACE_SENSIBLE>` | a regulated-data perimeter, routed local-ONLY |
| `<WORKSPACE_ROUTINIER>`, `<WORKSPACE_ENJEU>`, `<WORKSPACE_LOURD>` | the other perimeters and their target |

## Regulated domain

| extension point | what it names |
|---|---|
| `<DOMAINE>` | the trade served (health, law, defense, finance) |
| `<PARTENAIRE>`, `<REGULATEUR>`, `<AUDIENCE>` | the third parties: who reads, who regulates, who you present to |
| `<BASE_DE_DONNEES>`, `<SERVICE_AUTH>` | the data and authentication stack |
| `<ADRESSE_CONTRAT>`, `<CHAINE_ID>`, `<PROTOCOLE_DEFI>` | if the domain touches a chain |

## Secrets and accounts (never a value, only the name)

| extension point | what it names |
|---|---|
| `<VAR_SECRET>`, `<FICHIER_ENV>` | the variable and the file that hold a secret |
| `<CLE_DEPLOYEUR>` | a deployment key, named, never written |
| `<COMPTE_TEST>` | the end-to-end test account |
| `HARNESS_LEAK_TERMS` | the file, OUTSIDE the repo, of estate terms the leak guardrail refuses (in CI: the `LEAK_GUARD_TERMS` secret) |

## Guarantees for a regulated third party (v0.1)

| extension point | what it names |
|---|---|
| `<TENANT>` | one client = one `tenants/<TENANT>/tenant.json` folder under `HARNESS_TENANTS_DIR`, outside the upstream |
| a tenant's `perimetre` | the data and repo paths this client may write |
| `HARNESS_TENANT` | the active tenant, set by the client's session or launcher |
| estate-specific eval cases | one case per domain guardrail, from a REAL failure (`evals/cases/`) |
| the evals' `--k` | the worst-case bar per risk class (higher = stricter) |
| sandbox limits | memory, pids, cpus, and the explicit network opening (`--reseau`) as needed |

## Engine, install and brand (forward-deploy)

The config contract is NEUTRAL: it names no engine. These seams live in `~/.harness/moteur.env` (out of
version control) or a workspace overlay `~/.harness/workspaces/<name>.env`, never in the repo.

| extension point | what it names |
|---|---|
| `ENGINE_BASE_URL`, `ENGINE_API_KEY` | the client engine's OpenAI-compatible endpoint and its key (sentinel `local` for no auth) |
| `ENGINE_SCOPE` | `local-only` (default) or `frontier` (explicit per-workspace opt-in) |
| `HARNESS_RUNTIME_CMD` | the client's agent-runtime command (the tool loop); empty = contract mode |
| `HARNESS_HOST_ROLE` | the host that holds the schedulers |
| `HARNESS_RESEAU_PRIVE` | the private-network prefixes treated as local (the range, never hardcoded in the core) |
| `HARNESS_WORKSPACES_SENSIBLES` | the regulated perimeters, local-ONLY, not overridable |
| `HARNESS_WORKSPACES_LOURDS` | the workspaces routed to the compute node |
| `<ENDPOINT_LOCAL>`, `<ENDPOINT_CALCUL>`, `<MODELE_LOCAL>`, `<MODELE_CALCUL>` | the local engines in `harness/engine/engine-routing.json` |
| `<FRONTIERE_QUALITE>`, `<FRONTIERE_MULTIMODAL>`, `<FRONTIERE_CODE_MASSE>` | the capability-based frontier slots; the client wires its provider |
| `pricing.json` | the client's real provider prices (cost telemetry) |
| brand slot `harness/brand/brand.json` | the product's name, bin, title, favicon (neutral default; the client sets its own) |
| the appliance `--engine` | the PINNED source of the local engine to vendor (never a live pull) |

## Where to fill them

- Layer 0: [harness/CLAUDE.md](harness/CLAUDE.md), section "Coutures a customiser".
- Pattern skills: each skill marked `tiers` carries a "Coutures a customiser" section.
- Routing: the table in [workspace-routing-orchestration.md](docs/architecture/workspace-routing-orchestration.md).

## After filling

1. `python3 scripts/ci/leak-guard.py` must stay GREEN on the pristine upstream; on the client
   overlay, it is the overlay that carries the real names, outside the upstream repo.
2. `./scripts/install-harness.sh` (dry run) then `--execute`, read the tests.
3. Diff the deployment against the pristine v0 to see what the overlay changed.
