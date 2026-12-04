---
name: sync-from-macbook
description: "Push the main machine's work to the second; runs from either machine."
disable-model-invocation: true
---

# /sync-from-macbook: the second machine takes what the main one has

The direction is in the name, wherever the command is typed. The runners and the long rules are in the skills
`sync-mini` (this direction) and `sync-macbook` (the other one); this file only routes and keeps what the passes
taught. Typing the command is the owner's word for the ssh of THIS pass only.

## 1. Where am I

Print the machine name and the user, and say the machine in the first line of the reply.

| machine | what to run |
|---|---|
| main machine | check first that no pass runs (`pgrep -fl <PASSE_SYNC>`); then count the lines of `<JOURNAL>`, run `<PASSE_SYNC>`, print the lines added |
| second machine | `ssh -n -o BatchMode=yes -o ConnectTimeout=10 <UTILISATEUR>@<POSTE_PRINCIPAL> '<VERBE_ENVOYER>'` (a key with a forced command) |

## 2. A pass already running

A scheduled pass may run every few minutes. A call that finds one returns success and does nothing. Wait for it
(`until ! kill -0 <pid> 2>/dev/null; do sleep 3; done`), then read the lines of the pass that RAN: a header line closes
each pass and its lines are the ones above it.

## 3. The signals, one line each

| signal | meaning | next step |
|---|---|---|
| skipped, the second machine is AHEAD | it committed and the main machine has not | `/sync-from-mini`; a push from the second machine is the owner's word |
| fast-forward failed | the second machine is ahead or diverged, not a broken pass | read it with a read-only ssh, then `/sync-from-mini` |
| to push | a main-machine commit is on no remote | carry it by bundle (skill `sync-mini`) |
| absent | a repository is not on the second machine | clone or rsync (skill `sync-mini`) |
| memory differs, newer on the second | a memory changed on both sides | the newer one is kept, a session decides; the memory index is never overwritten |
| uncommitted work listed | files git does not carry | the work-copy script in report mode, then `--execute` after the commits |

When skills changed, the harness is reinstalled on the second machine by the pass; the repository must be there first,
so a new skill reaches it only after the push and one pass.

## Seams to customize

`<PASSE_SYNC>`, `<JOURNAL>`, `<VERBE_ENVOYER>`, `<UTILISATEUR>`, `<POSTE_PRINCIPAL>`: the pass, its log, its remote
trigger, the account and host.

## Witness

Each repository has the same HEAD on both sides, the `.env` fingerprints match, the memory notes match by `shasum`.
