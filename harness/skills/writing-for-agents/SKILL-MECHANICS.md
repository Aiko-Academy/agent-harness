# Skill mechanics

The skill-specific branch of [`writing-for-agents`](SKILL.md): what changes when the document is a skill
(frontmatter, invocation choice, and router skills). Everything else on its writing is the universal reference in
`SKILL.md`.

## Invocation

Two choices, balancing the two loads:

- A **model-invoked** skill keeps a `description`, so the agent can trigger it on its own, and other skills can
  reach it. You can still type its name: model invocation *always* includes user scope; a description only adds
  agent discovery, never removing the human's. The description is the skill's highest-level context pointer, forced
  to stay loaded at all times: permanent context load in exchange for discoverability. A model-invoked skill whose
  content is all reference is also a hub for shared reference: another skill can invoke it, so the reference needed
  by several skills lives in one place. Mechanics: omit `disable-model-invocation`, and write a model-facing
  description carrying the trigger branches (the pointer writing rules of `SKILL.md` apply in full).
- A **user-invoked** skill removes the description from the agent's scope: only the human who types its name can
  invoke it, and no other skill can. Zero context load, but it spends cognitive load: you are the index that must
  remember it exists. Mechanics: set `disable-model-invocation: true`; the `description` becomes human-facing: a
  one-line summary, trigger lists removed.

Choose model invocation only when the agent must reach the skill on its own, or when another skill must. If it only
triggers by hand, make it user-invoked and pay no context load.

The shared reference needed by two user-invoked skills cannot live in either one: without a description, neither
can trigger the other. Push it into an ordinary file outside the skill system: an external reference that any skill
can point to.

## Splitting by invocation

The invocation split of the partition (the sequence split lives in `SKILL.md`): detach a model-invoked skill when
you have a distinct keyword that should trigger it alone (a trigger word you actually use in your prompts), or when
another skill must reach it. You pay a context load for the new always-loaded description, so this independent
scope must be worth it.

## Router skills

When user-invoked skills multiply beyond what you can remember, this accumulated cognitive load is treated by a
**router skill**: a single user-invoked skill that names the others and when to fetch each one, so the human has
one skill to remember instead of several. It can only point, never trigger them: user-invoked skills have no
description, so nothing but the human can reach them.

---

*Adapted from [`writing-for-agents`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
