---
name: research
description: "Investigate a question against high-trust primary sources and record the findings in a Markdown file of the repository. Use when the user wants a topic researched, doc or API facts gathered, or background reading delegated. (FR: sources primaires)"
---

Spin up a **background agent** for the research, so you can keep working while it reads.

Its job:

1. Investigate the question against **primary sources** (official docs, source code, specifications, first-hand
   APIs), not a secondary account. Trace every claim back to the source that carries it.
2. Write the findings in a single Markdown file, citing the source of each claim.
3. File it where the repo already keeps this kind of note; follow the existing convention, and if there is none,
   put it in a sensible place and say where.

House note: never write these notes in a repo read by a third party (for example a `<DEPOT_CONTRATS>` read by a
<PARTENAIRE> or a <REGULATEUR>: zero tool trace). File them in the `docs/` of the working repo, or in the memory
store. One write per explicit path, never `add -A`.

---

*Adapted from [`research`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
