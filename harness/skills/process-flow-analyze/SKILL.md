---
name: process-flow-analyze
description: "Analyze a process flow diagram (UML sequence, a partner's export) against the chain, checking the on-chain calls (names, signers, order, reverts) against the ABIs and tracers; the contract is authoritative. Use when a sequence diagram, a settlement flow or an exchange schema must be reviewed or confronted with the contract. (FR: diagramme de sequence, flux de reglement)"
---

# Analyze a process flow against the chain

A diagram draws an intention. The contract imposes a form. The skill confronts the two and returns a gap PER CALL,
never an impression.

## The order

1. **Name the use case and the LIVE contract.** A given flow rules on a precise contract (ex.
   `<CONTRAT_REGLEMENT>`), not on a retired generation. The address is read in the tracker
   (`<DEPOT_CONTRATS>/deployments/`, field of the live contract), never from memory. Several generations can carry
   the SAME ABI: binding to the wrong one yields an empty position, without reverting.
2. **Extract each on-chain call.** The arrows to the settlement engine, in order. Separate a settlement call from a
   compliance call.
3. **Verify each call against the ABI.** The contract is authoritative:
   - the exact NAME (`settle` in the drawing is `settleLeg` in the ABI; `openColl` is `openCollateralLeg`),
   - the arguments (a `jeton` in the drawing is the `token` of `payLeg`),
   - the imposed SIGNER (a role, or an identity: `OPERATOR_ROLE`, otherwise `NotThePayer`
     or `NotTheReceiver`),
   - the imposed ORDER and the revert that proves it (`deliverLeg` before `payLeg` yields `NoPayLeg`).
4. **Measure roles ON THE CHAIN, not in the doc.** Read the role hash on the contract (`OPERATOR_ROLE()`), do not
   assume it. `cast call <contrat> "hasRole(bytes32,address)(bool)"
   <role> <compte>`. Place a NEGATIVE WITNESS next to it (`0x0` must yield false): a probe that
   always returns true proves nothing.
5. **Conclude by counting.** One gap per call: name, order, signer, missing role, each cites its measurement.

## The traps that yield a false green

- **`declare -A` fails on macOS bash 3.2.** A loop over an associative array not created targets ALWAYS the same
  address (the last one) and yields the same true for all. Write the calls one by one, address in clear, and verify
  that each line prints ITS address.
- **A role on one contract is not the same role on another.** The same key (`<ADRESSE_CONTRAT>`) can carry
  `OPERATOR_ROLE` on one contract and NOT on another. Each contract has its own catalog of roles: measure on EACH.
- **A compliance step is not a settlement call.** A verification (`verifierConformite`, an attestation registry) is
  a distinct step, sometimes absent from the ABI of the settlement contract. An attestation may need to be FRESH (a
  validity, ex. 3600 s) at EACH leg: two legs far apart in time can yield `AttestationExpiree`.
- **An argument name is not a function name.** `payLeg(token)` does not mean that a function `token` exists.

## The RPCs and where the contract lives

| chain | RPC | note |
|---|---|---|
| `<CHAINE_A>` (`<CHAINE_ID>`) | `<RPC_A_PUBLIC>` | use cases served by this chain |
| `<CHAINE_B>` (`<CHAINE_ID>`) | `<VAR_RPC>` (`.env.local` of `<DEPOT_CONTRATS>`), public `<HOTE_RPC_PUBLIC>` | a public RPC can be pruned: state reading (`hasRole`) passes, a log is read on an archive node |

The ABIs live in `<DEPOT_CONTRATS>/abi/`, the trackers in `<DEPOT_CONTRATS>/deployments/`, the canonical order
expected by the partner in the interface document they consume. If this repository is READ by a third party
(<PARTENAIRE>, <REGULATEUR>), it is READ and never modified: zero tool trace.

## The template: opening of a two-leg settlement (the contract, to measure on the chain)

`<CONTRAT_REGLEMENT> <ADRESSE_CONTRAT>`, `OPERATOR_ROLE() <HASH_ROLE>`.

| order | real call | signer | revert if violated |
|---|---|---|---|
| 0 | `openDeal(dealId, payer, receiver)` | the role `OPERATOR_ROLE` | role absent |
| 1 | `payLeg(dealId, ref, token, amount, deadline)` | the payer of the deal | `NotThePayer` |
| 2 | `deliverLeg(ref, asset, amount)` | the receiver of the deal | `NotTheReceiver`, or `NoPayLeg` if before the payment leg |
| exit | `cancelPayLeg(ref)` | anyone, after `deadline` | returns funds to the payer |

`openDeal` needs the `receiver`: it cannot precede the acceptance of the deal. A diagram that opens it first has an
order gap.

Draw the corrected schema: skill `process-flow-draw`.
