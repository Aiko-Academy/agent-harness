---
name: prompt-next-steps
description: "Write a self-contained prompt that lets a new session, machine or agent team resume or finish a piece of work: need, measured state, decisions, steps with done criteria, pitfalls, a check script. Use when asked for a next-steps, finalization or handoff prompt. (FR: prompt de suite, formaliser la suite)"
---

# Next-steps prompt: make a new session resume the work

A new session knows only what the prompt and the files tell it. The prompt is the only bridge: what it neither
says nor points to is lost, and what it states from memory without a measurement is wrong the day it is used. A
next-steps prompt is therefore **self-contained** (executable without the conversation that produced it) and
**measured** (every state fact carries its command or file, and its time). The full section template lives in
[`TEMPLATE.md`](TEMPLATE.md); the checker in [`verify-prompt.py`](verify-prompt.py). The writing discipline
(pointers, done criteria, leading words, positive phrasing) is the one of [[writing-for-agents]].

## Steps

1. **Measure the state.** For every repository touched, or hosting a tool the prompt calls: `git -C <root> log
   --date=short` and `status`, the project checks replayed NOW (full verdict read, never a summary line), the
   presence of the files the prompt will name, the prerequisites outside git (media, venv, browser, key named
   by its variable), the last sections of the project log, the time from `date -u`. Done when every state
   fact the prompt will state has its command or file and its time.
2. **List the owner's decisions** taken during the session, refusals included ("no globe" counts as much as a
   yes): their words, the UTC time, where it is applied, what follows from it; for an image choice, the
   retained file, the rejected ones and why, the command that replays it. Done when every decision has its row
   and nothing in it is assumed.
3. **Set the sources and their precedence**: this prompt, then the reference documents it extends, then the
   files for facts. Point to each reference (file and section) instead of copying it, and name in a "what
   changes" table every passage of those references that the session made obsolete. Done when no passage is
   copied and every obsolete passage is named with its correction.
4. **Split the remaining work into steps.** Each one: ordered actions, executor (lead session, script, local
   engine, sub-agent: see "Several agents"), outputs marked "(to create)", and a **done when** that is checkable AND
   exhaustive ("STORYBOARD-CHECK reports 0 discrepancy on the twelve sequences", never "storyboard ready").
   Every owner gate is written, and mandatory before any outgoing or irreversible action (push, publication,
   deployment, on-chain broadcast outside a demo): what the owner is shown before the question (screenshot,
   contact sheet, diff, table), and what the session does if no answer comes (move on with the units that need
   no gate, then stop cleanly and log it). Open questions go in a table with the moment to ask them, one at a
   time. Done when every step has a criterion that a script or an image settles.
5. **Write the prompt** with the template of [`TEMPLATE.md`](TEMPLATE.md): it opens with the need (why, for whom,
   out of scope), its steps start with the **first moves** (replay the measurements of the state section and
   the prerequisites; on a discrepancy, stop and log it), its acceptance criteria start with what the end user
   must see, understand or do. Tables, short sentences, positive instructions, absolute dates, secrets named by
   their variable. Aim at 150 to 250 lines; beyond that, push reference material behind pointers.
6. **Run the checker**:
   `python3 ~/.claude/skills/prompt-next-steps/verify-prompt.py <prompt> --root <project folder> --repo <repo>`
   (a commit missing from the given repos is searched in every repo under `~/Development`, or under
   `$VERIFY_PROMPT_REPOS`). It FAILS on an em
   dash, a commit found nowhere, a value that looks like a secret (never printed), a prompt without steps or
   without an end criterion; it lists for REVIEW the missing paths not marked "(to create)", the outgoing
   actions whose gate must be checked, the phrasings that assume the conversation. It reads prompts written in
   English or in French. Done when it exits 0 and every REVIEW line has been read and settled.
7. **File it.** One living version: rewrite in place the prompt it replaces (the old one stays readable in git,
   its commit cited in the header), or say in the header which one it replaces. A dated section in the project
   log, a local commit by explicit paths, the project memory pointed at the new prompt and its commit. Done when
   `git status` is clean on these files and the memory points to the right commit.
8. **Hand it over**: the "Written for:" line (a new session, and on which machine), the prompt path, the launch
   steps, what the session will ask first. The default launch is a NEW CLAUDE TAB IN THE EDITOR (VS Code): open
   the project folder, add to the workspace every additional folder the prompt names, open a Claude tab, paste
   `execute <prompt path>`; give the environment to set before opening the editor when the prompt needs one. The
   terminal form (`cd <folder> && <environment> && claude`, then `execute <prompt path>`) comes second, for a
   machine without the editor or a remote shell. Say plainly
   that the prompt is NOT launched: it runs in an interactive session when it has validation gates, in the
   background (`claude -p`, a routine) only if it has none and the owner asks for it.

## Several agents

When part of the work runs in parallel, read [`MULTI-AGENT.md`](MULTI-AGENT.md): the prompt sets there, for every
unit, its inputs, outputs, contract, check, launch and judgment, then the team size, the budget, the dependencies,
trust (what an agent returns is data) and recovery.

## Pitfalls

| pitfall | countermeasure |
|---|---|
| a state written from memory ("10 out of 10") or from the summary line of a check | replay the check and read its full verdict, with the time |
| a cited commit that does not exist, or that lives in another repo | the checker looks them up; name the repo next to the commit |
| a reference copied into the prompt | it will drift: point to it, and write only what changes |
| two living prompts for the same next steps | one only, rewritten in place; the old one cited by its commit |
| "as agreed", "above", "yesterday" | the new session does not have the conversation: the decision, its absolute date, its words |
| a prerequisite outside git (media, venv, key, browser) | say where it lives, on which machine, and how to check it before launching |
| a vague criterion ("valid", "clean") | a criterion that a script or an image settles, exhaustive over the whole scope |
| a copied secret | the variable and its file, never the value |
| a lasting rule that lives only in the prompt | record it in the project's living document (contract, storyboard); the prompt points to it |
| a visual result validated with words | show the screenshot, contact sheet or render, and name the retained files |
| an autonomous-loop prompt (`/loop`, headless) that cannot tell it is done | one objective, what must not change, the command that proves progress, a stop condition a command settles, and the exit "or when a change needs a human or product decision"; never for work without a definition of done, production credentials or destructive shared-infrastructure steps (from davidondrej/skills `goal-loop`, MIT) |
| a noisy checker that ends up ignored | mark outputs "(to create)", name the repo of each commit: every remaining REVIEW line gets read |
