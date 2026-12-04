# Upstream skills under the MIT licence (Matt Pocock)

Some skills of this folder are **adapted** (fitted to the house, cross-skill references rewired,
`agents/openai.yaml` sidecars removed) from the public repository
[`mattpocock/skills`](https://github.com/mattpocock/skills), under the MIT licence. They were first translated to
French; since 2026-10-24 they are back in English and carry their upstream names. The licence requires the notice
below to come with any copy or substantial portion.

Unlike the upstream Office skills (`docx`, `pptx`, `xlsx`, proprietary licence, cloned pinned and never committed,
see layer 4 bis of the README), the MIT licence allows a derivative to be committed. These skills are therefore
versioned here, adapted. An upstream update worth carrying over is read on the original repository; it is never
installed by a third-party CLI: `npx skills add` is published by vercel-labs (decommissioned), refused by layer 4
bis.

Skills concerned, with their upstream name:

| here | upstream | lot |
|---|---|---|
| `grilling` | `grilling` | 1 (2026-09-29) |
| `grill-me` | `grill-me` | 1 (2026-09-29) |
| `diagnosing-bugs` | `diagnosing-bugs` | 1 (2026-09-29) |
| `writing-for-agents` | `writing-for-agents` | 1 (2026-09-29) |
| `codebase-design` | `codebase-design` | 1 (2026-09-29) |
| `research` | `research` | 2 (2026-09-29) |
| `domain-modeling` | `domain-modeling` | 2 (2026-09-29) |
| `prototype` | `prototype` | 2 (2026-09-29) |
| `retro` | `retro` | 2 (2026-09-29) |
| `wayfinder` | `wayfinder` | 3 (2026-09-30) |

Adaptations of lot 2: `research` carries a house reservation (no note in a repository read by a third party).
`prototype` replaces the capture "on an issue tracker" with a throwaway branch and a pointer in the PR. `retro`
maps the two-stage upstream model (reviewer agent, `CODING_STANDARDS.md`) onto the house: the review is
`review-change`, the guards that refuse are the ten hooks, writing a guard is `ci-guard`, the judgement lives in
`CLAUDE.md`.

Adaptation of lot 3: `wayfinder` replaces the issue tracker and its tickets with a house convention, a decision map
in a single versioned Markdown file (`docs/cartes/<name>.md`) whose open questions are entries; the detail of a
decision lives in a linked artefact (commit, PR, branch, doc), not in the map. The upstream calls to `grilling`,
`domain-modeling`, `research` and `prototype` keep their upstream names. User-invoked skill
(`disable-model-invocation: true`), like upstream.

## Licence MIT

MIT License

Copyright (c) 2026 Matt Pocock

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO
THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
