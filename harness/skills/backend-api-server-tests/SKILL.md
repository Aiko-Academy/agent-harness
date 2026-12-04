---
name: backend-api-server-tests
description: "Set up a test bench on an API server (routes, served functions, the plane that signs or moves balances) and pick where to start. Use when testing the backend, adding or changing a route, or asking what covers the signing code. (FR: tester le back, code qui signe)"
---

# Install a test bench on an API server

Pattern to cover an application server (Express or equivalent) that serves routes, ported functions, and a
sensitive plan (the one that signs, or that touches balances). The typical trap: tests exist but no runner opens
them, so they are documentation, not a guard.

## When to use it

- Add or modify a server route.
- Know what covers the sensitive code (signature, amounts, scales).
- Understand why a green test proves nothing.

## The pattern

1. **Measure the real coverage.** Count the served files, then the covered routes against the served routes, and
   WRITE the count. A green test only proves its perimeter.
2. **Verify that a runner opens the tests.** A file that imports `test` from `node:test` launched under another
   runner returns "No test suite found": this is not a failure, it is the wrong runner. A test that CI does not
   open is not a guard. Look at the neighbor before adding one.
3. **Test the ported functions by PARITY**, not by their absolute result: same token, same body, compare to what
   the old implementation returned.
4. **Never touch a live database from a test**: the production database holds the real balances. Test on a
   disposable database or against a double.

## The risk order

| rank | what | why |
|---|---|---|
| 1 | the sensitive plan (thresholds, hard cap) | a misread cap makes no noise |
| 2 | the code that signs | a key signs there; often ported without verification in parity |
| 3 | the functions with amounts and scales | matches, conversions, roundings |
| 4 | the authentication paths | the only correct ones to create or modify an account |

## Seams to customize (locations)

- `<DEPOT>` and `<SERVEUR_API>`: the server folder to cover.
- `<LANCEUR_TEST>`: the house runner (e.g. `tsx --test <dossier>/*.test.ts`), installed in CI.
- `<PLAN_SENSIBLE>`: the module that signs or applies thresholds.
- `<SERVEUR_DE_REFERENCE>`: an already well-covered server, to copy rather than reinvent.

## Witness

- A runner, in CI, OPENS the tests: the number of passed tests is non-zero and expected.
- The count of covered routes against served routes is written, not guessed.
- A test that prints an error reveals no secret: secrets are masked by KEY NAME, never by length, because a failed
  initialization can print the entire value.
