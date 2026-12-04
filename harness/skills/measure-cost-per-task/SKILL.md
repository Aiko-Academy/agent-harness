---
name: measure-cost-per-task
description: "Measure the cost per successful task of an agent or AI flow, inference included, against the human cost it replaces. Use when the ROI of an agent, the cost per task, inference costs, a local against a frontier model in money, or proving a flow is worth its bill comes up. (FR: cout par tache, ROI d'un agent)"
---

# Measure the cost per successful task

The skill that separates a deployed engineer from a rebranded consultant: stating the full cost of a flow that
succeeds, including failed attempts, against the cost of the person it replaces. We sell this number, not "the
machine works".

Two formulas, single source of truth:

    cout par tache reussie = (cout modele + cout outillage, sur la periode) / taches REUSSIES sur la periode
    cout humain equivalent  = minutes humaines remplacees x taux horaire charge / 60

The divisor is the number of SUCCESSFUL tasks, never the number of executions: that is where failed attempts enter
the price, and that is what pre-sales calculations omit.

## Steps

1. Choose the flow: the smallest one that delivers a service a client would bill for. One flow, one line.
2. Write the success criterion BEFORE measuring. Without it, "successful" slips and the number lies.
3. Measure over at least a WEEK: one day captures a favorable case, a week captures the failures that set the true
   price. Record per task the served plan (local or frontier), the model, the tokens, the cost, the success
   according to the criterion, and the replaced human minutes.
4. Calculate the two formulas. The local cost (`local-gpu` or `local-cpu` plan) is nearly zero in money: carry
   machine amortization and energy in "tooling cost", never zero. The frontier cost is billed per token.
5. Conclude with a verdict: deploy and extend, rework the wiring, or abandon and say so. Give the 1 to N ratio
   against the human cost.

Completion: a DEFENSIBLE cost per successful task in a meeting, which carries the five together, its success
criterion written before, its period of at least one week, a non-zero tooling cost, and human supervision time
counted in. A number that misses one does not survive the first question.

## The routing log (automatic mode)

When the harness keeps a routing log (which task served by which plan, see the multi-plan execution routing
architecture), the probe READS it instead of a manual tally. One line per task:
`horodatage, flux, plan (local-gpu|local-cpu|frontiere), modele, jetons_entree, jetons_sortie, cout, reussite, minutes_humaines`.
The manually filled sheet carries the SAME fields: one replaces the other without changing the formula. As long as
the log does not exist, fill the sheet.

## Measured traps

- Token price taken for the task cost: the cost lives in attempts, round trips, tooling.
- Division by executions instead of successes: the error that embellishes every pre-sales calculation.
- Comparison to gross salary: the right base is the loaded rate (salary, charges, structure).
- Measurement of a single day: a week holds the true price.
- Forgetting your own supervision time: if every output needs review, those minutes are in the cost.
