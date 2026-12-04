---
name: sync-from-mini
description: "Bring the second machine's work to the main machine; runs from either."
disable-model-invocation: true
---

# /sync-from-mini: the main machine takes what was done on the second

The direction is in the name, wherever the command is typed. The runners and the long rules are in the skills
`sync-macbook` (this direction) and `sync-mini` (the other one); this file only routes and keeps what a divergence
taught. Typing the command is the owner's word for the ssh of THIS pass only; a push stays a separate gate.

## 1. Where am I

Print the machine name and the user, and say the machine in the first line of the reply.

| machine | what to run |
|---|---|
| main machine | the pass that brings work back: `<PASSE_RAMENER>`, with its log read after the run (count the lines before, print the new ones) |
| second machine | `ssh -n -o BatchMode=yes -o ConnectTimeout=10 <UTILISATEUR>@<POSTE_PRINCIPAL> '<VERBE_RAMENER>'` (a key with a forced command); a timeout means the main machine sleeps, not that the pass failed |

## 2. Read the log, repository by repository

The pass reports, it never forces. A repository is skipped when the main machine has a modified tracked file there, is
ahead, or has DIVERGED. Work that git does not carry is listed and not carried.

## 3. A repository that DIVERGED (both machines committed on the same branch)

Typical case: both appended a section to the same log file.

1. Bring the second machine's commits over ssh, without adding a remote:
   `GIT_SSH_COMMAND="<SSH_SECONDAIRE>" git -C <repo> fetch <user>@<host>:<path-of-repo> main </dev/null`; the commit is `FETCH_HEAD`.
2. Dry run: `git -C <repo> merge-tree --write-tree --name-only HEAD FETCH_HEAD` names the conflicting files.
3. Merge in a TEMPORARY worktree (`git worktree add --detach "$W" HEAD`, then `git -C "$W" merge --no-commit --no-ff <sha>`),
   never in a tree another session uses. For an append-only log keep both sections, in time order.
4. Commit by explicit path with a heredoc message, then `git -C <repo> merge --ff-only <merge sha>` in the main tree
   and remove the worktree. Never force, never rebase, never stash.
5. The second machine now sits behind the merge: `/sync-from-macbook` fast-forwards it. Push only on the owner's word.

## 4. Uncommitted work on the second machine

Git and this pass do not carry it, and a file modified there may be a session in progress. Report the paths; carry one
only on request, file by file, then compare `shasum` on both sides.

## Seams to customize

`<PASSE_RAMENER>`, `<VERBE_RAMENER>`, `<UTILISATEUR>`, `<POSTE_PRINCIPAL>`, `<SSH_SECONDAIRE>`: the pass, its remote trigger,
the account and host, and the ssh command with its key.

## Witness

Each repository has the same HEAD on both sides, or is reported as ahead, behind or diverged with the reason.
