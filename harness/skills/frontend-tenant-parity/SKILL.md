---
name: frontend-tenant-parity
description: "Settle and freeze the parity between two tenants (or two twin surfaces) by fingerprint, so that a fix on one side does not become a silent bug on the other. Use when a fix touches a file present on both sides, duplicating or factoring front code comes up, or a behavior diverges for no known reason. (FR: parite, locataires)"
---

# Tenant parity

Pattern for two twin repositories (or surfaces) that share many files at the same path. The flaw: a DELIBERATE
divergence and an ACCIDENTAL drift look exactly alike. Nothing says today which is which, until it has been decided
and frozen.

## When to use it

- A fix touches a file that exists on both sides.
- Behavior diverges between the two without a known reason.
- Deciding whether a file should be factored rather than duplicated.

## The pattern

Three families, classified file by file:

1. **Must be identical.** Calculation logic, encoding, scales, guards, forms. A fix applied on one side only
   becomes a silent bug on the other.
2. **Must differ.** Brand, labels, colors, specific addresses, specific tables, test accounts.
3. **Accidental drift.** Same intention, two writings that have slipped. Nobody decided it.

The pass: list the files at the same path that DIFFER, then for each one `diff`, classify, and write the verdict in
a parity file copied into BOTH repositories. Three lists: identical, specific (to differ), to reconcile. Start with
logic (small volume, high impact) before presentation.

```bash
for f in $(cd <DEPOT_A> && find <DOSSIERS_COMMUNS> -type f \( -name '*.ts' -o -name '*.tsx' \)); do
  [ -f "<DEPOT_B>/$f" ] && ! cmp -s "<DEPOT_A>/$f" "<DEPOT_B>/$f" && echo "$f"
done
```

**The real remedy.** A file that MUST be identical has no business being duplicated: its place is a shared package
that both applications import. Each file moved up is a divergence that can no longer arise. A copy that remains
carries at the top the line that says where the other one is.

## Seams to customize (placeholders)

- `<DEPOT_A>`, `<DEPOT_B>`: the two twin tenants.
- `<SURFACE_VITRINE>`, `<SURFACE_APP>`: two surfaces of the same repository that also carry copies.
- `<DOSSIERS_COMMUNS>`: the folders to compare (logic, components, pages, hooks).
- `<FICHIER_PARITE>`: the verdict file (lists identical / specific / to reconcile).
- `<PAQUET_PARTAGE>`: the package where what must be identical is moved up.
- `<GARDE_PARITE>`: the CI guard that refuses an "identical" file from diverging, and flags a file in no list.

## Witness

- The guard refuses an edit that touches only one of the two known twins: it prevents the next divergence, it does
  not replace the pass.
- Each common file is in one of the three lists, none is empty without reason.
- A cut that touches a PUBLIC surface is measured on what is SERVED, not on a source: an identical file cut on one
  side only leaves the other surface serving the old content, with 200, without error.
