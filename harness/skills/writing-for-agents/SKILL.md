---
name: writing-for-agents
description: "Write a document an agent reads (a skill, an AGENTS.md or CLAUDE.md, a document reached by a pointer). Use when creating or editing a skill, an AGENTS.md or a CLAUDE.md. (FR: ecrire un skill)"
---

Reference for writing any document an agent consumes: a skill, an `AGENTS.md` / `CLAUDE.md`, a document reached by
a pointer. The packaging differs, the writing does not: the same levers make each predictable, because the agent
follows the same *process* on each pass rather than producing the same output.

When the document you write is a skill, read [`SKILL-MECHANICS.md`](SKILL-MECHANICS.md) for the
frontmatter, the choice of invocation and the router skills.

## Context pointers

A **context pointer** (*context pointer*) is a reference held in the agent's context that names a subject out of
context and encodes the condition to reach it. The description of a skill is one; a line in `AGENTS.md` that names
a doc is the same object. It is the *label* of the pointer, not its target, that decides when the agent reaches the
subject, and with what reliability. An indispensable target behind a poorly labeled pointer is a variance bug:
sharpen the label first, and inline the subject only if sharpening fails.

A pointer does two things: say what the subject is, and list the **branches** that must trigger its reach (a branch
is a distinct case the document handles, so different passes traverse it differently). Every word of an
always-loaded pointer costs on each turn, so it deserves an even harder pruning than the body:

- **Put the trigger word first**: the pointer does its triggering work there.
- **One trigger per branch.** Synonyms that rename a single branch are a branch written twice; merge them and keep
  only the truly distinct branches.
- **Cut the identity the body already carries.**

## The two loads

Each document and pointer you add spends one of two budgets:

- The **context load** is the cost of the subject always loaded on the agent's window: a line of `AGENTS.md`, a
  skill description, everything that sits in the context on each turn, spending tokens and attention whether it
  triggers or not.
- The **cognitive load** is the cost on the human: which documents exist and when to go look them up. The human is
  the index. Not a cost to minimize: it is the price of human agency; spend it where human judgment matters, remove
  it where it does not.

The subject reached only by a pointer escapes the context load at the price of the pointer line; the subject with
no pointer at all rolls entirely on the cognitive load.

## Information hierarchy

A document is built from two types of content: the **steps** (the ordered actions the agent executes) and the
**reference** (definitions, rules, facts consulted on demand). The two mix freely: only steps (a recipe), only
reference (the rules of a review, this skill), or both. The central decision is where each piece sits on the
**information hierarchy**, a scale ranked by the urgency with which the agent needs the subject:

1. The **step in the file** is the primary tier: what the agent does, in order.
2. The **reference in the file** is consulted on demand. Often a legitimately flat set (each rule of a review on a
   rung), which is a good arrangement, not a smell.
3. The **disclosed reference** is pushed into a separate file, reached by a pointer, loaded only when the pointer
   triggers. It goes from a neighboring file in the same folder to a fully external reference that lives anywhere
   and that any document can point to.

Push too little down and the top swells; push too much and you hide subject the agent needs. This tension is the
whole decision.

**Progressive disclosure** (*progressive disclosure*) is the movement down the scale (out of the main file and
behind a pointer) so that the top stays readable. Not first a token optimization: this is how one protects the
hierarchy. The branching is the sharpest disclosure test: inline what every branch needs, and push behind a pointer
what only some branches reach. When a document has steps, a reference in the file that should be disclosed buries
them and makes the attention paid to them a coin flip: a lever of variance, not just of readability.

**Co-location** is the intra-file companion: where the scale decides *how far* a piece descends, co-location
decides *what sits next to it* once down. Keep the definition of a concept, its rules and its caveats under a
single heading rather than scattered, so that reading one part brings its neighbors. The test: the document must
read like documentation written for the agent. Grouped subject reads that way; scattered subject does not.
(Distinct from duplication: the latter repeats a meaning in two places; scattering fragments a meaning across
several.)

**Sprawl** (*sprawl*) is the failure mode here: a document simply too long, even when every line is live and
unique. Attention dilutes over excess, and each added line is one more to keep relevant. The remedy is the scale:
disclose the reference behind pointers, and split by branch or by sequence so that each path carries only its own.

## Steps and completion criteria

Each step ends on a **completion criterion**, the condition that tells the agent the work is done. Two properties
make it a lever:

- **Clarity**: does the agent distinguish done from not done? A vague marker (« comprehension atteinte ») invites
  **premature completion**: finishing the step before it is truly done, attention sliding toward *being finished*.
  The steps still visible downstream (the **post-completion steps**) provide the pull; the clarity of the criterion
  is the resistance. Defend in order: **sharpen the marker first** (local and cheap); only if it is irreducibly
  vague *and* you observe the rush, hide the later steps by splitting the sequence. Hiding only works across a real
  context frontier (a relay pass or a sub-agent dispatch; an inline call leaves the later steps in the context and
  frees nothing).
