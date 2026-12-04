---
name: prototype
description: "Build a throwaway prototype to answer a design question. Use when the user wants to check whether a state model or a logic holds, or explore what a UI should look like. (FR: prototype jetable)"
---

# Prototype

A prototype is **disposable code that answers a question**. The question decides the form.

## Choose a branch

Identify which question is being asked, from the user's prompt, the surrounding code, or by asking if they are
there:

- **« Cette logique / ce modele d'etat tient-il ? »** -> [PROTOTYPE-LOGIC.md](PROTOTYPE-LOGIC.md). Build a
  single shareable HTML file (free buttons plus guided paths by tabs) that pushes the state machine into cases hard
  to reason about on paper, and that a non-developer can pilot.
- **« A quoi ceci devrait-il ressembler ? »** -> [PROTOTYPE-UI.md](PROTOTYPE-UI.md). Generate several radically
  different UI variants on a single route, switchable by a URL parameter and a floating bar at the bottom.

The two branches produce very different artifacts, so getting it wrong wastes the whole prototype. If the question
is truly ambiguous and the user is unreachable, choose the branch that best fits the surrounding code (a backend
module -> logic; a page or component -> UI) and state the hypothesis at the top of the prototype.

## Rules valid for both

1. **Disposable from day one, and marked as such.** Place the prototype code near where it will really serve (next
   to the module or page it prototypes) so the context is evident, but name it so a passing reader sees it is a
   prototype, not production. For a disposable UI route, respect the existing routing convention; do not invent a
   new top-level structure.
2. **Trivial to launch.** A UI prototype starts with a single command in the project task launcher: `pnpm <nom>`,
   `python <chemin>`, `bun <chemin>`, etc. A logic demo is a single HTML file the user opens with a double-click.
   In both cases, no reasoning is required to start.
3. **No persistence by default.** State lives in memory. Persistence is the thing the prototype *verifies*, not a
   dependency. If the question is explicitly about a database, type a sandbox database or a local file with a clear
   name « PROTOTYPE, a effacer ».
4. **Zero polish.** No tests, no error handling beyond what makes the prototype *launchable*, no abstractions. The
   goal is to learn fast.
5. **Surface the state.** After each action (logic) or on each variant switch (UI), print or render the full
   relevant state so the user sees what changed.
6. **Capture it once finished.** Fold every validated decision into the real code, then capture the prototype
   itself as a **primary source**: commit it on a disposable branch, out of main, and leave a pointer to that
   branch in the **PR** (or the implementation commit). Also capture the answer (the verdict and the question it
   settled) in the PR or a commit. The main branch keeps only the validated decision.

---

*Adapted from [`prototype`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
