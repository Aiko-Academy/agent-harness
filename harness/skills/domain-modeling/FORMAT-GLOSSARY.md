# GLOSSARY.md format

## Structure

```md
# {Context name}

{One or two sentences on what this context is and why it exists.}

## Language

**Order**:
{One or two sentences describing the term}
_Avoid_: Purchase, transaction

**Invoice**:
A payment request sent to a customer after delivery.
_Avoid_: Bill, payment request

**Customer**:
A person or an organization that places orders.
_Avoid_: Buyer, account
```

## Rules

- **Be decisive.** When several words exist for the same concept, pick the best one and list the others under
  `_A eviter_`.
- **Keep definitions tight.** One or two sentences at most. Define what the thing IS, not what it does.
- **Include only terms specific to this project's context.** General programming concepts (timeouts, error types,
  utility patterns) do not belong here, even if the project uses them heavily. Before adding a term, ask: is this a
  concept unique to this context, or a general programming concept? Only the first belongs.
- **Group terms under subheadings** when natural clusters emerge. If all terms belong to a single coherent domain,
  a flat list is enough.

## Single-context vs multi-context repository

**One context (most repositories):** a `GLOSSARY.md` at the root.

**Multiple contexts:** a `GLOSSARY-MAP.md` at the root lists the contexts, where they live, and how they relate:

```md
# Glossary map

## Contexts

- [Ordering](./src/ordering/GLOSSARY.md): receives and tracks customer orders
- [Billing](./src/billing/GLOSSARY.md): produces the invoices and processes the payments
- [Fulfillment](./src/fulfillment/GLOSSARY.md): handles picking and shipping in the warehouse

## Relations

- **Ordering to Fulfillment**: Ordering emits `OrderPlaced` events; Fulfillment consumes them
  to start picking
- **Fulfillment to Billing**: Fulfillment emits `ShipmentDispatched`; Billing consumes it to
  produce the invoices
- **Ordering and Billing**: shared types for `CustomerId` and `Money`
```

The skill infers which structure applies:

- If `GLOSSARY-MAP.md` exists, read it to find the contexts
- If only a root `GLOSSARY.md` exists, single context
- If neither exists, lazily create a root `GLOSSARY.md` when the first term is decided

When multiple contexts exist, infer which one the current subject relates to. If it is not clear, ask.
