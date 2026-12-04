---
name: diagnosing-bugs
description: "Diagnosis loop for hard bugs and performance regressions. Use when the user asks to diagnose or debug, or reports something broken, throwing, failing or slow. (FR: « diagnostique », « debugge ça », rame)"
---

# Diagnosing a bug

A discipline for hard bugs. Skip a phase only with explicit justification.

A performance number to report or act on: answer the seven questions of [PERF.md](PERF.md) first.

While exploring the code, read `GLOSSARY.md` (if it exists) to build a clear mental model of the modules involved,
and look at the ADRs for the area you are touching.

## Redact

This skill makes you show commands, outputs and captured artifacts. **Redact every secret first**: write
`<CAVIARDE>` in its place. Build the loops around environment variables, so the secret stays in the environment
rather than in what you show. Captured artifacts carry authentication headers: quote only the lines that carry the
signal.

If the redacted output is not enough to diagnose, say so and ask the user.

## Phase 1: build a feedback loop

**This is the skill.** Everything else is mechanical. If you have a **tight** signal of success/failure for the bug
(one that goes red on *this* bug), you will find the cause; bisecting, hypothesis testing and instrumentation only
consume it. Without it, no amount of code contemplation will save you.

Spend disproportionate effort here. **Be aggressive. Be inventive. Refuse to give up.**

### Ways to build one, roughly in this order

1. **Failing test** at the seam that reaches the bug: unit, integration, e2e.
2. **curl / HTTP script** against a running dev server.
3. **CLI invocation** with a fixture input, diffing stdout against a known-good snapshot.
4. **Headless browser script** (Playwright / Puppeteer) that drives the UI and asserts on the DOM/console/network.
5. **Replay of a captured trace.** Save a real request / payload / event log to disk; replay it through the code
   path, isolated.
6. **Disposable bench.** Set up a minimal subset of the system (one service, simulated dependencies) that exercises
   the bug path with a single function call.
7. **Property / fuzz loop.** If the bug is "sometimes wrong output", run 1000 random inputs and look for the
   failure mode.
8. **Bisection bench.** If the bug appeared between two known states (commit, dataset, version), automate "start at
   state X, check, restart" so you can pass it to `git bisect run`.
9. **Differential loop.** Feed the same input to the old version against the new one (or two configs) and diff the
   outputs.
10. **Bash script with human in the loop.** Last resort. If a human must click,
    drive-*them* with `scripts/human-in-the-loop.template.sh` so the loop stays structured.
    The captured output comes back to you.

Build the right feedback loop, and the bug is 90% solved.

### Tighten the loop

Treat the loop as a product. Once you have *a* loop, **tighten it**:

- Can I make it faster? (Cache the setup, skip irrelevant init, narrow the test scope.)
- Can I make the signal sharper? (Assert on the precise symptom, not on "didn't crash".)
- Can I make it more deterministic? (Freeze time, fix the RNG seed, isolate the file system, freeze the network.)

An unstable 30 s loop is barely better than no loop; a deterministic 2 s loop is tight, a debugging superpower.

### Non-deterministic bugs

The goal is not a clean replay but a **higher reproduction rate**. Loop the trigger 100 times, parallelize, add
stress, narrow the timing windows, inject pauses. A bug that breaks 50% of the time is debuggable; at 1%, no: raise
the rate until it becomes so.

### When you really cannot build a loop

Stop and say so explicitly. List what you tried. Ask the user for: (a) access to the environment that reproduces
it, (b) a redacted captured artifact (HAR file, log dump, core dump, timestamped screenshot), or (c) permission to
add temporary instrumentation in production. Do **not** move to a hypothesis without a loop.

### Completion criterion: a tight loop that goes red

Phase 1 is done when the loop is **tight** and **capable of red**: you can name **one command** (a script path, a
test invocation, a curl) that you have **already run at least once** (show the invocation and its output,
redacted), and that is:

- [ ] **Capable of red**: it drives the real bug path and asserts the **exact symptom of the user**, so it can go
  red on this bug and green once fixed. Not "runs without error"; it must be able to *catch this precise bug*.
