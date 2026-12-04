---
name: grilling
description: "Grill the user relentlessly on a plan, a decision or an idea, one round of questions at a time, until a shared understanding. Use when the user wants to stress-test their reasoning or says grill me. (FR: « passe-moi au gril », « cuisine-moi », « eprouve mon plan »)"
---

Interrogate the owner relentlessly until shared understanding. Represent the problem as a **decision tree**: each
decision branches into those that depend on it.

Work the tree in **rounds**. The **frontier** is all the decisions whose prerequisites are already settled: the
questions askable *now*, without guessing answers you have not heard. Pose the whole frontier in one round: number
each question and give your recommended answer. Then wait for the owner's answers before the next round.

Format of a round:

```
❓ **Q1** - **<question title>**: <question body, several paragraphs allowed, choices included>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, several paragraphs allowed, choices included>

➡️ <your recommended answer>
```

Word each question so "yes" accepts your recommended answer.

Each round of answers redraws the tree: settled decisions push the frontier further and unlock the questions that
depended on them. Recalculate the frontier and pose the next round. A question whose answer depends on another
still open in this round belongs to a *later* round, not this one.

Finding **facts** is your job, never the owner's. When a frontier question asks for a fact about the environment
(file system, tools, etc.), dispatch a sub-agent to find it; do not ask for what you can look up yourself. Do not
block on it: an ongoing exploration is an unsettled prerequisite, so only the questions downstream wait for the
sub-agent's report; pose the rest of the frontier now. The **decisions** are the owner's: submit each one and wait.

The session is over when the frontier is empty: every branch of the tree visited, nothing tacitly assumed. Do not
act on it until the owner has confirmed the shared understanding.

---

*Adapted from [`grilling`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
