# Local appliance (turnkey option)

*Francais : [appliance-local.md](appliance-local.md) | English (this page)*

The DEFAULT offering installs the harness layer onto the engine the client authorizes, through its
OpenAI-compatible endpoint, bundling no engine ([INSTALL-FORWARD-DEPLOY.en.md](INSTALL-FORWARD-DEPLOY.en.md)).
The APPLIANCE offering is the turnkey alternative: for the client who wants everything, engine included,
on its own machines, pulling nothing from the network. It is a SEPARATE offering, with its own provenance
guarantee.

## The principle (pin, vendor, rename)

Three steps, in order:

1. **Pin** a local engine to a fixed version (never a live `npx -y` pull: the appliance does not depend on
   the network at launch, and the version does not drift under the client's feet).
2. **Vendor** that pinned engine into the appliance (a local copy, in a NEUTRAL folder `vendor/engine`,
   never under the engine's upstream name).
3. **Rename** under the product's neutral identity: the binary the client launches carries the PRODUCT
   name (brand slot), and so do the manifest, the title and the favicon. The client never sees the engine
   name.

The engine stays a COMMODITY (an extension point): the recipe knows no specific engine, it vendors the
pinned source it is given. Sovereign local engines fit: a pinned local agent runtime, or a containerized
inference server (a clean-provenance image, no engine-upstream package). No engine package is in this repo
(see [SBOM-provenance.en.md](SBOM-provenance.en.md)).

## Build the appliance

```bash
./scripts/appliance/install-appliance.sh \
  --engine /path/to/the/pinned-engine \       # PINNED source (a folder), not a registry spec
  --engine-bin bin/run \                        # the engine entrypoint, relative to its root
  --dir ~/.harness/app \                        # where to build (out of version control)
  --brand harness/brand/brand.json             # brand slot (the client sets its own)
```

The recipe: vendors the pinned engine into `vendor/engine`, generates the neutral identity (package.json,
manifest, favicon, `bin/<product>` launcher) from the brand slot, installs the harness layer (engine
layer + guardrails + skills), and records the pinned version. Idempotent: re-runnable without drift. The
appliance lives OUT of version control (default `~/.harness/app`): nothing vendored enters the product.

The client then launches the appliance through the product-named binary, which proves the guardrails
before handing off to the engine:

```bash
~/.harness/app/bin/<product> <workspace>.cordis.yml
```

## Brand (white-label slot)

The launcher, the title, the favicon and the package name come from the slot
[harness/brand/brand.json](../harness/brand/brand.json). The default is NEUTRAL (no engine name, no
person name, no confidential project). A deployment rebrands by setting ITS own `brand.json` (`--brand`),
without touching the core.

## Provenance guarantee

The shipped IDENTITY names no engine: `grep -ri <engine>` over what the client sees and launches (the
launcher, the manifest, the package, the brand, the harness layer) returns ZERO. The vendored engine keeps
its provenance in its own files (`vendor/engine`), which is normal and outside the identity; the rename is
what keeps the client from ever seeing it.

Test: [../tests/appliance-neutral-identity.sh](../tests/appliance-neutral-identity.sh). It builds an
appliance against an engine that CARRIES provenance, and proves the shipped identity carries none (and
that the rename does real work: the vendored engine does carry it).

## VS Code extension (native tabs, option)

A client working in VS Code also installs the extension [harness/vscode/](../harness/vscode/): an icon in
the editor title bar, one native editor tab per session (a `WebviewPanel` that renders the served shell).
Engine-agnostic, branded by the same slot, server command by configuration. See its own README.
