#!/usr/bin/env python3
"""Go/no-go of the factory-team skill: is a team of agents worth it for this task, or should one agent do it?
Answers come from the lead session's reading of the task; the rules come from DECIDE.md (sources there). The output is
one of three modes, with the team size and the reasons, to paste into the project log:

  SINGLE                one agent (the lead session) does the work; at most a review panel at the end
  SINGLE WRITER + PANEL one writer, plus parallel readers or reviewers (research, review from several angles, tests)
  TEAM                  several units in parallel, each with disjoint outputs and its own check

Usage: python3 decide.py --units N --kind read|review|write|mixed --sequential yes|no --same-files yes|no
                         --check yes|no --single-ok yes|no [--engine free|quota] [--review-streams N]
       python3 decide.py --selftest      (replays the calibration cases of DECIDE.md, exit 1 on a mismatch)"""
import argparse, sys

def decide(units, kind, sequential, same_files, check, single_ok, engine="free", review_streams=2):
    why = []
    if single_ok:
        return "SINGLE", 1, ["one agent already does this reliably: a team only adds coordination and tokens"]
    if units < 2:
        return "SINGLE", 1, ["the work does not split into independent units"]
    if kind in ("read", "review"):
        size = min(units, 8) if kind == "review" else min(units, 5)
        why.append("independent reading or reviewing branches: parallel exploration pays (Anthropic research system, Claude Code agent teams)")
        if kind == "review" and units > 5:
            why.append("review panel: 5 personas by default, up to 8 only when each one stands for a truly distinct audience")
        if engine == "quota":
            why.append("on Claude sub-agents a team costs about 15 times a chat: run the units on the local engine or the panel engines first")
        return "TEAM", size, why
    if sequential:
        why.append("each step depends on the previous one: parallel writers lose (up to -70% on sequential planning, Google and MIT 2025)")
        return "SINGLE WRITER + PANEL", 1, why + ["parallel units only for research before, and review after"]
    if same_files:
        why.append("units would write the same files or conventions: implicit decisions collide (Cognition, Claude Code docs)")
        return "SINGLE WRITER + PANEL", 1, why
    if not check:
        why.append("no deterministic check settles a unit's output: more writers multiply errors (MAST 2025); write the check first")
        return "SINGLE WRITER + PANEL", 1, why
    if kind == "mixed":
        why.append("mixed work: one writer keeps the conventions, readers and reviewers run in parallel")
        return "SINGLE WRITER + PANEL", 1, why
    cap = 5 if engine == "free" else max(1, review_streams)
    size = min(units, cap)
    why.append("disjoint outputs, a check per unit, no chain: parallel writers pay (3 to 5 units, Claude Code agent teams)")
    if engine == "quota":
        why.append("writers on Claude sub-agents are capped by the code streams a human can review (%d)" % review_streams)
    return "TEAM", size, why

# Calibration: real cases of the harness (DECIDE.md, section 4). The rules must reproduce them.
CASES = [
    ("panel of 8 personas reviewing a skill (22/10)", dict(units=8, kind="review", sequential=False, same_files=False, check=True, single_ok=False), ("TEAM", 8)),
    ("web research on team sizing, 3 questions (22/10)", dict(units=3, kind="read", sequential=False, same_files=False, check=True, single_ok=False), ("TEAM", 3)),
    ("port of 29 screens under a fixed API and tests (22/10)", dict(units=29, kind="write", sequential=False, same_files=False, check=True, single_ok=False, engine="free"), ("TEAM", 5)),
    ("same port on Claude sub-agents", dict(units=29, kind="write", sequential=False, same_files=False, check=True, single_ok=False, engine="quota", review_streams=2), ("TEAM", 2)),
    ("cross-chain FX Solidity, the check is what is being written (14/10)", dict(units=3, kind="write", sequential=True, same_files=False, check=False, single_ok=False), ("SINGLE WRITER + PANEL", 1)),
    ("film storyboard, 12 parts tied by their seams (22/10)", dict(units=12, kind="write", sequential=True, same_files=False, check=True, single_ok=False), ("SINGLE WRITER + PANEL", 1)),
    ("rename a skill and translate it (22/10)", dict(units=4, kind="mixed", sequential=False, same_files=False, check=True, single_ok=False), ("SINGLE WRITER + PANEL", 1)),
    ("one-line fix", dict(units=1, kind="write", sequential=False, same_files=False, check=True, single_ok=True), ("SINGLE", 1)),
    ("two units adding functions to one shared module (practitioners, Hacker News)", dict(units=2, kind="write", sequential=False, same_files=True, check=True, single_ok=False), ("SINGLE WRITER + PANEL", 1)),
    ("short, well-scoped edit over 3 files that one agent does reliably", dict(units=3, kind="write", sequential=False, same_files=False, check=True, single_ok=True), ("SINGLE", 1)),
    ("one indivisible hard task (a single proof, a single migration)", dict(units=1, kind="write", sequential=False, same_files=False, check=True, single_ok=False), ("SINGLE", 1)),
    ("four independent documents with no acceptance criterion yet", dict(units=4, kind="write", sequential=False, same_files=False, check=False, single_ok=False), ("SINGLE WRITER + PANEL", 1)),
    ("FX expert panel, 5 domain reviewers of a model note, material kept on the lead's engine (03/12)", dict(units=5, kind="review", sequential=False, same_files=False, check=False, single_ok=False, engine="quota", review_streams=5), ("TEAM", 5)),
]

def yes(v):
    v = v.strip().lower()
    if v in ("yes", "y", "oui", "o", "true", "1"): return True
    if v in ("no", "n", "non", "false", "0"): return False
    raise argparse.ArgumentTypeError("expected yes or no, got %r" % v)

if __name__ == "__main__":
    if "--selftest" in sys.argv:
        bad = 0
        for name, kw, want in CASES:
            mode, size, _ = decide(**kw)
            ok = (mode, size) == want
            bad += not ok
            print("%s  %-62s %s, %d%s" % ("ok  " if ok else "FAIL", name, mode, size, "" if ok else "  (expected %s, %d)" % want))
        print("calibration: %d/%d" % (len(CASES) - bad, len(CASES)))
        sys.exit(1 if bad else 0)
    ap = argparse.ArgumentParser()
    ap.add_argument("--units", type=int, required=True); ap.add_argument("--kind", choices=["read", "review", "write", "mixed"], required=True)
    for f in ("sequential", "same-files", "check", "single-ok"): ap.add_argument("--" + f, required=True, type=yes)
    ap.add_argument("--engine", choices=["free", "quota"], default="free"); ap.add_argument("--review-streams", type=int, default=2)
    a = ap.parse_args()
    mode, size, why = decide(a.units, a.kind, a.sequential, a.same_files, a.check, a.single_ok, a.engine, a.review_streams)
    print("mode: %s" % mode)
    print("parallel units: %d" % size)
    for w in why: print("- " + w)
    if mode != "SINGLE":
        print("engines: readers and reviewers on the panel engines (review-panel.py, no frontier quota); codable units on the "
              "local engine under a check; the lead session keeps judgment and integration; Claude sub-agents only when a unit "
              "needs tools the local engine lacks, within the budget the owner approved")
