# UI prototype

Generates **several radically different UI variants** on a single route, switchable from a floating bar at the
bottom. The user switches between variants in the browser, picks one (or takes bits from each), then throws the
rest away.

If the question is about logic/state rather than appearance, this is the wrong branch. Use
[PROTOTYPE-LOGIC.md](PROTOTYPE-LOGIC.md).

## When this is the right form

- « A quoi cette page devrait-elle ressembler ? »
- « Je veux voir quelques options pour ce tableau de bord avant de m'engager. »
- « Essaie une autre disposition pour l'ecran de reglages. »
- Whenever the user would otherwise spend a day weighing three vague mockups in their head.

## Two sub-forms: strongly prefer sub-form A

An UI prototype is judged much more easily when it **bumps against the rest of the app**: real header, real
sidebar, real data, real density. A standalone disposable route is a void: each variant looks fine in isolation.
Take sub-form A as soon as there is a plausible host page. Go to sub-form B only if the prototype truly has no
nearby home.

### Sub-form A: adjusting an existing page (preferred)

The route already exists. The variants are rendered **on the same route**, kept by a URL parameter `?variant=`. The
existing data fetch, params and auth stay. Only the rendering switches. This is the default; take it unless there
is a precise reason.

If the prototype concerns something that does not yet have a page but *would naturally live in one* (a new section
of the dashboard, a new card on the settings screen, a new step in an existing flow), this is still sub-form A.
Mount the variants in the host page.

### Sub-form B: a new page (last resort)

Use A only when the prototyped thing truly has no existing page or home (e.g. a brand new high-level surface, or a
flow that does not sensibly fit anywhere).

Create a **disposable route** following the routing convention already in place. Do not invent a new high-level
structure. Name it so it is clearly a prototype (e.g. include the word `prototype` in the path or name). Same
`?variant=` pattern.

Before committing to sub-form B, check: is there truly no existing page to embed this in? An empty route hides
design problems that a populated page would expose.

In both sub-forms, the floating bar at the bottom is identical.

## Process

### 1. State the question and choose N

Default: **3 variants**. Beyond 5, it is no longer radically different but noise, so cap it there.

Write the plan in one line, at the prototype location or at the top of the file:

> « Trois variantes de la page de reglages, commutables par `?variant=`, sur la route `/reglages`
> existante. »

### 2. Generate radically different variants

Sketch each variant. Keep each one to:

- The page's goal and the data it has access to.
- The project's component library / style system (TailwindCSS, shadcn, MUI, plain CSS, whatever).
- A clear exported component name, e.g. `VarianteA`, `VarianteB`, `VarianteC`.

The variants must be **structurally different**: different layout, different information hierarchy, different
primary affordance, not just different colors. Three barely tweaked card grids is not an UI prototype, it is
wallpaper. If two sketches come out too similar, redo one with an explicit instruction « ne pas utiliser de grille
de cartes ».

### 3. Wire them together

Create a single switch component on the route:

```tsx
// pseudo-code, adapt to the project's framework
const variant = searchParams.get('variant') ?? 'A';
return (
  <>
    {variant === 'A' && <VarianteA {...data} />}
    {variant === 'B' && <VarianteB {...data} />}
    {variant === 'C' && <VarianteC {...data} />}
    <CommutateurPrototype variants={['A','B','C']} current={variant} />
  </>
);
```

Sub-form A (existing page): keep all the existing data fetch above the switch; only the rendered subtree changes
per variant.

Sub-form B (new page): the disposable route under `/prototype/<nom>` mounts the same switch.

### 4. Build the floating switch

A small bar in fixed position, bottom center, with three pieces:

- **Left arrow**: goes to the previous variant (loops).
- **Variant label**: shows the current variant key and, if the variant exports a name, that name too. E.g.
  `B (disposition barre laterale)`.
- **Right arrow**: goes forward (loops).

Behavior:

- Clicking an arrow updates the URL parameter (via the framework's router, e.g. `router.replace` on Next,
  `navigate` on React Router) so the variant is shareable and stable on reload.
- Keyboard: the `<-` and `->` arrows also loop. Do not intercept arrows when an `<input>`, a `<textarea>` or a
  `[contenteditable]` has focus.
- Visually distinct from the page (e.g. high-contrast pill, subtle shadow) so it is clearly outside the evaluated
  design.
- Hidden in production builds: keep on `process.env.NODE_ENV !== 'production'` or an equivalent check, so a stray
  prototype merge cannot ship the bar to users.

Put the switch in a single shared component so both sub-forms reuse it. Place it where the project's shared UI
lives.

### 5. Hand it over

Surface the URL (and the `?variant=` keys). The user will switch when they get there. The interesting feedback is
generally **« je veux l'en-tete de B avec la barre laterale de C »**, which is the real intended design.

### 6. Capture the answer and clean up

Once a variant has won, capture the answer (which variant and why), then capture the prototype as described in
[SKILL](SKILL.md). Fold the winner into the real code and move the rest to the disposable branch, not into main:

- **Sub-form A**: fold the winner into the existing page; remove the losing variants and the switch from main.
- **Sub-form B**: promote the winning variant to a real route; remove the disposable route and the switch from
  main.

The full set of variants is the primary source, so it lands on the disposable branch, not in the trash: variant
components and the switch left in main rot quickly and confuse the next reader.

## Anti-patterns

- **Variants that differ only by color or text.** That is a tweak, not a prototype. Real variants disagree on
  structure.
- **Sharing too much code between variants.** A shared `<Header>` is fine; a shared `<Layout>` defeats the point.
  Each variant must be free to throw away the layout.
- **Wiring variants to real mutations.** Read-only prototypes are fine. If a variant must mutate, point it at a
  stub: the question is « a quoi ceci doit ressembler », not « le back marche-t-il ».
- **Promoting the prototype directly to production.** Variant code was written under prototype constraints (no
  tests, minimal error handling). Rewrite it cleanly when folding it in.
