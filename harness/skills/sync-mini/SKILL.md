---
name: sync-mini
description: "Make a second machine (always on) an exact copy of the main machine for every project, to drive a session remotely on either one. Use when syncing the second machine, making it a twin, sending everything to it, replicating a repository, an SSH key or a project folder, or making both machines identical. (FR: synchroniser le mini, copie conforme, jumeau)"
---

# Make the second machine a twin

Pattern to keep a second machine (always on, on the private network) as a mirror of the main machine, for all
projects. While traveling, a phone drives a remote session, on the second by default, on the main one if it stayed
on.

## When to use

- Align the second machine with the main one before leaving.
- Replicate a repository, a project folder, a key, a memory.
- Check that the second machine is drivable.

## The pattern

**This pass runs ON THE MAIN MACHINE** (it carries the configuration it reads). A guard refuses to load it on the
second, naming the machine: without it, the pass would go from the second to itself and return a green that aligns
nothing. From the second, it is TRIGGERED remotely by an ssh key with forced command.

The complete pass chains, in this order, and REPORTS line by line what it cannot do alone (this is the list of the
rest):

| signal | meaning | next step |
|---|---|---|
| to push | local commit on no remote | carry by bundle, fast forward |
| absent | repository not yet on the second | clone by hand, or rsync the full folder while the target is absent |
| uncommitted work | modified or untracked files | copy identically, check by fingerprint |

Rules that hold:

- **Every remote call in a loop closes its input** (`ssh ... </dev/null`), otherwise `ssh` swallows the list the
  loop reads and the pass stops without error.
- **Git carries only commits.** Uncommitted work is carried identically, destroying nothing on the target, and IS
  REDONE after the commits (an untracked file becomes an obstacle once committed).
- **An absent repository is installed by rsync of the full folder (`.git` included) while the target is ABSENT**,
  never over a live repository (this would crush its branches).

**What lives outside repositories does not travel by git**: git identity, ssh keys and config, hooks, tokens,
memories. A setting installed on one side is half installed. A key travels by the encrypted channel of the private
network, never displayed; on the target, `chmod 700` the folder, `600` a private key.

## Seams to customize (placeholders)

- `<POSTE_PRINCIPAL>`, `<POSTE_SECONDAIRE>`: where the pass starts, where it arrives.
- `<RACINE_PROJETS>`: the scope DISCOVERED by the pass (the rest is replicated by hand).
- `<PASSE_SYNC>` and `<JOURNAL>`: the complete pass and its log (redirected output, to read).
- `<CLE_DECLENCHEUR>`: the ssh key with forced command that triggers the pass from the second machine.
- `<DOSSIERS_HORS_PERIMETRE>`: working copies and secrets outside the root, to pull by hand.
- `<IDENTITES_GIT>`: each account has its key; a witness proves the right key authenticates.

## Witness

The second machine is a twin if: each repository has the SAME HEAD on both sides and a clean tree; the fingerprints
of the uncommitted work match (zero gap); the absent repositories are installed; the out-of-scope folders exist;
each identity authenticates as expected; the agent responds on the second machine (same version as the main one, on
the private network).
