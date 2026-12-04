# Decide: one agent, one writer with a panel, or a team

Reference of the [`factory-team`](SKILL.md) skill. [`decide.py`](decide.py) applies these rules and replays the calibration
cases of section 4 (`--selftest`); every rule is covered by at least one case, and neutralizing any rule turns the
calibration red.

## 1. The question

A team pays when the work splits into independent branches that each end on a check; it loses on a chain of dependent
steps and when several agents write the same files. It always costs more tokens. The most frequent right answer is the
middle one: ONE writer keeps the conventions, readers and reviewers run in parallel.

## 2. Criteria

| criterion | the team wins when | one agent (or one writer) wins when | source and level of evidence |
|---|---|---|---|
| shape of the work | it splits into independent branches: research, review from several angles, competing hypotheses, modules that each own their files | each step depends on the previous one | Claude Code agent teams docs (recommended): "For sequential tasks, same-file edits, or work with many dependencies, a single session or subagents are more effective"; Google, MIT et al. 2025 (measured): from +80.8% on a decomposable task to -70% on sequential planning |
| writing | each unit writes its own files | units would write the same files or conventions | Claude Code docs (recommended): "Two teammates editing the same file leads to overwrites"; Cognition 2025 and 2026 (recommended): writing stays single-threaded |
| check | each unit ends on a deterministic check (test, oracle, script) | no check settles a unit's output | MAST 2025 (measured): 41% to 86.7% failure across seven multi-agent systems, mostly design and verification; Anthropic C compiler 2026: parallel agents held only with an oracle |
| baseline | one agent does not yet get it right | one agent already does it reliably | Google, MIT et al. 2025: diminishing returns once single-agent baselines exceed a certain performance |
| size | 3 to 5 parallel units; a review panel of 5 personas, up to 8 for truly distinct audiences | | Claude Code docs (recommended): "Start with 3-5 teammates", "Three focused teammates often outperform five scattered ones"; Anthropic research system: 3 to 5 sub-agents in parallel |
| cost | the units run on engines free of frontier quota (local engine, credit-billed hosted engine) | the units need Claude sub-agents and the gain is small | Anthropic (measured, internal): agents use about 4 times the tokens of a chat, multi-agent systems about 15 times |
| human review | outputs are checked by scripts | outputs are code a human must review | practitioners (opinion): 2 to 3 streams of real work per human, 5 to 7 on trivial fixes |

Full research, 34 sources, levels of evidence (in French): `docs/research-sizing-factory-team.md` in the harness
repository.
The quotes of this table were opened and read at the source on 2026-10-22.

## 3. Modes

| mode | what runs | when |
|---|---|---|
| SINGLE | the lead session alone; at most a review panel at the end | one agent does it reliably, or the work does not split |
| SINGLE WRITER + PANEL | one writer (the lead session, or one executor on the local engine) plus parallel readers and reviewers (research before, review panel after, tests from the tester) | a chain, shared files, no check yet, or mixed work |
| TEAM | 3 to 5 parallel units with disjoint outputs and a check each, plus the review panel; writers on Claude sub-agents are capped by the code streams a human can review | independent branches, disjoint outputs, a check per unit |

## 4. Calibration cases (real ones, replayed by `decide.py --selftest`)

