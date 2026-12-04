---
name: sync-macbook
description: "Align the main machine with the second one, running the pass from the second through an ssh key with a forced command (or from the main machine itself). Use when bringing back to the main machine the work done on the second, recovering what was done remotely, when the second is ahead, or bringing back commits, uncommitted work, a folder or a memory. (FR: ramener le travail, faire remonter)"
---

# Align the main machine with the second

Reverse direction of the forward sync: when work happens on the second machine (remotely driven session), it must
be brought back to the main. Nothing is ever destroyed there, and nothing regresses it.

## When to use it

- Bring work done remotely on the second back to the main.
- The second machine is ahead: retrieve commits, uncommitted work, folders, memories.

## The pattern

**The link.** The second ENTERS the main: ssh port open on the private network, and a key from the second in the
main's `authorized_keys`, RESTRICTED by a FORCED command. The typical trap is not the link but the VERB: a forced
command that ignores its argument only returns a simulation. The accepted verbs are read state, pull, push;
everything else is refused with an exit code, and logged.

```bash
PRINCIPAL=<UTILISATEUR>@<HOTE_PRINCIPAL>
ssh -n -o BatchMode=yes -o ConnectTimeout=10 "$PRINCIPAL" 'etat'    # read only, both directions
ssh -n -o BatchMode=yes -o ConnectTimeout=10 "$PRINCIPAL" 'tirer'   # ACTS: aligns the main machine
```

- **`-n` is not decorative**: in a loop, `ssh` swallows standard input and the pass stops without error.
- **A machine that SLEEPS does not respond.** An `ssh` that times out does not say the pass failed, it says the
  machine is absent: the two are distinguished by the EXIT CODE, never by silence.
- **Without a verb, the key returns the STATE and does not act**: a pass that writes is requested by name.

**What the pass does.** It puts each repository on the main on the same branch and commit as the second, by fetch
and fast-forward, then aligns the configuration. A repository is SKIPPED and reported if it has a modified tracked
file, is AHEAD, or has DIVERGED: these skips are the list of what remains. A periodic agent can do the same thing
alone while work happens on the second.

**The cases that cannot be guessed.**

- A commit made on both sides (divergence): reconcile by rebase or merge, never force, never set aside (`stash`) a
  shared tree.
- Uncommitted work is pulled file by file from the main, excluding artifacts (`node_modules`, caches, submodules);
  a path deleted on the second is not erased on the main (this path destroys nothing). Verify by fingerprint on
  both sides.
- Memories: an ABSENT memory comes up; a memory MODIFIED ON BOTH SIDES is not absent, so it does not come up, it
  remains a GAP that only a session resolves.

## Customization seams (locations)

- `<HOTE_PRINCIPAL>`, `<UTILISATEUR>`: the machine to align and its account.
- `<CLE_DECLENCHEUR>` and `<SCRIPT_DECLENCHEUR>`: the forced-command key (outside the repo) and its script
  (versioned); replace the existing line, sshd keeps the first match.
- `<PASSE_RETOUR>` and `<JOURNAL>`: the return pass and its log (lock SEPARATE from the forward one).
- `<AGENT_PERIODIQUE>`: the agent that retrieves everything alone during remote work.

## Witness

The main is aligned if: each repository has the same HEAD on both sides, OR is reported as ahead / divergent
because local work is not committed (never silently regressed); the fingerprints of the retrieved work match;
nothing was destroyed. An `ssh` that times out is a sleeping machine, not a failed pass: say it that way.
