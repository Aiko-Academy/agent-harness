---
name: factory-team
description: "Convene a team of specialist agents for a long or complex task, only after decide.py shows a team beats one agent (one agent, one writer with a review panel, or parallel units). Use when asked for a team, several agents, a review, persona or FX expert panel, or whether to parallelize. (FR: equipe d'agents)"
---

# Factory team: convene the team only when it beats one agent

A team costs more tokens than one agent (about 15 times a chat on Claude sub-agents) and loses on a chain of dependent
steps or when several agents write the same files. It wins on independent branches that each end on a check: research,
review from several angles, competing hypotheses, modules that own their files. The most frequent right answer is the
middle one: ONE writer, parallel readers and reviewers. Rules, sources and house costs: [`DECIDE.md`](DECIDE.md). Roles,
what each produces and reviews, and the engine that serves it: [`roles.json`](roles.json). The coordinator is the lead
session itself; a coordinating agent would add messages without producing anything.

## Steps

1. **Read the need, then the shape of the task.** First the need: why, for whom, the value expected, the out of
   scope, the business acceptance criteria. Then, with the files named: the units with disjoint outputs, their kind
   (read, review, write, mixed), whether each step depends on the previous one, whether units would write the same
   files, whether a deterministic check settles each unit, whether one agent already does it reliably (only with
   evidence: a previous run, or a quick single-agent try), which engines can serve the units (the local engine and the
   panel engines spend no frontier quota, sub-agents do). Done when every input of `decide.py` has an answer grounded in the task.
2. **Decide.** Run `python3 ~/.claude/skills/factory-team/decide.py --units N --kind ... --sequential ... --same-files ...
   --check ... --single-ok ... [--engine quota] [--review-streams N]` and paste its mode, size and reasons into the
   project log. SINGLE: do the work without this skill (a review panel at the end stays possible). TEAM on Claude
   sub-agents: show the owner the estimated cost (house costs in [`DECIDE.md`](DECIDE.md)) and wait for a yes. Done when
   the decision is in the log, and approved if it spends quota.
3. **Compose the team.** Take from `roles.json` only the roles the task needs: producing roles for the units, reviewing
   roles for the panel (5 by default, up to 8 for truly distinct audiences). Give each its engine. Done when every role
   has an engine and a reason to be there.
4. **Plan.** Write the plan with [[prompt-next-steps]] and its `MULTI-AGENT.md`: for every unit its inputs, outputs,
   contract, check, launch and judgment; the budget; the dependencies; one worktree per writing agent; a table of the
   units' state kept in the project log. For a long task the plan IS a next-steps prompt, so the work survives a change
   of session. Done when `python3 ~/.claude/skills/prompt-next-steps/verify-prompt.py <plan>` exits 0.
5. **Run by phases.** Frame (need and acceptance criteria: functional expert; split and interfaces: architect; threats
   and gates: security expert). Checks first (tester: red before any code, in its own invocation, done criteria agreed
   with the developer in a file; the developer never edits the tests). Build (one writer per file scope, in its own
   worktree; parallel units only in TEAM mode; codable volume on the local engine, under a check the lead session wrote;
   a first file within ten tool calls; a writer that stops early is sent back by a command hook that runs the unit's
   check and exits 2, see [`DECIDE.md`](DECIDE.md) section 6). Review (`review-panel.py` with the
   reviewing roles on two engines; a multimodal engine for images and video). Integrate (lead session; the functional expert's
   business acceptance criteria are checked, not only the tests; `git diff` on the test files and `git status` on the main
   tree are read, and a failed agent's tree before any relaunch). Owner gate before anything outgoing or irreversible.
   Done when every unit's check is green, every business criterion is met, and every panel proposal is applied or
   rejected with its reason.
6. **Measure and learn.** Compare the time and tokens spent per phase with the decision's assumption. When the decision
   proves wrong, add the case to `decide.py` and to [`DECIDE.md`](DECIDE.md) with what happened, and one dated line to
   the project log. At each model change, rerun one case without one role and drop what does not help. Done when that line is written, or the decision held.

## Review panel

`python3 ~/.claude/skills/factory-team/review-panel.py --files <pieces> --out <folder> [--roles ...] [--brief <context>] [--lang fr]`
runs every reviewing role on each panel engine with the same instruction, writes one answer per role and engine,
and `scores.tsv` from the last `SCORES:` line of each. It exits 1 if an answer failed after one retry, 2 if a channel is
missing (it names the variable), 3 if a piece contains a secret-like value; the pieces travel as untrusted content. Triage: two engines agreeing is a signal, one engine alone is
said as such, a proposal that breaks a house rule is rejected with its reason (about a third fell at triage on
2026-10-22). Only send what may leave the machine: a hosted engine is a third party.

The panel engines are declared in a JSON file that names env files and variable names, never a value:
`--engines-config`, then `$FACTORY_TEAM_ENGINES`, `~/.claude/factory-team-engines.json`,
`~/.harness/factory-team-engines.json`, and last [`engines.example.json`](engines.example.json) (the local engine of
`~/.harness/moteur.env` and one hosted engine). Kinds: `openai` (any OpenAI-compatible endpoint) and `gemini`.
`review-panel.py --check-engines` checks every channel without calling a model (exit 0, or 2 naming what is missing).

## Persona panel on a deck

To appraise a deck or document as its distinct readers would, in rounds, with every finding read against the source
before an edit, follow [`PERSONA-PANEL.md`](PERSONA-PANEL.md). It is the review panel with the audience in the seats:
fresh agents per profile, a key written before any answer, a round cap, an owner gate on new slides.

## FX expert panel

To review an FX, payments, market finance or on-chain FX document, convene the five domain roles of `roles.json`
(`fx-dealer`, `treasury-broker-dealer`, `defi-fx`, `research-economist`, `formula-pedagogy`) with the brief and
the triage of [`FX-PANEL.md`](FX-PANEL.md): accuracy, research value, and each formula explained, placed in the value
chain and illustrated.

## Pitfalls

| pitfall | countermeasure |
|---|---|
| Claude sub-agents for codable volume | the local engine under a check (about 710,000 tokens of quota spent on 2026-10-22 for a port a local engine would have typed) |
| a coordinating agent | the lead session coordinates |
| parallel writers on a chain or on shared files | SINGLE WRITER + PANEL |
| a panel taken as proof | a panel gives opinions; checks decide |
| a writer that grades its own work, a check weakened to turn green, agents that fail with no trace | separate reviewer, empty `git diff` on tests, first file in ten tool calls: [`DECIDE.md`](DECIDE.md) section 6 |
| confidential third-party material sent to a panel | the panel reads only what may leave the machine |
| a long task that lives only in the conversation | the plan is a next-steps prompt, checked by `verify-prompt.py` |
