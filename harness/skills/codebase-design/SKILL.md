---
name: codebase-design
description: "Shared vocabulary to design deep modules. Use when the user wants to design or improve a module interface, find deepening opportunities, decide where to put a seam, make code more testable or easier for the agent to navigate, or when another skill needs this vocabulary. (FR: modules profonds, couture)"
---

# Deep modules

Design **deep modules**: a lot of behavior behind a small interface, placed at a clean seam, testable through that
interface. Use this language and these principles wherever code is designed or restructured. The goal: leverage for
callers, locality for maintainers, testability for everyone.

## Glossary

Use these terms exactly: do not substitute "component", "service", "API" or "frontier". A coherent language is the
whole point.

**Module**: anything that has an interface and an implementation. Deliberately scale-agnostic: a function, a class,
a package, or a slice spanning several layers. *Avoid*: unit, component, service.

**Interface**: everything a caller must know to use the module correctly: the type signature, but also invariants,
ordering constraints, error modes, required configuration and performance characteristics. *Avoid*: API, signature
(too narrow, they only target the surface at the type level).

**Implementation**: what is inside a module, its code body. Distinct from the **adapter**: a thing can be a small
adapter with a large implementation (a Postgres repository) or a large adapter with a small implementation (an
in-memory fake). Reach for "adapter" when the seam is the subject; "implementation" otherwise.

**Depth**: the leverage at the interface. The amount of behavior a caller (or a test) can exercise per unit of
interface they must learn. A module is **deep** when a lot of behavior sits behind a small interface, **shallow**
when the interface is almost as complex as the implementation.

**Seam** (*seam*, Michael Feathers): a place where you can alter behavior without editing at that place; the
*place* where a module's interface lives. Where to put the seam is its own design decision, distinct from what goes
behind it. *Avoid*: frontier (overloaded by the bounded context of DDD).

**Adapter**: a concrete thing that satisfies an interface at a seam. Describes a *role* (which slot it fills), not
the substance (what is inside it).

**Leverage**: what callers get from depth. More capability per unit of interface learned. An implementation pays
off over N call sites and M tests.

**Locality**: what maintainers get from depth. Changes, bugs, knowledge and verification concentrate in one place
rather than spreading across callers. Fix once, fix everywhere.

## Deep versus shallow

**Deep module** = small interface + a lot of implementation:

```
┌─────────────────────┐
│   Small interface   │  <- Few methods, simple params
├─────────────────────┤
│                     │
│  Deep               │  <- Complex logic hidden
│  implementation     │
└─────────────────────┘
```

**Shallow module** = large interface + little implementation (avoid):

```
┌─────────────────────────────────┐
│       Large interface           │  <- Many methods, complex params
├─────────────────────────────────┤
│  Shallow implementation         │  <- Just passes through
└─────────────────────────────────┘
```

When designing an interface, ask:

- Can I reduce the number of methods?
- Can I simplify the parameters?
- Can I hide more complexity inside?

Then screen the candidate against the eight flags of [RED-FLAGS.md](RED-FLAGS.md).

## Principles

- **Depth is a property of the interface, not of the implementation.** A deep module can be composed internally of
  small simulatable, interchangeable parts; they just do not form part of the interface. A module can have
  **internal seams** (private to its implementation, used by its own tests) as well as the **external seam** at its
  interface.
- **The deletion test.** Imagine deleting the module. If the complexity disappears, it was a pass-through. If the
  complexity reappears across N callers, it was earning its keep.
- **The interface is the test surface.** Callers and tests cross the same seam. If you want to test *beyond* the
  interface, the module probably has the wrong shape.
- **One adapter is a hypothetical seam. Two adapters, a real one.** Do not introduce a seam unless something really
  varies across it.

## Designing for testability

Good interfaces make testing natural:

1. **Accept dependencies, do not create them.**

   ```typescript
   // Testable
   function processOrder(order, paymentGateway) {}

   // Difficile a tester
   function processOrder(order) {
     const gateway = new StripeGateway();
   }
   ```

2. **Return results, do not produce side effects.**

   ```typescript
   // Testable
   function calculateDiscount(cart): Discount {}

   // Difficile a tester
   function applyDiscount(cart): void {
     cart.total -= discount;
   }
   ```

3. **Small surface.** Fewer methods = fewer tests. Fewer params = simpler test setup.

## Relations

- A **module** has exactly one **interface** (the surface it presents to callers and tests).

## Rejected framings

- **Depth as the ratio of implementation lines to interface lines** (Ousterhout): rewards padding the
  implementation. We use depth-as-leverage instead.
- **"Interface" as the TypeScript `interface` keyword or the public methods of a class**: too narrow, the interface
  here includes every fact a caller must know.
- **"Frontier"**: overloaded by the bounded context of DDD. Say **seam** or **interface**.

## Going further

- **Deepening a group given its dependencies**, see [DEEPEN.md](DEEPEN.md): dependency categories, seam
  discipline, and testing by replacing rather than stacking.
- **Exploring alternative interfaces**, see [DESIGN-TWICE.md](DESIGN-TWICE.md): spin up sub-agents in
  parallel to design the interface in several radically different ways, then compare on depth, locality and seam
  placement.

---

*Adapted from [`codebase-design`](https://github.com/mattpocock/skills) (MIT license). See
[UPSTREAM-MIT-mattpocock.md](../UPSTREAM-MIT-mattpocock.md).*
