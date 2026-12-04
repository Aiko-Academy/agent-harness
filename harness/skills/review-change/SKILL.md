---
name: review-change
description: "Review a change or a PR in the right order and against the invariants of its repository. Use when reviewing, validating a PR, judging a diff, or deciding if a change is ready to merge. (FR: relire, reviewer, juger un diff)"
---

# Review a change

## The order, and why it is that one

1. **Run the repository guard.** Do not read the diff first. Layer 0 says it: running a test is worth three
   reviews. A guard gives a verdict per path, a review gives an impression.
2. **Read the diff with the question "what does this change ASSERT".** An assertion is verified on the source of
   truth (the database, the machine, what is served), never on the document that carries it.
3. **Look for the twin.** A large part of the defects of a fleet with multiple surfaces are fixes applied on one
   side only.
4. **Conclude by counting.** What was verified, against what the change touches.

## The guard, per repository (template)

Each repository declares what decides and how CI runs it. Fill this table for your fleet:

| repository | what decides | CI |
|---|---|---|
| `<DEPOT_A>` | type, secret in bundle, environment guards | `<workflow_A>` |
| `<DEPOT_B>` | same guards, base `<DEPOT_B>` | `<workflow_B>` |
| `<DEPOT_CONTRATS>` | build, tests, format, conservation invariants | `<workflow_contrats>` |
| `<DEPOT_PROTEGE>` | the guard suite; **zero tool trace**, git identity required | outside public CI |
| `<UNGUARDED_REPO>` | **nothing**: see the `unguarded-repo` skill | none |

A repository without a guard is not reviewed faster, it is reviewed slower: the reader plays the role of the guard,
and gets tired.

## The five defects the guards do not see

1. **The forgotten twin.** When two surfaces share identical files, a fix applied on one side leaves the other
   serving the old behavior, with a 200, without error.
2. **A hardcoded identifier** (a string, an environment, a tenant): a literal gives a green that proves nothing the
   day the target lives elsewhere.
3. **A copied value** (a balance, a total, an address completed by hand). The contract is authoritative.
4. **An em dash** in a document, a commit message or a PR body. A hook catches many, not all.
5. **A proper noun or a confidential project name** on a public surface. A published name is indexed and archived.

## What makes a green worthless

- A failing probe and a healthy target are indistinguishable if the error is swallowed. Require, next to the
  refusal, a target whose answer must be "yes".
- A `curl -o /dev/null -w '%{http_code}'` on an application with fallback returns 200 on any path.
- A guard that skips itself by announcing it did not run.
- A ratchet that goes down on an interrupted compilation locks an untenable reference.

## Conclude

Say what was run and what it gives, not "reviewed". If a point could not be verified, name it. A merged PR does not
put anything online by itself: know what each surface waits for to serve the change (a deployment, a pass).

## Seams to customize (placeholders)

- The table of guards per repository (`<DEPOT_*>`, `<workflow_*>`).
- The twin surfaces of the fleet (where to look for the twin).
- The hardcoded identifiers to track specific to the domain (`<CHAINE_ID>`, `<ENVIRONNEMENT>`, tenants).
