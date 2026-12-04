---
name: chain-safe-upgrade
description: "Upgrade an upgradeable contract (UUPS, proxy) without orphaning its immutables or breaking its storage layout, and prove it by a test. Use when an upgrade, a proxy, UUPS, an initializer, a new contract generation, or what an old one still holds comes up. (FR: mise a niveau, nouvelle generation)"
---

# Upgrade without orphaning

Pattern to evolve a proxy contract (UUPS or equivalent) without losing what it holds or corrupting its storage
layout. The rule that makes the difference: an IN PLACE upgrade keeps the proxy address that other contracts hold,
with its storage and roles; a REDEPLOYMENT orphans them. Immutables live in the implementation's bytecode, so they
change with each new implementation unless it is built with the same values.

## When to use

- Deploy a new generation of an upgradable contract.
- Know what an old generation still holds (roles, balances, authorities).
- Add a field to an already deployed contract without shifting its storage.

## The pattern

**Before writing a line.**

1. Ask the CHAIN what it carries: generation in service, guard shape, role holders replayed from the log. No
   address completed from memory, no outstanding copied.
2. Find the AUTHORIZATION path: which role authorizes the upgrade, and who is its admin (often a timelock, named in
   the tracer). There may be exceptions without a timelock.
3. Read the deployment tracer, not a memory.

**The test that must exist**, for each upgradable contract, in this order:

- deploy generation N, set a non-trivial state (a balance, a role, a scale);
- call `upgradeToAndCall` to N+1;
- re-read the state and compare it VALUE BY VALUE;
- verify that the immutables and constructor constants are identical;
- verify that the initializer of N+1 cannot be recalled;
- verify that the upgrade authorization refuses an address without the role.

A test that only checks that the call does not revert tests nothing: a shifted storage layout compiles, executes,
and returns wrong values.

**The storage layout.** Add a field AT THE END, never in the middle, never before an inheritance. A deleted
variable leaves its slot: replace it with a named reserve field. A reserve space (`uint256[N] __gap`) is
DECREMENTED by the number of added slots. Compare the outputs of `forge inspect <contrat> storageLayout` before and
after, do not re-read them from memory.

## Customizable seams (slots)

- `<DEPOT_CONTRATS>`: the sources of the upgradable contracts.
- `<ROLE_MISE_A_NIVEAU>` and `<ROLE_CONTROLE_ACCES>`: the authorization roles, and their admin.
- `<TRACEUR_DEPLOIEMENT>`: the file that is authoritative on the addresses in service.
- `<CHAINES>`: replay the audit on ALL chains where the contract lives.
- `<CONSOMMATEUR_EXTERNE>`: a third party that caches a value (e.g. `decimals()`) must be warned before a switch,
  not after.

## Witness

- The upgrade test compares the state value by value and refuses a missing authorization.
- `storageLayout` before/after is identical except for fields added at the end.
- After the switch, replay the AUDIT and not the list: role holder AND balance, on each chain. A removed generation
  name can still hold live assets; removing the administration role is not removing the operational roles.
