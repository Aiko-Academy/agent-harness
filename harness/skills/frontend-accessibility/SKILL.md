---
name: frontend-accessibility
description: "Set up and read accessibility on the front surfaces of a React application (platform, showcase, consoles). Use when accessibility, a11y, a screen reader, contrast, keyboard navigation, or making a page compliant for an institution comes up. (FR: accessibilite, contraste)"
---

# Accessibility of institutional surfaces

## The state

A front may have no accessibility tool in its `package.json`: neither `eslint-plugin-jsx-a11y`, nor `axe-core`.
When surfaces are shown to `<AUDIENCE>` and served under `<DOMAINE>`, the issue goes beyond comfort: a European
institution evaluating a provider looks at accessibility, and it is an obligation for a digital public service in
several jurisdictions.

## Install, in two steps

**1. The lint, which catches issues while writing.**

```bash
npm i -D eslint-plugin-jsx-a11y
```

In the ESLint configuration of each repository, the `recommended` preset, then a ratchet: the number of existing
violations is the reference, it never goes up (skill `ci-guard`). Demanding zero immediately on hundreds of
components blocks everyone behind known noise, and a guard that blocks on noise gets bypassed.

**2. The measurement on the rendered page, which catches what the lint cannot see.**

`axe-core` in the existing Playwright pass, on the pages that a scanning suite already visits (for example
`balayage-des-pages.spec.ts`, about forty pages). The lint sees neither the calculated contrast, nor the real tab
order, nor an `aria-label` that contradicts the visible text.

## The six defects this kind of front will produce

In order of expected frequency on a typical component base (shadcn plus Tailwind):

1. A button that is a `div` with an `onClick`: no focus, no keyboard activation.
2. A dialog box without a focus trap and without return to the trigger on closing.
3. A data table without `<th scope>`, unreadable by a screen reader from the second column.
4. Insufficient contrast on secondary text (`text-muted-foreground` on a light background).
5. A lone icon without an accessible name.
6. A form error message that is not linked to its field by `aria-describedby`, so never announced.

## The surfaces that escape the SPA lint

- **A console served by an auxiliary application with its own HTML**, so its own pass. The lint of the SPA does not
  see it: launch the measurement on each served surface, not just on the main repository.
- **An `aria-label` names the field, it does not tell a story.** It follows the interface language, like the rest
  of the text: no narrative where the interface does not carry one.
- **A multilingual site requires a correct `lang` on the root, and one that CHANGES with the chosen language**,
  otherwise the screen reader pronounces one language with the phonetics of another.

## Reading a finding

An accessibility violation is fixed at the source of the component, not on the page. A `Button` from
`components/ui/` fixed makes all its occurrences fall; the same defect fixed on a page will return on the next
page. And if the component is duplicated between two tenants, fix it on both sides in the same commit (skill
`frontend-tenant-parity`).
