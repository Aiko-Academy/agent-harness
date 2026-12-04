---
name: backend-sql-migration
description: "Write a Postgres migration that survives its replay, and close what a restore reopens. Use when adding a migration, a table, a view, a constraint or a SECURITY DEFINER function, or when a deployment stops on an old migration. (FR: ajouter une migration, contrainte)"
---

# A migration that survives replay

Pattern for a stack where migrations are REPLAYED at each deployment, on a database that has changed since. A
migration is therefore not a one-off action: it is code that runs indefinitely.

## When to use it

- Add a migration, a table, a view, a constraint, a function.
- Understand why a deployment stops on an old migration.
- Close rights that a restore reopened.

## The pattern

**The replay rule.** An old migration that does `DROP CONSTRAINT` then `ADD CONSTRAINT` fails as soon as a later
migration has widened the list and rows use the new value. The `DROP` is committed, the `ADD` is refused, the table
remains without constraint, the deployment stops.

- The LAST migration touching a constraint states the entire list.
- Previous ones set theirs only if missing, and as `NOT VALID`.
- A value is added in the last one, never in an old one.

**RLS and privileges.**

- A table created without `enable row level security` in the SAME migration is readable by the holder of the
  front's public key. A CI guard must refuse a new table without RLS.
- A view has no RLS: the privilege IS the authorization (`security_invoker = on`, or `revoke all`).
- The anonymous role is born with all rights on each new relation. Each `SECURITY DEFINER` is closed one by one,
  and an `alter default privileges` sets the closure that holds.
- `pg_restore --no-privileges` loses all revocations: after any restore, replay the closure and reread
  `pg_default_acl`. `--no-owner` leaves a schema to the wrong owner and the authentication service fails: return
  the schema to its admin account.

## Seams to customize (placeholders)

- `<DEPOT>` and its possible twin: a migration valid for both is placed in both, same timestamp in the name; what
  is copied is the structure, never the data.
- `<BASE_DE_DONNEES>`: the generated type is rewritten from the catalog OF THE CONCERNED DATABASE.
- `<ROLE_ANONYME>`: the public read role to close.
- `<COMPTE_AUTH_ADMIN>`: the expected owner of the authentication schema.
- `<COMMANDE_CHECK_RLS>`: the guard that reads new tables without RLS and open views.

## Witness

- The RLS guard passes: no new table without RLS, no view open to the anonymous role.
- After a restore, `pg_default_acl` does not reopen any definer function; a supervision counter keeps the tally,
  because a CI that skips its catalog phase announces it but does not decide.
- A password is never reset in SQL: the authentication service refuses the hash.
