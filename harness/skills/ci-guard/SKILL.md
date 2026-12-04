---
name: ci-guard
description: "Write a CI guard in the house form, or fix a guard that gives a false green. Use when adding an automatic check, a ratchet, a baseline, an invariant checked in CI, or understanding why a guard misses what it should see. (FR: garde de CI, cliquet, faux vert)"
---

# Write a guard

As soon as a fleet carries several guards, the next one written from memory diverges: same subject, other form,
other output, and nobody knows which one is authoritative. **Read two neighbors before writing.** Divergence is the
enemy: a second guard that works is worse than an absent one.

## The form

```
scripts/ci/<subject-in-french>.mjs        the guard, an ES module, run by `node`
scripts/ci/<subject>.json                   its reference, when it has one
```

1. **A header that says WHAT WAS MEASURED and WHEN**, not what the guard does. The next reader needs the reason;
   the code already says how.
2. **A verdict per path**, not a total. "3 violations" helps nobody; "`<table>` in `<migration>`" is fixable.
3. **The output says what to write**, literally, with the line or code snippet to paste.
4. **`process.exit(1)` on violation, `0` on clean**, and a success sentence that NAMES the covered perimeter. "No
   table created without access rule, in its own migration" is readable; "OK" is not.

## The four paid traps

- **Count, never read an empty report as a green.** A conditional edit that found nothing and an edit that failed
  produce the same silence. A guard announces the number of entries examined, and the pass concludes by comparing
  this number to what was announced.
- **A ratchet only goes down on a compilation that took place.** A ratchet can go down on a false reading (a
  misplaced import kills the compiler early). Verify that the build passes BEFORE believing a drop.
- **`pipefail` plus `grep -q` fails open.** Count with `-c`.
- **A guard that skips itself must shout it in a counter that monitoring reads**, not in a log line. A guard
  skipped "by announcing it" guards nothing.

## A reference, when and how

A **ratchet** (`<sujet>.json`) is used when the debt already exists and demanding zero would block everyone behind
known noise. It never goes up, it goes down as soon as the real count drops below it, and **any increase is written
in the file with its reason**, dated. When the reference reaches zero, the ratchet becomes a hard guard and this is
stated in the file.

A **baseline** (`<sujet>-baseline.json`) is used when the perimeter, and not the count, must be frozen: the list of
admitted paths, the list of expected reds.

## Hooking it up (template)

| repo | where |
|---|---|
| `<DEPOT_A>` | `.github/workflows/<ci>.yml`, plus an entry in `package.json` if run manually |
| `<DEPOT_B>` | `.github/workflows/<ci>.yml` |
| `<DEPOT_CONTRATS>` | its CI, or an orchestrator that chains the guards |

## What is not a CI guard

What must STOP an outgoing action of the agent lives in a hook (`harness/hooks/`), with its two witnesses in
`scripts/install-harness.sh`, one that must refuse and one that must pass. A CI guard arrives too late for this: it
reports after the fact.

## Seams to customize (locations)

- The path of the guards (`scripts/ci/` by default) and of the references.
- The hooking table per repo (`<DEPOT_*>`, workflows).
- The example of header and ratchet to show as reference, specific to your fleet.
