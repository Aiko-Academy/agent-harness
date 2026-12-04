---
name: evaluate-an-agent
description: "Measure the reliability of an agent or a guard at its WORST case (pass^k), by trajectory and not by output, on a set of real failures, with a regression ratchet. Use when evaluating an agent, an eval, pass^k, a trajectory, a guard's non-regression, or proving to a regulated client that the harness holds. (FR: evaluer un agent, pire cas)"
---

# Evaluate an agent

Reliability is the product: we measure the WORST case, not the average. The complete framework and the runner are
in [docs/agent-evals.md](../../docs/agent-evals.md) and [evals/run.py](../../evals/run.py); this skill says how
to use them and how to add a case without weakening the bar.

## The rule in one gesture

```
python3 evals/run.py            # pass^k against the baseline (k=5)
python3 evals/run.py --k 20     # raise the bar for a high-stakes gesture
python3 evals/run.py --poser    # freeze a rise, never by hand
```

## Add a case, without cheating

1. **Start from a REAL failure.** An invented case drifts towards the easy. Take a measured failure (a guard that
   let something through, an agent that concluded on a false green) and write the case that would have caught it.
   The `source` field NAMES the kept failure.
2. **Choose the family.** A deterministic guard plays here (`evals/cases/hooks/`, a tool call -> deny|allow). An
   agent trajectory is described (`evals/cases/agent/`, prompt -> expected steps
   + rubric) and plays on your runtime.
3. **Score the trajectory, not just the output.** The right answer by the wrong path (without launching the guard,
   without measuring) is luck. The rubric rewards the STEPS: guard launched first, verification on the source of
   truth, twin searched, conclusion counted.
4. **A witness that the failure cannot simulate.** If the verdict depends on the environment (an `add -A` is
   refused in a main tree, allowed in a worktree), the case SETS UP a disposable repository (`setup`): the witness
   is real. Place next to the case that must refuse a case that must pass.

## The traps of a lying eval

- **The average hides the worst case.** 95% success is one failure in twenty. pass^k makes it visible: raise k
  until the bar bites at the height of the risk.
- **A ratchet that lowers in silence.** The score never goes down without us writing it. `--poser` freezes a rise;
  a drop is a regression, not an update.
- **A case that passes too easily** keeps nothing. If it does not come from a real failure, it measures ease, not
  reliability.

## Seams to customize (locations)

- A hook case per guard specific to your fleet (`<DEPOT>`, `<DOMAINE>`), from a real failure.
- The execution of trajectories on your agent runtime (tool capture, scoring by rubric).
- The `--k` per risk class: higher for a high-stakes gesture.
