# Performance numbers: seven questions before a verdict

Use this sidecar when a performance number will be reported or acted on: a before and after, a regression claim, a
hillclimb harness, a library, model or configuration choice. Answer each question with a run, not with a reading of
the code. A quick ballpark the user asked for may be one run: still answer questions 4 and 7, and say it is one run.
A choice between options is never a ballpark.

## Before you run

- Write the sentence you expect to ship ("export is 30 % faster at p50 on the 60k-row set") and the result that would
  change a decision. The questions test that sentence.
- Read the measurement script: what it times, counts and ignores.
- Read the machine's load (`uptime`, a pressure counter such as `/proc/pressure/cpu`). If it is busy and you cannot
  stop what runs, alternate the sides so both see the same noise, and say so.

## The seven questions

| # | question | what answers it |
|---|---|---|
| 1 | Why not double? | the limiter, named from a profile or counters taken in a run you do not report, mapped to source; a guess from the code is not a limiter |
| 2 | Were both sides tuned and run the same way? | same prompt, data, versions, flags, cache state and settings; a side on defaults compares configurations, not implementations |
| 3 | Does it break a limit? | the arithmetic: removing a piece that takes 10 % of the run gains at most about 11 %; a result past a limit measured a cache, a no-op or a bug |
| 4 | Did it error? | failures and non-success counted, outputs checked for correctness, not just presence |
| 5 | Does it reproduce? | at least five runs per side, alternating (A, B, A, B), median and range; a gap under the run-to-run spread is no difference |
| 6 | Does it matter? | the end-to-end path the user waits on, and the micro result as a share of it |
| 7 | Did the work happen inside the timed region? | the request reached the server, the rows were written, the result was used; no warm cache, skipped step or lazy work |

Call the verdict inconclusive when the limiter is unnamed, a side ran untuned, or questions 4 and 7 are unchecked.
Name the gap.

## Report

Lead with the verdict: faster, slower, no measurable difference, or inconclusive. Then the number with its unit, the
run count, the range and the limiter ("p50 41 ms to 33 ms, median of 7 runs per side, range 32 to 35 ms after, bound
by JSON parsing on one core"). Keep the runs, the spread and the limiter evidence next to the number.

## Search order for a fix

Cheapest first; stop when one meets the target: do not do it; do it once; do less; do it later; do it when nobody
waits; do it concurrently; do it cheaper.

## A hillclimb

For sustained work on one metric: a target paired with a floor of attempts (so a lucky early win cannot end it), a
harness frozen after its sensitivity is shown and printing its error and work counts, one change and one measurement
per step, keep or revert in full, one log row either way. Never claim a win from reading the code.

---

*Adapted from pstack (MIT): `benchmark-checklist`, `principle-explain-the-number`, playbooks `perf-issue` and
`hillclimb`. See [UPSTREAM-MIT-pstack.md](../UPSTREAM-MIT-pstack.md).*
