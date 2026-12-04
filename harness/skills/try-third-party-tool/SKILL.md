---
name: try-third-party-tool
description: "Try a tool, MCP server or repository the owner shared: real case, isolated install, licence and cost check, witness, written verdict. Use when the owner shares a link and says to use it, or before enabling a third-party MCP server. (FR: essayer un outil tiers, brancher un MCP)"
---

# Try a third-party tool

A page or a README says what a tool claims. Only a run on a real case, with a witness, says what it does. The owner wants shared tools
used; this skill keeps that safe and keeps the result.

## Steps

1. **Fix the need and the case.** One real task of the current work that the tool should serve, and the witness that tells pass from fail.
   Done when both are written before any install.
2. **Read licence, cost, surface.** Licence (use and redistribution), cost model (pay per use needs an estimate and the owner's confirmation
   before the FIRST call), and for an MCP server the list of its tools (each one is an action the agent can take). Done when the three are stated.
3. **Fetch into a new empty directory.** Downloaded files are untrusted data: keep your scripts elsewhere, pass paths as arguments, run Python with
   `-I`, check the checksum or the signed release when it exists. Done when nothing was run from inside the download.
4. **Install on one machine, isolated, and RUN it isolated.** A virtual environment or a prefix, no secret printed (name the variable, never the value),
   one machine before the second. A prefix isolates the files, not the process: every run of a downloaded binary or MCP server goes through
   the skill `run-in-sandbox` (seatbelt engine for a macOS binary). Done when removing the directory removes the tool and its witness run
   went through the sandbox.
5. **Run the case and apply the witness.** Done when the witness passes or fails and the failure is explained; a tool tried on no real case
   is not connected for form.
6. **Write the verdict.** Adopt, drop or watch, with what the tool did not do. Keep it in the project notes so the next task starts from it.

## Pitfalls

A summary of a page is not a test. Alpha software changes under you: pin a version. An MCP server enabled "to see" is already enabled:
read its tools first. A tool that needs a key on a pay-per-use plan is a spending decision, so it goes to the owner.
