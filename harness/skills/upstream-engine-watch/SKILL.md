---
name: upstream-engine-watch
description: "Follow a third-party local agent runtime developed upstream (through a fork), extract a delta on the behaviors our integration depends on (shim, routing overlays, preflight, settings generator), and guide the port without changing anything alone. Use when checking what is new upstream, judging whether an update breaks the integration, or porting an upstream change. (FR: veille amont)"
---

# Upstream agent runtime watch

Pattern to track a third-party local agent runtime in developer preview (announced breaking changes). Our
integration depends on precisely reverse-engineered behaviors: the watch pulls upstream into a fork, extracts a
targeted delta on these behaviors, and guides the port. It modifies nothing alone: it reports and proposes.

## When to use

- Check upstream novelties and judge if an update breaks the integration.
- Port an upstream change into the shim, overlays, preflight, or settings generator.
- Choose the provider of a local agent runtime (workspace routing).

## The pattern

1. **Pull and extract the delta.** Sync the fork from upstream, clone a local reference, establish a MARKER (our
   integration targets this head), then print a DELTA per dependency path, plus breaking change announcements and
   the required engine version.
2. **Study the delta against OUR files**, block by block. Typical mapping:

| what changes upstream | what it breaks for us | file to review |
|---|---|---|
| tool names or shell/fs fields | the shim normalization table | `<SHIM>` |
| matcher and hook event shape | the shim and matcher widening | `<SHIM>`, `<GENERATEUR_SETTINGS>` |
| skill folders, provider name | the skills overlay | `<OVERLAYS>` |
| default model (provider/model fields) | the overlays model override | `<OVERLAYS>` |
| new provider, base URL variable read | local routing, preflight | `<PREFLIGHT>` |
| CLI options, launch vars rejection | invocation and launch plumbing | `<PREFLIGHT>` |
| plugins config shape | any override targeted by id | `<OVERLAYS>`, to validate with a config dump |

3. **Port, prove, commit, advance the marker.** Edit the versioned SOURCE, not just the installed copy; reinstall
   the harness on both machines; commit by explicit path; and ONLY once ported, proved and reviewed, advance the
   marker.

## Study rules

- **Prove, do not assume.** After any overlay change, the config dump must compose without error, and a headless
  run must REFUSE a forbidden action (guard) and respond locally.
- **The shim and settings generator touch the SAFETY FLOOR.** Prove it with a deterministic test (a forbidden
  payload passed to the shim must return a refusal) BEFORE committing.
- The SDK and engine version only moves if upstream requires it.

## Customization seams (locations)

- `<RUNTIME_AMONT>` and `<FORK>`: the tracked upstream and the fork that syncs from it (never edited by hand).
- `<SHIM>`, `<OVERLAYS>`, `<PREFLIGHT>`, `<GENERATEUR_SETTINGS>`: the integration files.
- `<PROVIDER_LOCAL>`: the local model provider to route to (for example a local server).
- `<VARIABLE_BASE_URL>`: the variable upstream reads to choose its access point.
- `<COMMANDE_VEILLE>` and `<REPERE>`: the watch pass, and the marker it only advances once proved.

## Witness

- The pass prints an empty delta as long as upstream has not moved since the marker: a non-empty delta is the work
  list.
- The deterministic shim test returns a REFUSAL on a forbidden payload: the safety floor holds.
- The config dump composes without error after any overlay change. A green only proves its scope: pin the runtime
  version, which remains in developer preview.
