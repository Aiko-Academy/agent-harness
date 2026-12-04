# Logic prototype

A single self-contained HTML file (a **shareable demo**) that lets anyone drive a state model by clicking buttons.
Use it when the question is about **business logic, state transitions or data shape**: the kind of thing that looks
reasonable on paper and only turns out wrong once pushed through real cases.

Since it is a single file with nothing to install, you can hand it to a non-developer (designer, product manager,
domain expert) and let them feel the model themselves. So it speaks their language, not the language of code.

## When this is the right form

- « Je ne suis pas sur que cette machine a etats gere le cas limite ou X puis Y. »
- « Ce modele de donnees me laisse-t-il vraiment representer le cas ou... »
- « Je veux sentir a quoi l'API devrait ressembler avant de l'ecrire. »
- Whenever someone wants to **press buttons and watch the state change**.

If the question is « a quoi ceci devrait ressembler », this is the wrong branch. Use
[PROTOTYPE-UI.md](PROTOTYPE-UI.md).

## Process

### 1. State the question

Before writing code, write down which state model and which question you are prototyping. One paragraph, at the top
of the demo (in a visible intro, not just a comment). A logic prototype that answers the wrong question is pure
waste, so make the question explicit so it can be checked later, whether the user looks now or comes back later.

### 2. Isolate the logic in a portable module

Put the real logic (the one that answers the question) in a single `<script>` block written as a small pure module
that could be extracted and dropped into the real code later. The page around it is disposable; this module is not.

The right form depends on the question:

- **A pure reducer**: `(etat, action) => etat`. Good when actions are discrete events and the state is a single
  value.
- **A state machine**: explicit states and transitions. Good when "which actions are even legal now" is part of the
  question.
- **A small set of pure functions** over a simple data type. Good when there is no implicit current state, just
  transformations.
- **A class or module with a clear method surface** when the logic really owns continuous internal state.

Choose the form that best fits the question asked, *not* the one easiest to wire to a page. Keep it pure: no DOM,
no `document`, no button handler reaching into it from the inside. The page calls it; nothing flows the other way.
This is what makes the prototype useful beyond its own life: once the question is answered, the reducer / machine /
set of valid functions lifts out on its own into the real module.

### 3. Build the shareable HTML file

One file, plain HTML/CSS/JS: no framework, no bundler, no server, everything inline so it opens with a double-click
and survives an email. Anyone must be able to run it by opening it.

Write it for a non-developer. Every label is in **domain language**, not code: buttons and state read like the
business, not like the reducer. Explain in simple words what is happening.

Lay it out with a clean hierarchy, top to bottom:

1. **Title and one-line explanation** of what this demo lets you explore (the question from step 1).
2. **Current state**: the full relevant state, rendered as a readable panel (labeled fields, not a raw JSON dump),
   re-rendered after each click so the change is visible. Where it helps a non-developer follow along, highlight
   what just changed.
3. **Free buttons**: one button per action, always available, so anyone can poke the model in any order. Each click
   dispatches its action and re-renders the state.
4. **Guided paths**: a set of **scenarios**, one per tab. Each tab carries a short description in plain language of
   the scenario (the situation it sets up and what to observe) and, below, the **buttons to press** for that
   scenario. Each step is a real button: clicking executes the action and moves to the next step. Starting a path
   resets to a known initial state so the scenario runs the same way every time.

Choose scenarios that show the awkward cases, hard to reason about on paper: the happy path, a tricky edge case, an
attempt at something that should be illegal.

Keep it clean but sober: clean typography, generous spacing, one accent color. No animations, no gadgets: nothing
competing with the state and the buttons.

### 4. Hand it over

Send the file, or open it for them. They will click through the paths and play freely when they get there; the
interesting moments are when they say « attends, ca ne devrait pas etre possible » or « tiens, je pensais que X
serait different »; these are bugs in the *idea*, which is the whole point. If they want new actions or a new
scenario, add them. Prototypes evolve.

### 5. Capture the answer and the prototype

Once the prototype has answered its question, capture the answer, then capture the prototype as described in
[SKILL](SKILL.md). The logic-specific mapping: the reducer / machine / set of valid functions lifts into the real
module (the decision, absorbed); the HTML shell goes on the disposable branch that keeps the prototype as primary
source, and, being a single self-contained file, it stays trivially replayable there.

## Anti-patterns

- **Do not add tests.** A prototype that needs tests is no longer a prototype.
- **Do not wire it to the real database.** Use in-memory state unless the question is precisely about persistence.
- **Do not generalize.** No "what if we wanted to support X later". The prototype answers one question.
- **Do not mix logic and page.** If the pure module references the DOM, `document` or button handlers, it is no
  longer liftable. Keep the page as a thin shell over a pure module.
- **Do not reach for a framework, a bundler or a server.** A file the recipient double-clicks; a React app or a dev
  server defeats "shareable".
- **Do not ship the HTML shell to production.** The page is optimized to be clicked by hand. The logic module
  behind it is what is worth keeping.
