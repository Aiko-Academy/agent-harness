---
name: backend-ported-function
description: "Add, change or switch a function served by an application server on an /api route, with a parity proof before the switch. Use when a served function, the functions exposed to the client, or a silent failure or 404 from a front call comes up. (FR: fonction servie, echec silencieux, 404)"
---

# A function served on an /api route

Pattern to move a function from an old host to an internal application server (Express or equivalent) that serves
it on a `/api/<name>` route. The risk is not writing the function, it is SWITCHING the traffic to it without having
proved it returns the same thing as the old one.

## When to use it

- Port a function from an external service to a home-made server.
- Add or modify a `/api/<name>` route.
- Understand why a front-end call fails without a clear error (two live targets at once).

## The pattern

Two sources of truth, which do not always match:

| what we want to know | what is authoritative |
|---|---|
| what the FRONT-END calls | the list of functions exposed on the client side |
| what the SERVER serves | the content of the routes folder |

A function served but absent from the client list is never called; a function listed but not served returns a
failure that the front-end does not distinguish from a business refusal. The order that holds:

1. Deploy the function WITHOUT touching the client list. It is served, nobody calls it.
2. Prove the parity: same token, same body byte for byte, compare the response to the old implementation. Not "it
   looks good", the same body and the same envelope.
3. Switch the client list, in a commit that does only that.
4. Re-read ONLINE, by content: a single-page fallback returns 200 on any path, an HTTP code proves nothing.

## Seams to customize (locations)

- `<DEPOT>`: the repository that carries the front-end and the server.
- `<ROUTE_API>`: the served prefix (e.g. `/api/<name>`).
- `<LISTE_PORTEES>`: the client-side file that lists the callable functions.
- `<DOSSIER_ROUTES>`: the server folder that serves the functions.
- `<BASE_DE_DONNEES>`: the pointed database; after any repointing, follow each usage of its URL.
- `<COMMANDE_BUILD>`: the complete build (a function that compiles alone can break the package).

## Witness

- The parity response is identical to the old one, same body and same envelope.
- Online, the rendered content is correct, not just a 200.
- Two live targets betray themselves by a "not found" where a business error is expected: look for the base URL in
  the configuration and follow each usage.
