---
name: chain-static-analysis
description: "Set up and read Solidity static analysis (forge lint, solhint, slither) on a fleet's source contracts. Use when static analysis, Solidity lint, automated audit or slither comes up, or what checks a contract before a human. (FR: analyse statique, audit automatique)"
---

# Static analysis of contracts

Pattern to install Solidity static analysis on source contracts of a repository, and above all to READ it: a static
tool signals much true noise without consequence, so the noise must be calibrated once.

## When to use it

- Connect `forge lint`, slither or solhint to a contracts repository.
- Understand a finding and decide if it matters.
- Separate static analysis (the code) from an audit (what the contract MUST do).

## The pattern

1. **`forge lint` first**, because it is often already configured and free. Install it in ITS own job, not after
   formatting: a job that dies on formatting never reaches the lint, and its absence passes for green. Measure with
   a positive witness: zero findings, then a detector deliberately re-enabled that returns some, to prove the gate
   sees something.
2. **Slither next**, which sees what the compiler does not see: reentrancy, external call in a loop, uninitialized
   state variable, order of operations around a transfer. Freeze the selected detectors in a configuration file.
3. **Solhint only if a useful gap remains.** Two style linters that contradict each other cost more than they
   return.

**Calibrate the noise once.** An exclusion is decided PER DETECTOR, never per file, and is written with its reason.
An excluded file is a permanent blind spot; an excluded detector is a readable decision.

## Reading a finding (against the fleet invariants, not in the absolute)

| what the tool says | what to verify |
|---|---|
| reentrancy on a transfer | is the token guarded? does a policy wrapper act on `transfer` AND `transferFrom` |
| unverified external call | is it a `decimals()`? it is read, not assumed |
| shadowed state variable | is it an immutable? an upgrade preserves them, a redeployment orphans them |
| absence of access control | is the role the access control role, whose admin is the upgrade role? |

## Seams to customize (placeholders)

- `<DEPOT_CONTRATS>` and `<DOSSIER_SRC>`: where the sources to analyze live.
- `<CONFIG_FOUNDRY>`: the lint section and its exclusions, each with its reason.
- `<DEPOT_INTERFACES>`: if a second repository carries only ABIs and interfaces, a finding is not fixed there; the
  fix is made at the source and the republished ABI is verified there.
- `<SOURCE_AMONT>`: a base taken from upstream is not reformatted (the diff would become unreadable).

## Witness

- The gate is EMPTY, not silent: zero findings under the configuration, and a re-enabled detector that returns
  some. The two measurements distinguish a healthy gate from a gate that does not run.
- Each exclusion carries its reason in the configuration.
- Static analysis replaces neither the invariants (conservation) nor the reading of the deployed state.
