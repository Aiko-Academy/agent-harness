---
name: typing-debt
description: "Measure and reduce the soft TypeScript typing debt (any, as any, ts-ignore, ts-expect-error, eslint-disable) in a TypeScript repository. Use when typing, any, a rule suppression or a ratchet comes up, or when tsc is green and the code still lies. (FR: typage, cliquet)"
---

# The debt the compiler no longer sees

**The hard ratchet is at zero** on `<DEPOT_A>` and `<DEPOT_B>`: any added `tsc` error fails the CI. This is not the
end of the debt, it is its displacement. A starting measurement looks like this (example figures: the real
measurement is taken on the repository, it is not copied):

| repo | `any` and `as any` | `@ts-ignore`, `@ts-expect-error`, `eslint-disable` |
|---|---|---|
| `<DEPOT_A>` | 40 | 60 |
| `<DEPOT_B>` | 25 | 35 |
| `<DEPOT_C>` | 8 | 5 |

An `any` does not break compilation, it makes it mute at the exact place where the code touches money: a scale, an
`{data,error}` envelope from a client taken for a result, an optional field treated as always present. The families
that empty a ratchet are exactly those.

## The pass

1. **Count first**, by family and by folder, and write the count in the reference. Without a starting figure, a
   drop is not distinguishable from a file deletion.
2. **Classify**, because the families are not fixed the same way:
   - the `any` of frontier (an HTTP response, a `jsonb`, a legitimate `unknown`): resolved by a
     validation schema at the entry, not by a wider type;
   - the `any` of laziness (a component, a prop): resolved by the real type;
   - the `any` of workaround (an outdated generated type): resolved at the source. When SQL
     functions and a table (`evenements`) are missing from the generated types because the generator of the
     `<client-genere>` is broken, the types are written by hand from `pg_proc` and
     `information_schema`, not by an `any`, and not by reactivating a protection disabled for
     security reasons.
3. **Fix by family, never by file.** A fixed family drops ten sites at once and is readable; ten files fixed at
   random are not readable.
4. **Lower the reference in the same commit**, after verifying that the build PASSES.

## The trap that already cost

A table absent from the types is not read as an absence. The `<client-genere>` goes into a type that the verifier
cannot instantiate and returns "type instantiation is excessively deep", which names neither the table nor the
cause. Facing this message, look for a missing table or function in `types.ts`, not a recursion in the code.

## A removal that stays must say why

An `@ts-expect-error` without a named reason on the line is anonymous debt. The form:

```ts
// @ts-expect-error <what is missing, and what will make it fall>
```

A `named-deletion` hook refuses the addition of a bare removal.

## Do not do

- Do not widen a type to silence the compiler: it is the wrong trade, the same as reactivating a disabled
  protection to pass a check.
- Do not raise the ratchet without writing the reason in the reference file, dated.
- Do not count generated types (`integrations/<client-genere>/types.ts`, several thousand lines) in the debt: they
  are regenerated or written by hand, they are not refactored.
