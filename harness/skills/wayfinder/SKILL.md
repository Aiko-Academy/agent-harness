---
name: wayfinder
description: "Plan a job too big for one session as a map of decisions settled one at a time, in a versioned Markdown file, until the path to the destination is clear. User-invoked (/wayfinder), to draw a map from a vague idea or move on an existing one. (FR: carte de decisions, chantier trop gros)"
disable-model-invocation: true
---

A vague idea arrives, too big for a single session, wrapped in fog: the path from here to the **destination** is
not yet visible. Charting the course means finding that path, not rushing toward the destination. This skill draws
the course as a **map** (a single versioned Markdown file), then settles its **open questions** (decisions, not
construction slices to execute) one at a time until the route is clear.

The destination varies by project, and naming it is the first move: it gives shape to each question. It can be a
spec to deliver, a decision to lock before planning, or a change made in place like a data structure migration. The
map is domain-agnostic: engineering, course content, whatever fits the form.

## Plan, do not execute

The map **plans** by default: each question settles a decision, and the map is finished when the course is clear,
with nothing left to decide before someone goes to do the thing. The urge to do the work immediately is generally a
sign that you have reached the edge of the map and it is time to hand off. A project can lift this rule in its
**Notes**, bringing execution into the map itself; otherwise, produce decisions.

## Name, do not number

Each question and each decision carries a **title**. In everything the human reads (narration, Settled decisions),
refer to it by that title. A list of silent references reads poorly; titles are read at a glance. A link to the
artifact carrying the detail travels inside the title, it does not replace it.

## The map

The map is **a single Markdown file** in the working repository, `docs/cartes/<nom>.md`, the canonical artifact,
versioned and reread at the start of each session.

The map is an **index**, not a store: the detail of a decision (reasoning, prototype, research finding) lives in a
linked artifact (a commit, a PR, a disposable branch, a doc), and the map keeps only a one-line summary and the
link, as the `prototype` skill does. Thus the map stays short as the project advances.

Stable sections, in this order:

```markdown
## Destination

<what the end of this map looks like: the spec, the decision or the change toward which this
project finds its way. One or two lines; each session orients itself there before choosing a question.>

## Notes

<domain; skills each session must consult; durable preferences of this project.>

## Settled decisions

<!-- the index: one line per settled question, enough to judge relevance, then follow the link for the detail. -->

- Question title: one-line summary of the answer. [detail](link)

## Not yet specified

<!-- the fog: what is in scope but not yet sharp enough to make a question; will graduate as the frontier advances. -->

## Out of scope

<!-- work set aside from this project; closed, never graduates. -->

## Open questions

<!-- the frontier: one entry per living question. -->

### Question title

- Question: the decision or investigation this entry settles.
- Type: research | prototype | grilling | task
- Status: open | in progress
- Blocked by: Title of another question (nothing if ready to take now)
```

A question is **ready** (on the frontier) when every question blocking it has moved into Settled decisions and it
is not already `in progress`. To take it, set its status to `in progress` and save before any work, so a parallel
session leaves it; if others work at the same time, warn them (layer 0: worktree, `SendMessage` before writing a
shared file). Settle only **one question per session**, except for research questions.

## Question types

Each question is worked with a human (HITL) or alone by the agent (AFK). A HITL question is settled only in live
exchange: the agent never speaks on behalf of the human.

- **research** (AFK): read docs, a third-party API or a local resource to surface a fact on which a decision
  depends. Call the Skill tool with « research ». Use when knowledge outside the current repertoire is missing.
- **prototype** (HITL): raise the level of discussion with a concrete and cheap artifact to test (a plan, a draft,
  a piece of UI or logic). Call the Skill tool with « prototype »; link the prototype as an artifact. Use when
  "what it looks like" or "how it behaves" is the key question.
- **grilling** (HITL): the conversation, the default case. Call the Skill tool twice, with « grilling » and «
  domain-modeling ».
