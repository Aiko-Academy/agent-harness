---
name: frontend-split-page
description: "Split a React page of more than a thousand lines into components, without changing the rendering, and prove it. Use when refactoring, splitting or slimming a React page or component, or when a file is too long to review. (FR: decouper une page)"
---

# Split a page without changing what it renders

## Identify targets

A measurement of the largest files in a front looks like this (example figures: the real measurement is taken on
the repo):

| file | `<DEPOT_A>` | `<DEPOT_B>` |
|---|---|---|
| `apps/platform/src/pages/Settings.tsx` | 1 900 | 1 900 |
| `apps/platform/src/pages/Reports.tsx` | 1 200 | 1 235 |
| `apps/platform/src/components/OutilComplexe.tsx` | 1 050 | |

A file identical in two tenants is split on both sides, in the same commit (skill `frontend-tenant-parity`). A file
that has already diverged between the two (here, a few dozen lines of difference) is reconciled BEFORE being split,
otherwise the split freezes the divergence.

## The rule that holds everything

**A split changes nothing visible.** So the witness is not the compilation, nor the unit test, it is the page open
before and after, in the same state, with the same data. A green `tsc` on a page that no longer mounts is a green
that proves nothing.

## The order

1. **Photograph the before.** Open the page in the browser, with a real session (`<COMPTE_TEST>`, never a real user
   account: tests move balances). Note what displays, the network calls, the console.
2. **Extract the inert pieces first**: constants, types, labels, small presentation components without state. One
   commit, one witness.
3. **Extract the stateful blocks next**, one per commit, keeping the state IN the parent page and passing props.
   Lifting state into a child component is a disguised behavior change.
4. **Do not introduce context** to avoid passing three props. A context changes the render order and re-renders, so
   the behavior.
5. **Review the open page after each commit.** Not at the end.

## What the split should drop along the way

- The `any`s that the length hid (skill `typing-debt`).
- The network calls duplicated in two branches of the same component.
- The hard-coded labels that should have gone through i18n.

Do not take the opportunity to fix a behavior: a commit that splits AND fixes cannot be reviewed, and its witness
can no longer say which of the two broke.

## Where to cut

Cut on what the page DOES, not on its size. A tab, a form section, a table and its filter bar, a dialog box. A cut
that produces `Settings.part1.tsx` has split nothing.

## The served weight

Splitting files does not split the bundle: `lazy()` does that. A front that serves two large chunks (one of over 1
MB) without a single `lazy()` in its `App.tsx`, and whose alert threshold was raised so Rollup would stay silent,
has lightened nothing: it turned off the witness. A comparable front that splits by `lazy()` serves many small
chunks. Raising an alert threshold lightens nothing.
