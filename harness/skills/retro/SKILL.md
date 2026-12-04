---
name: retro
description: "Run the retrospective of a coding session and propose improvements to the agent's environment (navigation, guards, standards, tool economy) for the next passes. (FR: retrospective)"
disable-model-invocation: true
---

The owner asked for a **retrospective**. You propose improvements to the code agent **environment** to improve
future passes.

## Steps

1. Call the Skill tool with « writing-for-agents » for the writing style guide.

2. Read the primary sources of the session the owner specifies. This may mean digging into session logs on this
   machine. If the owner specifies no session, take the current one by default.

3. Look for improvement candidates in these categories.

- **Navigation**: Did the agent easily find the right files? Are there hidden dependencies between files? Would a
  **navigation pointer** help? _Use when_ the session took a long time to find information.
- **Automatic guards**: Are there automatic checks that would catch the errors made? Lint, typing, tests,
  filesystem checkers? First read the repository check command (its `lint`/`check` scripts in `package.json` or the
  build tool, its CI workflow), so that a check that already exists but sleeps or breaks silently is the finding,
  not a reinvention. A repository without a **guard** (no pre-commit hook nor CI job that runs its
  lint/typecheck/test) is itself a finding: an unlinted repository is a permanent missed opportunity, not a neutral
  defect. Here, the layer of the ten hooks (`~/.claude/hooks`, which REFUSE) holds the guards that stop an action;
  the skill `ci-guard` holds the writing of a CI guard, `unguarded-repo` the floor of a repository that has none.
  _Use when_ the agent made an error that a check could have caught, or when the repository has no guard.
- **Code standards**: Should the reviewing agent receive a new rule to enforce? Should an existing one be removed
  or clarified? First classify the violation: a **mechanical** one (fixed syntactic pattern, banned API, import
  form, file location rule) gets a deterministic check, period: a rule in the repository linter, a new pre-commit
  hook, a new CI job, depending on what the language and the existing guard make cheapest. Prefer building the
  check to writing the rule (skill `ci-guard`). Reserve the repository `CLAUDE.md` for real **judgments**
  (cross-file coherence, « sticks to the surrounding style », anything no guard can replace). The reviewing agent,
  here, is the skill `review-change`. _Use when_ the reviewer missed an error.
- **Global CLAUDE.md**: Are there steering instructions to move to repository standards (or automatic checks)
  instead? _Use when_ the CLAUDE.md is particularly large, in the repository OR in the global scope
  (`~/.claude/CLAUDE.md`, layer 0).
- **Tool economy**: Did the agent make costly tool calls that could be rationalized? Is custom tooling (CLI, MCP)
  particularly token-hungry? _Use when_ the agent made a costly tool call.
- **No-ops**: Look in steering files for instructions that do not change the agent behavior. _Use when_ steering
  files are large and heavy.
- **Information access**: Look for opportunities to increase the agent access to information. Connect dev server
  logs, read-only access to third-party services. _Use when_ crucial information was not available to the agent.

4. Present these candidates to the owner, by order of severity.

## Reference

### Implementation versus review

Remember that all work goes through two steps: implementation and review. The implementation agent suffers the
highest **context pressure**. It is responsible for exploration, writing code and debugging failures.

The review agent suffers the lowest context pressure: it receives a diff, so no exploration. Often it has neither
to write code nor to debug.

So it is the review agent that should impose code standards, not the implementation agent. Here, this review is the
skill `review-change`, and the guards that mechanically refuse are the ten hooks.

### Files

You have access to several files of the fleet:

- `CLAUDE.md` (layer 0 in `~/.claude/CLAUDE.md`, repository layer in each repository): pushed into the context
  window of every agent. Use very sparingly, especially for **navigation pointers** to other files.
- The **ten hooks** (`~/.claude/hooks`): what STOPS an action. A prose rule refuses nothing; a mechanical guard,
  yes. The skill `ci-guard` holds their writing.
- Docs: use them as reference files, pointed to by other files. Look for existing docs before writing one.
- Skills (`~/.claude/skills`): use a skill for doc (its description enters the agent context) or for a user-invoked
  command. Follow the advice of the skill `writing-for-agents`.
- Memory store: what is not derivable from code (project state, preferences, lessons) lives there, one line per
  subject.

---

*Adapted from [`retro`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