| case | mode | what happened |
|---|---|---|
| panel of 8 personas reviewing a skill (22/10) | TEAM, 8 reviewers | 16 reviews on a local engine and a hosted one in about 4 minutes, no Claude quota; about a third of the proposals fell at triage |
| web research on team sizing, 3 questions (22/10) | TEAM, 3 readers | a hosted model grounded on web search: 61 to 70 s; the same collection by a Claude sub-agent: 204,869 tokens, 89 tool calls, 11 minutes |
| port of 29 screens under a fixed API and tests (22/10) | TEAM, 5 on the local engine | done by one Claude sub-agent: about 710,000 tokens of quota for work the local engine would have typed under the same tests |
| same port on Claude sub-agents | TEAM, 2 | writers capped by the human review streams |
| a cross-chain contract in Solidity, the check is what is being written (14/10) | SINGLE WRITER + PANEL | nothing was dispatched; the check was the work; 12/12 green with mutations replayed by the lead |
| film storyboard, 12 parts tied by their seams (22/10) | SINGLE WRITER + PANEL | parts are separate files, but every seam ties two parts |
| rename and translate a skill (22/10) | SINGLE WRITER + PANEL | the local engine drafted the translation, the lead rewrote the vocabulary, a script checked the structure |
| short edit over 3 files that one agent does reliably | SINGLE | |
| one indivisible hard task | SINGLE | |
| two units adding functions to one shared module (practitioners) | SINGLE WRITER + PANEL | line-by-line merges break |
| four documents with no acceptance criterion yet | SINGLE WRITER + PANEL | write the check first |
| one-line fix | SINGLE | |
| page performance of a VS Code tab, 2026-10-27: a test agent for the bench and a dev agent for the fix, in parallel | TEAM, 2 | the pair split on disjoint files with a measure as the check, and it held (bridge script time 209-227 ms to 116-122 ms); the first two background agents failed with no file written, a second test agent ran out of room, and the lead wrote the bench; narrow scopes and a first file within ten tool calls fixed it |
| FX expert panel on a model note and its formula guide, 2026-12-03: five domain reviewers (FX-PANEL.md), material kept on the lead's engine | TEAM, 5 on Claude sub-agents | 1,072,806 tokens, 237 tool calls, 11 to 15 minutes each in parallel; every worked example held, three to five reviewers converged on each real fault, two sourced figures were corrected after reading their source, structural proposals went to the owner |

A decision that proves wrong in use becomes a new case here and in `decide.py`, with what happened.

## 5. Costs measured on one installation, 2026-10-22 unless dated

| way of running units | cost |
|---|---|
| review panel on a local engine and a hosted one (`review-panel.py`) | no frontier quota; the hosted engine answers in 40 to 50 s, the local one (a single workstation GPU) in 2 to 4 min |
| research grounded on web search by a hosted model | credit, about 1 minute per question |
| one Claude sub-agent reading the web | about 200,000 tokens of quota |
| one Claude sub-agent porting code | about 710,000 tokens of quota |
| five Claude sub-agents reading a text | about 430,000 tokens of quota |
| five Claude sub-agents reviewing a 28-page document with 26 figures and web checks (FX expert panel, 2026-12-03) | 1,072,806 tokens of quota, about 215,000 each (191,123 to 240,225), 237 tool calls, 11 to 15 minutes each; 15 minutes of wall clock in parallel; the lead's triage and fixes not counted |

## 6. Running rules from primary sources, 2026-10-27

Sources read in full: Claude Code docs (best practices, agent teams, subagents, worktrees), Anthropic "Harness design for long-running apps" (read to its second table), agentpatterns.ai "Red-Green-Refactor with Agents".

| rule | source and level |
|---|---|
| a check that returns pass or fail, enforced by a Stop or TaskCompleted command hook that exits 2; a `prompt` or `agent` hook is not deterministic | Claude Code docs (recommended) |
| the writer and the judge in different contexts; the evaluator is tuned on its logs, it is a poor QA agent out of the box | Anthropic (measured, one team) |
| red, green and refactor as separate invocations; "do not modify the tests" in the green phase | agentpatterns.ai (opinion, cites METR 2025) |
| a reviewer gets the spec, read-only tools, and "skip style" | Claude Code docs (recommended) |
| one worktree per writer; a `cp` or a redirect escapes the checks | Claude Code docs (recommended) |
| the evaluator is worth its cost only beyond what the model does reliably alone; solo 20 min and 9 dollars against 6 h and 200 dollars for a working core feature | Anthropic (measured, one team) |
| a Claude sub-agent reviewer gets read-only tools (`Read, Grep, Glob`), enforced by the harness, and the brief "report only gaps that affect correctness, skip style" | Claude Code docs (recommended) |
| a failed background agent leaves no trace unless it writes a first file within ten tool calls and a progress file; the lead reads the tree before relaunching (two failures on 2026-10-27, the note's observation, not a source) | this installation |
| the developer brief says "minimum code, do not modify the tests, show the command and its output"; at acceptance `git diff` on the test files is empty | agentpatterns.ai, Claude Code docs |
| every part of a harness encodes a doubt about the model: at each model change rerun one case without one role | Anthropic (measured, one team) |
