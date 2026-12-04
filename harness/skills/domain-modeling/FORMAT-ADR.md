# ADR format

ADRs (Architecture Decision Records) live in `docs/adr/` and follow sequential numbering: `0001-slug.md`,
`0002-slug.md`, etc.

Create the `docs/adr/` folder lazily: only when the first ADR is needed.

## Template

```md
# {Short title of the decision}

{1 to 3 sentences: the context, what was decided, and why.}
```

That's it. An ADR can fit in one paragraph. The value is in recording *that* a decision was made and *why*, not in
filling out sections.

## Optional sections

Include them only when they add real value. Most ADRs won't need them.

- **Status** in frontmatter (`proposed | accepted | deprecated | superseded by ADR-NNNN`): useful when decisions
  are revisited
- **Options considered**: only when the rejected alternatives are worth remembering
- **Consequences**: only when non-obvious downstream effects need to be flagged

## Numbering

Scan `docs/adr/` for the highest existing number and increment by one.

## When to offer an ADR

All three must be true:

1. **Hard to reverse**: the cost of changing your mind later is real
2. **Surprising without context**: a future reader will look at the code and wonder « pourquoi diable ont-ils fait
   ainsi ? »
3. **The result of a real trade-off**: there were real alternatives and you chose one for specific reasons

If a decision is easy to reverse, skip it: you'll reverse it, that's all. If it's not surprising, no one will
wonder why. If there was no real alternative, there is nothing to record beyond « on a fait l'evident ».

### What qualifies

- **The architectural shape.** « On est en monorepo. » « Le modele d'ecriture est event-source, le modele de
  lecture est projete dans Postgres. »
- **Integration patterns between contexts.** « Commandes et Facturation communiquent par evenements de domaine, pas
  par HTTP synchrone. »
- **Committing technology choices.** Database, message bus, auth provider, deployment target. Not every library:
  only those that would take a quarter to replace.
- **Boundary and scope decisions.** « Les donnees Client sont possedees par le contexte Client ; les autres
  contextes les referencent par identifiant seulement. » The non-explicit ones are as valuable as the yeses.
- **Deliberate deviations from the obvious path.** « On fait du SQL manuel plutot qu'un ORM parce que X. » Anything
  where a reasonable reader would assume the opposite. This prevents the next person from "fixing" a choice that
  was deliberate.
- **Constraints invisible in the code.** « On ne peut pas utiliser AWS pour des raisons de conformite. » « Les
  temps de reponse doivent rester sous 200 ms a cause du contrat de l'API partenaire. »
- **Rejected alternatives when the rejection isn't obvious.** If you considered GraphQL and chose REST for subtle
  reasons, record it; otherwise someone will re-propose GraphQL in six months.
