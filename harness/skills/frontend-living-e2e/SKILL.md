---
name: frontend-living-e2e
description: "Make the Playwright suites of a front usable as witnesses, sort those that fail for their own reasons, and write a new suite that will not rot. Use when an e2e suite is red, end-to-end tests of the front come up, or a journey must join the net. (FR: suite e2e rouge, tests de bout en bout)"
---

# Make e2e suites witnesses again

## The state

A front can carry dozens of `*.spec.ts` suites under `apps/platform/e2e`. **The old ones often fail on outdated
texts and routes, not on the server.** A suite that fails for its own reasons has stopped being a witness: we learn
to ignore its red, and the day it tells the truth, nobody looks.

The one that holds is the one that asserts nothing about texts: for example a sweep suite that visits all pages
(`balayage-des-pages.spec.ts`) and flags every 4xx and 5xx, without checking a single label.

## The sort, in three piles

For each suite, run it and read the CAUSE of the failure, not the count:

| cause | verdict |
|---|---|
| a text or a label changed | the suite asserted decoration: **rewrite** on a role or a stable identifier, or delete |
| a route disappeared or moved | **rewrite** against the live route, and ask why no guard saw the move |
| an account, a balance, starting data | **rewrite**: a suite that depends on a balance breaks at every pass |
| the server responds badly | **keep**: it is a real red, it waited |

Do not leave a fourth pile "to see later". A suite we do not fix is deleted: zero suites is better than a suite we
ignore, because zero does not lie.

## Write a suite that does not rot

1. **Target a role, not a text.** `getByRole('button', { name: /…/i })` survives a translation;
   `getByText('Valider')` does not. For what must be stable, put a `data-testid` in the component.
2. **Assert only what the change guarantees.** A suite that checks the full rendering of a page fails at every
   presentation tweak.
3. **Never depend on a balance.** Read the live value before, act, read again after, compare the DIFFERENCE.
4. **The account is `<COMPTE_TEST>` with `<VAR_SECRET>`, never a real user account**: suites move balances, and
   these balances count for someone.
5. **A suite concludes by counting** what it visited, like the sweep suite announces its pages. A suite that turns
   green on zero pages visited is the most common false green.

## The trap of simulated authentication

A simulated authentication requires a domain distinct from the served origin, otherwise the session lands on the
same origin as the application and the suite passes locally and fails online, or the reverse.

## What an e2e suite must not replace

It does not prove a deployment. The witness of a deployment is the open page, the served piece, `#root` not empty.
It also does not prove an external invariant (an accounting conservation, the state of a third-party system): this
is read at its source of truth, never in the suite.
