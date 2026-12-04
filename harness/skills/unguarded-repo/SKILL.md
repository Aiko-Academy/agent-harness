---
name: unguarded-repo
description: "Lay the floor of automatic checks on a repository that has none. Use when adding CI to a repository without any, deciding what a minimal repository must check, or judging if it is ready for several contributors. (FR: ajouter une CI, depot sans garde)"
---

# Install the floor on a bare repo

A repo without guards does not re-read faster, it re-reads slower: the reader plays the role of the guard, and they
get tired. The repo to treat first is the one carrying live state (a test chain, consoles watched by a third party,
runners that open a state) and that nothing verifies: the risk is highest there.

## The five floors, in order

1. **Build.** The project build (for example `forge build` on the contracts side, the build on the application
   side). A repo that does not build in CI builds on one machine only, that of whoever wrote the last commit.
2. **Type.** `tsc --noEmit` on the TypeScript side. Without it, a signature that gains a parameter without its
   callers following makes no noise: a bundler transpiles without verifying.
3. **Test.** `forge test -vv`, the application suite. Existing test functions become a witness the day they run on
   every push, not before.
4. **Format.** `forge fmt --check`, the format linter. Classic trap: the job dies before reaching it, so its
   absence is masked. Place it in a job that depends on nothing.
5. **Perimeter.** A guard that refuses what has no business being there: a secret, a `.env`, a committed build
   artifact, a path outside the intended folder. A perimeter guard with its baseline.

## The installation order matters

Installing all five at once makes a repo red that nobody looks at. Install in order, and make each floor green
before the next. If a floor cannot be green right away, install it as a ratchet with its reference and a dated
reason, never as `continue-on-error`: a job that cannot fail is not a guard.

## What the floor does not replace

The invariants that really matter are often not in the code but in the live state (a chain, a database, what is
served). Those are verified by runners and by the log. The floor serves to make the repo stand up; business
invariants are installed afterwards, by the `ci-guard` skill.

## Wire up

`.github/workflows/ci.yml`, one job per floor, the installation of dependencies when the guard is in Node, and an
entry in the repo's CLAUDE.md that names the guard and what it refuses.

## Seams to customize (locations)

- The exact build, test and format commands specific to the repo's stack.
- The perimeter guard and its baseline (what has no business being in THIS repo).
- The list of business invariants to install afterwards, specific to the domain (`<DOMAINE>`).
