# Engine layer: the engine-agnostic adapter

*Francais : [README.md](README.md) | English (this page)*

The harness layer (guardrails, skills, memory, routing, policy, telemetry) is the PRODUCT. The inference
engine is a pluggable commodity behind a single contract. This folder is the adapter: it lets the harness
talk to ANY OpenAI-compatible engine (the one the client authorizes) without changing the core, and it
carries the policy that decides which task goes where.

Safety invariant, non-negotiable: the fail-closed guardrails bite at the TOOL-CALL DISPATCH POINT, before
the tool runs, independently of the engine. Swapping models bypasses no guardrail.

## The files

| file | role |
|---|---|
| `engine.env.example` | the neutral config contract (`ENGINE_BASE_URL`, `ENGINE_API_KEY`, `ENGINE_MODEL`, `ENGINE_SCOPE`, `HARNESS_RUNTIME_CMD`). No variable names an engine. Copy to `~/.harness/moteur.env` (out of version control). |
| `preflight.sh` | the fail-closed launcher: proves the guardrail mechanism, the engine policy and the quota, then hands off to the client's runtime. Refuses to hand off if a guardrail is missing. |
| `dispatch-normalize.py` | the dispatch-point shim: normalizes the engine's `tool_name` and calls the real guardrail; fail-closed if the guardrail cannot run. |
| `router.py` + `engine-routing.json` | the executable policy (provider dimension): which frontier slot (by capability) for which task. The local-vs-frontier judgment stays in the orchestration docs. |
| `journal.py` + `pricing.json` | cost telemetry: one facts row per task, cost per successful task, totals per engine. No secret, no content. |

## The config contract (neutral)

```
ENGINE_BASE_URL   the client engine's OpenAI-compatible /v1 endpoint
ENGINE_API_KEY    the engine's bearer key (sentinel 'local' for a local engine with no auth)
ENGINE_MODEL      the served model (optional; empty = the first of /v1/models), read by the factory-team panel
ENGINE_SCOPE      local-only (safe default) | frontier (explicit per-workspace opt-in)
HARNESS_RUNTIME_CMD   the client's agent-runtime command (the forward-deploy seam)
HARNESS_HOST_ROLE     which host holds the schedulers
```

No engine name in the identity (provenance decision): the default offering points at the client's
endpoint and bundles no engine package. Adapting to an engine is pure configuration.

## The engine policy (fail-closed)

- LOCAL-ONLY by default: a non-local endpoint is REFUSED until the workspace opts into `frontier`.
- A SENSITIVE workspace (marker, or `HARNESS_WORKSPACES_SENSIBLES`) is ALWAYS local-only, not
  overridable: the safety invariant, even if an `.env` set `frontier`.
- "Local" = loopback, or a CONFIGURED private-network prefix (`HARNESS_RESEAU_PRIVE`).
- A frontier engine requires TLS and a key, and every launch is COUNTED; past the per-window ceiling
  (`HARNESS_QUOTA_FRONTIERE_MAX`, `HARNESS_QUOTA_FENETRE_SECONDES`) the launch is refused (`avertir` /
  `outrepasser` modes). The count is fail-open, the enforcement fail-closed.

## Extension points (seams)

`<ENDPOINT_LOCAL>` / `<ENDPOINT_CALCUL>` / `<MODELE_LOCAL>` / `<MODELE_CALCUL>` in
`engine-routing.json`; `<FRONTIERE_QUALITE|MULTIMODAL|CODE_MASSE>` (capability slots, the client wires its
provider); `HARNESS_RESEAU_PRIVE` (allowed private range); `HARNESS_WORKSPACES_SENSIBLES` (regulated
perimeters, local-only); `HARNESS_WORKSPACES_LOURDS` (routed to the compute node); `HARNESS_RUNTIME_CMD`
(the client runtime); `pricing.json` (the client's real provider prices).

## Tests (all in `tests/`, reproducible, no network or inference)

```bash
tests/guard-dispatch-engine-agnostic.sh     # a forbidden action is REFUSED on any engine
tests/preflight-engine-policy.sh         # local-only refuses a frontier; frontier opts in
tests/preflight-neutral-names.sh             # ENGINE_* drives the preflight, no engine name leaks
tests/frontier-quota-window.sh            # the per-window ceiling refuses the over-limit launch
tests/sensitive-confinement-multi-engine.sh  # a sensitive workspace stays local even multi-engine
tests/roi-journal-by-engine.sh             # record writes one row, the probe sums per engine
tests/provider-routing.sh             # the table and verdicts paired against their opposite
```

The right test is a COMPLETION coming back (third-party install, `tests/simulated-third-party-install.sh`), not a
200; a forbidden action REFUSED, not an intention in prose.
