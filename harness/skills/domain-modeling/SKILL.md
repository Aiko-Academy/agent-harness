---
name: domain-modeling
description: "Build and sharpen a project's domain model. Use when discussing code terminology, writing or editing a GLOSSARY.md, or recording or editing an ADR (architecture decision). (FR: terminologie, glossaire)"
---

# Modeling the domain

Actively build and sharpen the project's domain model as you design. This is the *active* discipline: challenge
terms, invent edge scenarios, and write the glossary and decisions as they crystallize. (Just *reading*
`GLOSSARY.md` for vocabulary is not this skill: it is a one-line habit any skill can have. This skill is for when
you *change* the model, not when you consume it.)

## File structure

Most repositories have a single context:

```
/
├── GLOSSARY.md
├── docs/
│   └── adr/
│       ├── 0001-commandes-event-sourcees.md
│       └── 0002-postgres-pour-le-modele-d-ecriture.md
└── src/
```

If a `GLOSSARY-MAP.md` exists at the root, the repository has multiple contexts. The map points to where each one
lives:

```
/
├── GLOSSARY-MAP.md
├── docs/
│   └── adr/                          <- decisions at the system scale
├── src/
│   ├── commandes/
│   │   ├── GLOSSARY.md
│   │   └── docs/adr/                 <- decisions specific to the context
│   └── facturation/
│       ├── GLOSSARY.md
│       └── docs/adr/
```

Create files lazily: only when you have something to write. If no `GLOSSARY.md` exists, create it when the first
term is settled. If no `docs/adr/` exists, create it when the first ADR is needed.

## During the session

### Challenge against the glossary

When the user uses a term that conflicts with the existing language in `GLOSSARY.md`, flag it immediately. « Ton
glossaire definit "annulation" comme X, mais tu sembles vouloir dire Y. Lequel ? »

### Sharpen fuzzy language

When the user uses vague or overloaded terms, propose a precise canonical term. « Tu dis "compte" : tu veux dire le
Client ou l'Utilisateur ? Ce sont deux choses differentes. »

### Discuss concrete scenarios

When domain relationships are discussed, test them with precise scenarios. Invent scenarios that probe edge cases
and force the user to be precise about the boundaries between concepts.

### Cross-check with code

When the user says how something works, check if the code agrees. If you find a contradiction, surface it: « Ton
code annule des Commandes entieres, mais tu viens de dire que l'annulation partielle est possible. Lequel est juste
? »

### Update GLOSSARY.md immediately

When a term is settled, update `GLOSSARY.md` right there, right away. Do not batch them: capture them as they
happen. Use the format of [FORMAT-GLOSSARY.md](FORMAT-GLOSSARY.md).

`GLOSSARY.md` must be completely devoid of implementation details. Do not treat `GLOSSARY.md` as a spec, a draft,
or a repository of implementation decisions. It is a glossary and nothing else.

### Offer ADRs sparingly

Only offer to create an ADR when all three are true:

1. **Hard to reverse**: the cost of changing your mind later is real
2. **Surprising without context**: a future reader will wonder « pourquoi ont-ils fait ainsi ? »
3. **The result of a real tradeoff**: there were real alternatives and you chose one for specific reasons

If one of the three is missing, skip the ADR. Use the format of [FORMAT-ADR.md](FORMAT-ADR.md).

---

*Adapted from [`domain-modeling`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