- **task** (HITL or AFK): manual work that must happen before a decision can be taken (sign up for a service to
  judge its API, open access, move data to see its shape). The only type that does rather than decides, and it
  earns its place by unblocking a decision. The agent leads it alone when it can (AFK); otherwise it hands the
  human a precise list (HITL). Settled when the work is done; the answer says what was done and the facts that
  result (or live secrets, new URLs, counts) on which subsequent questions depend.

## The fog

The map is **deliberately** incomplete: do not chart what you do not yet see. Beyond the living questions extends
the **fog of war**: the blurry view of decisions that are coming but cannot yet be fixed, because they hang on
questions still open. Settling a question clears the fog ahead of it, graduating what becomes specifiable into
fresh questions, one at a time, until the course is clear and no question remains.

The **Not yet specified** section is where this blurry view is written: the suspected question, the zone to
revisit. Everything there is in scope, just not sharp enough to make a question. The test is being able to state
the question precisely now, not being able to answer it:

- **a question** when it is already sharp, even blocked and not yet ready;
- **Not yet specified** when you cannot yet formulate it as sharply. Do not pre-cut the fog into pieces: a zone can
  graduate into several questions, or none.

Not yet specified excludes what is already settled, what is already a living question, and what is out of scope.

## Out of scope

The fog gathers only **toward** the destination. The destination fixes the scope, so work beyond it is **out of
scope**: it is not fog, and it does not go into Not yet specified. It takes its own section **Out of scope**: work
deliberately set aside from this project. It is the scope, not the sharpness, that places it there. Out of scope
never graduates; it returns only if the destination is redrawn, and then as a new project.

When a question already written turns out to be beyond the destination (misplaced at charting, or revealed by an
answer), **remove it from Open questions** and leave a line in Out of scope: the summary and why it is set aside.
It stays out of Settled decisions, which keeps the route actually traveled.

## Invocation

Two modes. In both, never settle more than one question per session, except for research questions.

### Trace the map

The user invokes with a vague idea.

1. **Name the destination.** Call the Skill tool twice, with « grilling » and « domain-modeling », to fix what the
   map finds its way toward: the spec, the decision or the change. The destination is settled first, because it
   fixes the scope.
2. **Chart the frontier.** Grill again, **in width** this time: spread out over the whole
  space rather than digging a single thread, to surface open decisions and the first steps ready now. **If nothing
  vague appears** (the course is already clear, the whole trip fits in one session), a map is useless: stop and ask
  the user how they want to proceed.
3. **Create the file** `docs/cartes/<nom>.md`: Destination and Notes filled, Settled decisions
  empty, the fog sketched in Not yet specified.
4. **Write the questions you can specify now** in Open questions, then fill in the
  `Blocked by` in a second pass (a question must exist before another names it). What is not yet specifiable stays
  in the fog.
5. **Launch research.** For each research question, open a sub-agent that calls the Skill tool
  with « research » to settle it in parallel, capturing its findings on a disposable branch `research/<name>` with
  a link from the question entry.
6. Stop: tracing is the work of a session; it settles nothing by hand.

### Advance on the map

The user invokes with a map (file path). A question is optional: without it, you choose the next decision.

1. Load the **map**: the overview, not every linked detail.
2. Choose the question. If the user names one, take it. Otherwise take the first ready question
  on the frontier, in order. **Take it**: status `in progress` before any work.
3. Settle it. **Zoom in as needed**: fetch the linked detail of any neighboring or settled question;
  call the skills named in the `## Notes` block. When in doubt, call the Skill tool twice, with « grilling » and «
  domain-modeling ».
4. Save: write the detail in its artifact (commit, PR, branch, doc), remove the question from
  Open questions, and add a line to Settled decisions (title, summary, link).
5. Graduate the fog that the answer makes specifiable: write the fresh questions
  (create then fill in the `Blocked by`) and remove from Not yet specified what now lives as a question. If the
  answer reveals a question is out of scope, place it there rather than settling it. If the decision invalidates
  other parts of the map, update or remove them.

The user can run ready questions in parallel: expect other sessions to edit the map at the same time. Work in a
worktree and commit your settled question.

---

*Adapted from [`wayfinder`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
