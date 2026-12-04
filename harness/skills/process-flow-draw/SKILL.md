---
name: process-flow-draw
description: "Draw a process flow (sequence) diagram in Mermaid sequenceDiagram, versionable and rendered in GitLab, Markdown and artifacts. Use when a sequence diagram, an exchange flow or a process flow must be produced, fixed or cleaned up, notably to replace a partner's UML export. (FR: schema de sequence, flux d'echange)"
---

# Draw a process flow in Mermaid

The source of truth is authoritative down to the drawing: an arrow to a system carries the EXACT NAME of the
operation (API, procedure, endpoint), never a shortcut. A diagram that names a call absent from the system lies in
image.

## The form

- Output: a `mermaid` `sequenceDiagram` block. It renders in GitLab, in a `.md`, in an artifact.
- The actors: one `participant` per lane, `actor` for a human. Keep the domain names (Requester, Finance
  department, Management system).
- The arrows:
  - `->>` solid line for a call to a system (operation name plus real arguments),
  - `-->>` dotted for an exchange outside the system (notification, pre-validation, verbal agreement),
  - `Note over X: ...` for an imposed constraint, `rect rgb(...)` to frame an ordering rule.
- Under each call to a system, annotate the imposed authorization (`signer = the manager`) and the refusal that
  keeps the order (`otherwise BudgetNotChecked`).

## The rules that avoid a false diagram

- **Name of the real operation, not name of the drawing.** `emettreBonDeCommande`, not `creerCommande` ;
  `verifierBudget`, not `checkBudget`. Verify with the skill `process-flow-analyze` BEFORE drawing.
- **The order is the one the system imposes**, not the one that reads well. The budget verification before the
  purchase order issuance (the reverse is refused). An approval is placed AFTER the approver is known.
- **A published name is not renamed.** If a stakeholder reads the diagram, keep the vocabulary of the reference
  system (the exact name of statuses, roles, steps), never an invented synonym.
- **No em dash, no proper noun nor confidential project name** in a diagram that may be delivered.
- **No `;` in a Mermaid text.** It reads it as an instruction separator: the sentence is cut and the second half
  falls into `Parse error ... got 'NEWLINE'`. Put each annotation (signatory, refusal, constraint) in a separate
  `Note`, replace `;` with a comma or a period, and out of caution write brackets `[...]` as `(...)`.

## Export as image (PNG or SVG)

mermaid-cli via `npx`, with the system Chrome (no Chromium to download):

```bash
npx -y @mermaid-js/mermaid-cli -i schema.mmd -o schema.png -p puppeteer-config.json -b white -s 3
```

`puppeteer-config.json` :
`{"executablePath": "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "args": ["--no-sandbox"]}`. The
`-s 3` renders a sharp PNG, `-b white` an opaque background for an email or a print. **Verify the image BY EYE
before delivering it**: a written file does not prove it is legible, and a red rendering gate (a `;` in a text)
leaves a missing file, not a false file.

## The template: approval of a purchase order

```mermaid
sequenceDiagram
    actor Req as Requester
    participant App as Ordering service
    participant Mgr as Manager
    participant Fin as Finance department
    participant ERP as Management system

    Req-->>App: files a purchase request
    Note over App: draft visible to the manager
    App->>Mgr: submitApproval(requestId, amount)
    Note over Mgr: signer = the line manager, otherwise NotTheRightApprover
    Mgr-->>Fin: forwards for a budget check
    Fin->>ERP: checkBudget(costCenter, amount)
    Note over ERP: valid 24 h, to redo once expired
    rect rgb(240,225,225)
    Note over App,ERP: budget FIRST, then purchase order
    App->>ERP: issuePurchaseOrder(requestId, supplier, amount)
    Note over ERP: signer = finance department, otherwise BudgetNotChecked if before the check
    end
    ERP-->>App: PurchaseOrderIssued, order traced up to delivery
```

This template shows the three things not to miss: the exact NAME of the operations (`issuePurchaseOrder`, not
`createOrder`), the imposed ORDER (budget before purchase order), and the signatory annotated under each call.

Analyze a diagram before redoing it: skill `process-flow-analyze`.
