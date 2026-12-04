# Design red flags

Screen every design candidate against these eight flags before comparing or recommending. A flag is a reason to
revise or reject the shape. Assume the next contributor is an agent that sees only the files it opened, copies the
nearest example and takes the shortest path that compiles: prefer the design where a change that looks right from one
file is right for the whole repository.

| flag | what it looks like | the fix |
|---|---|---|
| shallow module | callers coordinate several methods for one operation; options expose internal stages; learning the interface does not spare learning the implementation | a small interface over substantial behaviour (a deep module, not a deep call chain) |
| information leakage | one representation, policy or protocol detail appears in several modules, so a change needs coordinated edits; wire or storage types re-exported | parse external data into domain types behind the interface; keep schemas and protocol details private |
| temporal decomposition | modules cut by execution order (load, validate, transform, save) that repeat one representation and its invariants | group by the knowledge each module owns |
| pass-through method | a method forwards the same arguments to another of the same shape | remove it, or move the responsibility to the module that completes the operation |
| split ownership | several modules write the same state or keep their own copy; an agent editing one writer cannot see the others | one owner per piece of state; the others read it or ask the owner |
| two ways to do one task | the design offers more than one way; an agent copies whichever it finds first, and every way keeps gaining callers | keep one way, move the callers and delete the others in the same change |
| importable internals | a caller can import a module's internals; the shortest path that compiles makes them interface | make internals unreachable from outside, so an outside import fails the build |
| hand-synced list | two or more places list the same items (or carry the same file) and adding one means editing each; an agent updates only the one it sees | keep one source and derive the others; if one cannot be derived, make the build fail when they disagree |

---

*Adapted from pstack (MIT): `architect/references/design-red-flags.md`. See
[UPSTREAM-MIT-pstack.md](../UPSTREAM-MIT-pstack.md).*
