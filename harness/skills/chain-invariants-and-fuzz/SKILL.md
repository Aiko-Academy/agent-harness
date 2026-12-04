---
name: chain-invariants-and-fuzz
description: "Write Foundry invariant and fuzz tests for the conservation properties of a fleet's contracts, and wire the profile that runs them. Use when testing a contract, a conservation, a total that must hold, or when a unit test passes and the property stays unproven. (FR: tester un contrat, conservation)"
---

# Contract invariants and fuzz

Pattern to prove CONSERVATION properties of a contract (a total that must hold, a ledger that must equal a supply)
by invariant and by fuzz, instead of discovering them broken in production.

## When to use

- A unit test passes but the property remains unproven.
- A conservation is verified only in production, by a periodic probe.
- A test profile exists but nothing selects it.

## The pattern

1. **Measure what actually runs.** A profile declared in the configuration (number of passes, depth) applies ONLY
   if a variable selects it. A configuration that no variable chooses is an intention, not a gate: set the variable
   on the right job, and only that one.
2. **Transcribe the properties, do not invent them.** Conservations are often already written in prose: sum of
   emissions against supply, ledger of each holder against their balance, scale frozen at the constructor, in-place
   upgrade that preserves the immutables.
3. **An invariant is measured against a HANDLER**, not against a hand-written sequence of calls. The handler
   exposes the real actions (mint, burn, transfer, admit) and BOUNDS the inputs from a READ of the contract
   (decimals are read, not assumed). The invariant only re-reads.
4. **An invariant that cannot fail proves nothing.** Verify it by deliberately breaking the property once, and
   observing the red, before committing.

## Two Foundry traps

- `vm.prank` applies only to the NEXT call, and reading a role IS one. Read the role into a variable first:
  `bytes32 r = token.someRole(); vm.prank(admin); token.grantRole(r, x);`. Otherwise the prank goes into the read
  call and the refusal arrives in `setUp`.
- An activity witness is not an invariant. Forge evaluates invariants once AFTER `setUp` and BEFORE the first
  handler call: an invariant that requires the handler to have acted lives in `afterInvariant()`, otherwise it is
  true on a never-touched contract.

## Customizable seams (placeholders)

- `<DEPOT_CONTRATS>` and `<DOSSIER_TEST>`: where sources and tests live.
- `<PROFIL_CI>` and `<VARIABLE_PROFIL>`: the fuzz/invariant profile, and the variable that selects it.
- `<GRAINE_FUZZ>`: if a seed is shared with another repository, a counterexample replays identically there; do not
  change it.
- `<SONDE_PROD>`: the probe that verifies the same conservation in production, to double with an invariant.
- `<POINTS_RPC>`: for a fork test, pin a block, otherwise upstream state makes it fail for no reason.

## Witness

- Measurement before/after installing the profile: number of suites, tests, failures, passes and calls per
  invariant, to prove that the profile really runs.
- The deliberate break makes the targeted conservation fail and leaves the rest green: this is what proves that the
  invariant can fail.
- The fuzz verifies the code; a probe of deployed state remains necessary, because a correct contract badly
  deployed still breaks.
