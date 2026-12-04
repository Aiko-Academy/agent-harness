# Deepen

How to safely deepen a group of shallow modules, given their dependencies. Assumes the vocabulary of
[SKILL.md](SKILL.md): **module**, **interface**, **seam**, **adapter**.

## Dependency categories

When evaluating a candidate for deepening, classify its dependencies. The category determines how the deepened
module is tested through its seam.

### 1. In-process

Pure computation, in-memory state, no I/O. Always deepenable: merge the modules and test directly through the new
interface. No adapter.

### 2. Locally substitutable

Dependencies with local test doubles (PGLite for Postgres, in-memory filesystem). Deepenable if the double exists.
The deepened module is tested with the double running in the test suite. The seam is internal; no port on the
module's external interface.

### 3. Remote but owned (Ports and adapters)

Your own services across a network frontier (microservices, internal APIs). Define a **port** (interface) at the
seam. The deep module owns the logic; the transport is injected as an **adapter**. Tests use an in-memory adapter.
Production uses an HTTP/gRPC/file adapter.

Recommendation form: *« Define a port at the seam, implement an HTTP adapter for production and an in-memory
adapter for testing, so that the logic sits in a single deep module even when deployed across a network. »*

### 4. Truly external (Mock)

Third-party services (Stripe, Twilio, etc.) that you do not control. The deepened module takes the external
dependency as an injected port; tests provide a mock adapter.

## Seam discipline

- **One adapter is a hypothetical seam. Two adapters, a real one.** Do not introduce a port unless at least two
  adapters are justified (typically production + test). A seam with a single adapter is just indirection.
- **Internal seams versus external seams.** A deep module can have internal seams (private to its implementation,
  used by its own tests) as well as the external seam at its interface. Do not expose internal seams through the
  interface just because tests use them.

## Testing strategy: replace, do not stack

- Old unit tests on the shallow modules become waste once tests at the deepened module's interface exist; delete
  them.
- Write new tests at the deepened module's interface. The **interface is the test surface**.
- Tests assert on observable results through the interface, not on internal state.
- Tests must survive internal refactors, because they describe behavior, not an implementation. If a test must
  change when the implementation changes, it tests beyond the interface.
