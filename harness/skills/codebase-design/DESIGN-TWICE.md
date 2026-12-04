# Design It Twice

When the user wants to explore alternative interfaces for a chosen deepening candidate, use this parallel sub-agent
pattern. Based on "Design It Twice" (Ousterhout): your first idea is unlikely to be the best.

Use the vocabulary of [SKILL.md](SKILL.md): **module**, **interface**, **seam**, **adapter**, **leverage**.

## Process

### 1. Frame the problem space

Before dispatching the sub-agents, write an explanation, for the user, of the problem space for the chosen
candidate:

- The constraints that any new interface should satisfy
- The dependencies it would rely on, and which category they fall into (see [DEEPEN.md](DEEPEN.md))
- An illustrative code sketch to anchor the constraints, not a proposal, just a way to make the constraints
  concrete

Show this to the user, then immediately move to step 2. The user reads and reflects while the sub-agents work in
parallel.

### 2. Dispatch the sub-agents

Dispatch 3 or more sub-agents in parallel. Each must produce a **radically different** interface for the deepened
module.

Prompt each sub-agent with a separate technical dossier (file paths, coupling details, dependency category from
[DEEPEN.md](DEEPEN.md), what sits behind the seam). The dossier is independent of the problem space
explanation from step 1. Give each agent a different design constraint:

- Agent 1: "Minimize the interface: aim for 1 to 3 entry points at most. Maximize leverage per entry point."
- Agent 2: "Maximize flexibility: support many use cases and extension."
- Agent 3: "Optimize for the most common caller: make the default case trivial."
- Agent 4 (if applicable): "Design around ports and adapters for dependencies across the seam."

Include in the dossier the vocabulary of [SKILL.md](SKILL.md) and that of `GLOSSARY.md` (if it exists) so that each
sub-agent names things consistently with the architecture language and the project's domain language.

Each sub-agent outputs:

1. The interface (types, methods, params, plus invariants, order, error modes)
2. A usage example showing how callers use it
3. What the implementation hides behind the seam
4. The dependency strategy and adapters (see [DEEPEN.md](DEEPEN.md))
5. The trade-offs: where leverage is high, where it is thin

### 3. Present and compare

Screen each design against [RED-FLAGS.md](RED-FLAGS.md) first; revise or drop a design that raises a flag, and
say which flag.

Present the designs one after the other so the user absorbs each one, then compare them in prose. Contrast by
**depth** (leverage at the interface), **locality** (where change concentrates), and **seam placement**.

After the comparison, give your own recommendation: which design you judge strongest and why. If elements of
different designs would combine well, propose a hybrid. Be decisive: the user wants a strong opinion, not a menu.