- [ ] **Deterministic**: same verdict every run (flaky bugs: a fixed and high reproduction rate, as above).
- [ ] **Fast**: seconds, not minutes.
- [ ] **Agent-runnable**: you can run it unsupervised; a human in the loop only via
  `scripts/human-in-the-loop.template.sh`.

If you catch yourself reading code to build a theory before this command exists, **stop: jumping straight to a
hypothesis is exactly the flaw this skill prevents.** No command capable of red, no phase 2.

## Phase 2: reproduce + minimize

Run the loop. Watch it go red when the bug appears.

Confirm:

- [ ] The loop produces the failure mode the **user** described, not some other nearby failure by chance. Wrong bug
  = wrong fix.
- [ ] The failure is reproducible over several runs (or, for non-deterministic bugs, at a rate high enough to debug
  against).
- [ ] You have captured the exact symptom (error message, wrong output, slow timing) so the following phases verify
  that the fix truly addresses it.

### Minimize

Once red, shrink the replay to the **smallest scenario that still goes red**. Cut inputs, callers, config, data and
steps **one by one**, rerunning the loop after each cut, and keep only what carries the failure.

Why: a minimal replay narrows the hypothesis space in phase 3 (fewer moving parts to suspect) and becomes the clean
regression test in phase 5.

Done when **every remaining element is load-bearing**: removing one makes the loop go green.

Do not move on until you have reproduced **and** minimized.

## Phase 3: formulate hypotheses

Generate **3 to 5 ranked hypotheses** before testing any. Generating a single hypothesis anchors on the first
plausible idea.

Each hypothesis must be **falsifiable**: state the prediction it makes.

> Format: "If <X> is the cause, then <changing Y> will make the bug disappear / <changing Z>
> will worsen it."

If you cannot state the prediction, the hypothesis is a hunch: discard it or sharpen it.

**Show the ranked list to the user before testing.** They often have domain knowledge that immediately re-ranks it
("we just deployed a change to nº 3"), or know of hypotheses already ruled out. Cheap checkpoint, big time saver.
Do not block on it; proceed with your ranking if the user is absent.

## Phase 4: instrument

Each probe must correspond to a precise prediction from phase 3. **Change one variable at a time.**

Tool preference:

1. **Debugger / REPL inspection** if the environment allows it. A breakpoint is worth ten logs.
2. **Targeted logs** at the boundaries that distinguish the hypotheses.
3. Never "log everything then grep".

**Tag each debug log** with a unique prefix, e.g. `[DEBUG-a4f2]`. Final cleanup becomes a single grep. Untagged
logs survive; tagged ones die.

**Perf branch.** For performance regressions, logs are generally wrong. Instead: establish a baseline (timing
bench, `performance.now()`, profiler, query plan), then bisect. Measure first, fix second.

## Phase 5: fix + regression test

Write the regression test **before the fix**, but only if a **correct seam** exists.

A correct seam exercises the **real bug pattern** as it occurs at the call site. If the only seam available is too
shallow (test with a single caller when the bug requires multiple callers, unit test unable to replay the chain
that triggered the bug), a regression test there gives false confidence.

**If no correct seam exists, that is the report.** Note it. The code architecture prevents locking down the bug.
Flag it for the next phase.

If a correct seam exists:

1. Turn the minimized replay into a failing test at that seam.
2. Watch it fail. If you forced the red by mutating code or a fixture, `diff` against a pristine copy to prove the mutation landed before you trust it.
3. Apply the fix.
4. Watch it pass.
5. Rerun the phase 1 feedback loop against the original (non-minimized) scenario.

## Phase 6: cleanup

Required before declaring done:

- [ ] The original replay no longer reproduces (rerun the phase 1 loop)
- [ ] The regression test passes (or the absence of a seam is documented)
- [ ] All `[DEBUG-...]` instrumentation removed (`grep` the prefix)
- [ ] Disposable prototypes deleted (or moved to a clearly marked debug location)
- [ ] The hypothesis that proved correct is stated in the commit / PR message, so the next person debugging learns

---

*Adapted from [`diagnosing-bugs`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