- **Demand**: how much it requires. « Chaque modele modifie recense » forces deep work where « produire une liste
  de changements » does not. Demand commands the **background work** (the digging the agent does in the work,
  latent in the label rather than written as a separate step), and it is not tied to steps: « chaque regle
  appliquee » binds a flat reference body as much as « chaque etape faite » binds a sequence, which is how an
  all-reference document still carries a bar of exhaustiveness.

The strongest criteria are both verifiable and exhaustive.

## When to split

Splitting a document in two spends one of the two loads, so split only when the cut deserves it:

- **By sequence**: split a suite of steps where the post-completion steps tempt the agent to rush the one in front
  of it. Keeping them out of sight forces more background work on the current task. Beware the inverse: merging
  sequences exposes the later steps of each to what follows, inviting premature completion.
- **By invocation**, specific to skills: see [`SKILL-MECHANICS.md`](SKILL-MECHANICS.md).

## Leading words

A **leading word** (*leading word*) is a compact concept already living in the model's pre-training and with which
the agent thinks while traversing the document (*lesson*, *fog of war*, *tracer bullets*). Repeated as a token,
never as a sentence, it accumulates a distributed definition and anchors a whole region of behavior in the fewest
tokens possible, recruiting priors the model already holds. Forging your own works if you define it clearly, but an
invented word recruits no prior: you pay in definition tokens what a pre-trained word gives for free; go look for
an existing word first.

It anchors twice. In the body, the *execution*: the agent goes looking for the same behavior each time the word
appears, and in the flat reference it focuses attention on a class of thing to look for. In a pointer, the
*invocation*: when the same word lives in your prompts, your docs and your code, the agent links this shared
language to the subject and reaches it more reliably.

Hunt for opportunities to refactor with leading words. A triptych spelled out in three places, a pointer spending a
sentence to designate an idea. Each is a passage calling to collapse into a single token:

- « rapide, deterministe, peu couteuse » -> *serree* (a *serree* loop).
- « une boucle a laquelle tu crois » -> *rouge*, turning a fuzzy gate into an observable binary state (the loop
  goes *rouge* on the bug, or not).

You win twice: fewer tokens, and a better hook where the agent hangs its thought. Assume that every document
carries redundancies that leading words remove. Go find them.

**Negation** is the failure mode next to this lever: steering by prohibition drags the forbidden behavior into the
context and makes it *more* available, not less. *Ne pense pas a un elephant*, and the elephant is all there is;
negation is a weak modifier that the strongly activated concept submerges, so the prohibition reads half as an
instruction to do it. Prompt the **positive**: state the target behavior (« ecris des commentaires d'une ligne »)
so that the prohibition is never uttered. A prohibition deserves its place only as a hard guardrail you cannot
formulate positively; even there, pair it with the positive so that attention lands on what to do.

## Pruning

- Keep each meaning in a **single source of truth**: one authoritative place, so that changing behavior is an edit
  in one place. **Duplication** (the same meaning in more than one place) costs in maintenance and tokens, and
  inflates the prominence of a meaning on the scale beyond its real rank. (The accidental inverse of a leading
  word, which repeats a token on purpose, never the meaning.)
- The **environment** is also a source of truth (`package.json`, config files, the folder layout, the `--help`
  output), and a document that restates it is a **cache**: a copy of a lookup, which deserves its load only if the
  lookup is costly. Cache what the agent cannot find by looking: the unwritten convention, the reason for a choice,
  the trap no config admits. Leave file or command lookups to the environment, where they cannot go stale.
- Check the **relevance** of each line: does it still bear on what the document does? A line loses its relevance by
  never bearing on the task (pure exposition, or a branch that should be disclosed) or by going stale as the
  behavior or the world it describes changes. Shorter documents are easier to keep relevant. Without pruning
  discipline, the default fate is **sediment**: stale layers that deposit because adding seems safe and removing
  seems risky, until you have to drill through them to find what is still live.
- Hunt **no-ops** sentence by sentence: an instruction the model already obeys by default pays a load to say
  nothing. The test (does it change behavior against the default?) is relative to the model, not the reader: two
  people disagreeing on a no-op are disagreeing on the default, and settle it by running the document, not by
  debating. When a sentence fails, delete the whole sentence rather than trimming words from it. The test also
  notes leading words: a word too weak to beat the default (*sois approfondi* when the agent already is roughly) is
  a no-op, and the remedy is a stronger word (*sans relache*), not another technique.

---

*Adapted from [`writing-for-agents`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
