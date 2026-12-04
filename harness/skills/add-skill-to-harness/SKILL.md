---
name: add-skill-to-harness
description: "Add a skill to the harness, pass the ratchet and the guards, install, push."
disable-model-invocation: true
---

# /add-skill-to-harness: the checklist for a new skill

Read first: the skill `writing-for-agents` (and its `SKILL-MECHANICS.md`), the header of
`scripts/measure-skills.sh`, and a short existing routing skill as the model. Use `git -C <repo>` for each git call.
In a shared tree another session may hold uncommitted paths: index by explicit path, never `add -A`, stash, amend, reset
or rebase there.

## 1. Where the skill lives

A skill in this repository is generic (a method) or a skeleton (a pattern whose private content lives in the
deployment's overlay at the seams, listed in `CLIENT-SEAMS.md`). A skill that names a client, a partner, a
chain, a machine of a fleet or a repository belongs in the deployment's overlay, not here.

## 2. Write it

1. Front matter: `name`, `description`, and `disable-model-invocation: true` for a command a person types. A skill a
   person types costs no context; a model-invoked one puts its description in every turn, so prefer user-invoked
   unless the agent must reach the skill on its own.
2. Description: at most one colon (an engine shell can drop a skill whose bare description carries a second one without
   a word; quote the value when it has one), at most 80 characters for a user-invoked skill.
3. Body: under 8,000 bytes, pointers to sources instead of copies, a done criterion at the end of each step, positive
   instructions, seams named as capitalised angle-bracket placeholders in a "Seams to customize" section (every placeholder
   used in the body is listed there and every listed one is used), no engine name, no client name.
4. Every command in it ran, or passed `bash -n`. Then the walk-through: read only the new `SKILL.md` and carry out its
   procedure on a real case in dry mode; write what it failed to say and fix the skill.

Done when the walk-through needed nothing outside the skill and its pointers.

## 3. Guards and ratchet

1. `python3 scripts/ci/leak-guard.py` and `python3 scripts/ci/provenance-guard.py`, each alone, rc read: no trace
   of a fleet, a partner or an engine name. These guards also run in CI and before every push.
2. `bash scripts/measure-skills.sh --verifier`, alone, rc read. A new skill, or a longer description, makes it red
   by design: it names the characters added.
3. `bash scripts/measure-skills.sh --poser`, then the verifier again: rc 0. The baseline
   `harness/skills-measure-baseline.tsv` is rewritten only by `--poser`, never by hand, and travels in the SAME commit.

## 4. Install, commit, push

1. `./scripts/install-harness.sh` (report mode, read the lines), then `--execute`, then once more: 0 to pose.
2. Commit by explicit path: the skill folders and the baseline. Message through `git commit -q -F - <<'MSG'`, with the
   ratchet figures in it. This repository ships to third parties: the commit carries no tool attribution line.
3. Push on the owner's word for this action, after `git fetch origin main` and `git log origin/main..HEAD` read just
   before; `git remote -v` first. A deployment that pins this repository by commit re-pins after the push.

Done when both guards and the verifier are rc 0, a second install says 0 to pose, `git status` shows no change on the
added paths and origin holds the commit.

## Pitfalls

- A gate followed by a filter returns the filter's rc: run each guard alone, then commit in the next command.
- A go-ahead given before a long wait covers the state at that time: re-read git before each outgoing action.
- A skill can be pulled by a deployment and also exist locally there: keep one home per skill.
