# Agent harness: work rules (layer 0 template)

This file is **layer 0** of the harness: it is loaded in every agent session, regardless of the folder. It is a
TEMPLATE: the method rules below are the core of the product and are kept as is; the sections marked `<...>` are
seams that a deployment fills with its fleet (repos, machines, domain). What is specific to a repo lives in its own
CLAUDE.md. What must STOP an action lives in a hook: a prose rule refuses nothing.

## Writing

- Sober style: short sentences, tables, no emphasis capitals.
- **Never use the em dash** (the long dash character) in a response, a document, a commit message or a PR body: it
  is a tool signature. Use the punctuation the sentence really needs. Hyphens in compound words are normal.
- Documents: edit in place, run by run, never regenerate. A delivered document is checked as rendered.

## Git

- A commit message **always** goes through `git commit -q -F - <<'MSG' ... MSG`, delimiter between single quotes.
  Never `-m`: the shell executes the backticks of a double-quoted string and empties the message of its code names,
  without error.
- **CHECK the branch before every git write**: a background agent may have switched the tree. `git status` first,
  and `git -C <root> ...` rather than `cd <root> && git ...` (a `cd` persists from one command to the next, and the
  wrong target looks like an answer).
- Index **by explicit path** after `git status`, never `add -A`, `add .` or `commit -a`: a sweep takes files you
  did not want.
- **GitHub first** when a repo has several remotes: push to the main remote, then the replica. A bare push goes to
  the default remote, not necessarily the right one.
- **NO push without the owner arming it** for an outgoing action or one hard to undo. Force-push forbidden.
- A hook refuses the WHOLE command, executing none of it: an edit carrying an em dash, an `add -A` or a protected
  path does not go in the same command as a commit. Edit, then commit.
- A gate followed by a filter returns the output of the FILTER: a gate runs alone, its verdict is read, the commit
  comes in the next command.

## Measure

- **The contract is authoritative.** Ask the source of truth what it carries, never a document. Compare
  identifiers, fingerprints, not labels.
- **Discover, do not enumerate.** Replay the log; a list only returns "none of the N".
- **A green only proves its perimeter.** A failing probe and a healthy target are indistinguishable if the error is
  swallowed: choose a witness that the failure cannot fake, and place next to it a target whose answer must be
  "yes". Running a test is worth three reviews.
- **A witness that targets the wrong thing announces a failure that does not exist, and covers the one that does.**
  A body, a URL, an argument carrying braces or spaces is built in a VARIABLE, never in plain text in a `$(...)`.
- **`ssh` reads standard input**: in a `while read` loop, it swallows the list. Every remote call in a loop (`ssh`,
  `rsync`) closes its input with `</dev/null`, and a pass concludes by COUNTING the fact against the announcement.
- **A `2>/dev/null` turns a permission refusal into an empty value**, which looks like a missing key. An absence is
  proved by a command that distinguishes "no key" from "no right".
- **A long-standing green has ceased to be one**: before adding a gate, read the history of the neighbors; a gate
  red for weeks measures nothing anymore.

## Secrets

- No secret value in a file tracked by git, nor in memory (which travels and persists). Name the variable and the
  file that carry the secret (`<VAR_SECRET>`, `<FICHIER_ENV>`), never its value.
- A `.env` is read by masking by KEY NAME (`SECRET`, `KEY`, `PASSWORD`, `TOKEN`, `URL`), never by length: a
  truncation lets a shorter secret through.
- A decommissioned provider is not reused: no deployment, no CLI, no secret, no registration. What targets the
  service drops to zero, measured by an inventory.

## Seams to customize (what a deployment fills)

- `<DEPOTS>`: the list of repos in the fleet, their remote, their status (editable, read-only, external upstream),
  and for each the required git identity.
- `<MACHINES>`: the machines in the fleet, their names and roles (see
  [four-plan architecture](../docs/architecture/architecture-4-plans.md)), their schedule.
- `<ROUTAGE>`: the routing table by workspace (see
  [orchestration and routing](../docs/architecture/workspace-routing-orchestration.md)).
- `<DOMAINE>`: the rules specific to the regulated business served (what is sensitive, what does not leave, what
  the regulator reads).
- `<DEPOTS_PROTEGES>`: the repos read by a third party, or where any tool trace is forbidden, guarded by a hook.

## Memory

The fact store and its discipline: see [portable memory](../docs/architecture/portable-memory.md). One fact per
file, the description is the pointer, write at the floor of a small model, no secret.
