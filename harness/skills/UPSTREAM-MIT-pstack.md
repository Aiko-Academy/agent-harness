# Ideas taken from pstack under the MIT licence (Lauren Tan)

pstack is a plugin of the public repository [`cursor/plugins`](https://github.com/cursor/plugins), folder `pstack/`,
under the MIT licence. It is not installed: its ideas are ported, one by one, into skills of this product, each kept
only if a measured test shows it helps. The source is read at the pinned commit c742dd61, never from the moving head.
Ideas rewritten in our words owe nothing to the licence; the trail is kept anyway, and the notice below comes with any
copied portion. A skill that keeps a port carries the footer "Adapted from pstack (MIT)".

| here | upstream | state |
|---|---|---|
| codebase-design `RED-FLAGS.md`, screened in step 3 of `DESIGN-TWICE.md`, pointer from "Deep versus shallow" | `pstack/skills/architect/references/design-red-flags.md` | kept on 2026-11-08: a design rubric (names the hand-synced copies, one owner per piece of state, one way per task) met in 3 of 3 runs with the sidecar against 1 of 3 without, blind judge |
| diagnosing-bugs `PERF.md`, pointer at the top of `SKILL.md` | `pstack/skills/benchmark-checklist/SKILL.md`, `pstack/skills/principle-explain-the-number/SKILL.md`, `pstack/skills/poteto-mode/playbooks/perf-issue.md` and `hillclimb.md` | kept on 2026-11-08 by the owner's decision, before its second live day: a paper replay found 2 of 5 past performance verdicts missing a question that could have changed them; the first live day answered all seven questions and corrected a busy-share claim; the second-day reproduction was not run |

## Licence MIT

```
MIT License

Copyright (c) 2026 Lauren Tan

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
