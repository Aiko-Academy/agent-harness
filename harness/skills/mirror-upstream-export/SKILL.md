---
name: mirror-upstream-export
description: "Mirror a vendor's export into a downstream repository, a verdict per path."
disable-model-invocation: true
---

# /mirror-upstream-export: from a vendor's export to a concluded mirror

Pattern for a downstream repository that reproduces a vendor's codebase (screens, data, interfaces) from periodic
archives. The prohibited failure is not a missing port, it is SILENCE: every path the export changed gets a written
verdict. Look for the runner before writing one: a second runner that works diverges from the first. A mature mirror has
three things, named in the seams below: one runner (`<RUNNER_MIROIR>`) that lists its steps in order with a verdict each
(green, RED, NOT RUN), a written procedure (`<PROCEDURE_MIROIR>`), and a state file (`<FICHIER_ETAT>`) naming the last
concluded upstream commit. Build them in that order if absent.

The upstream checkout (`<DEPOT_AMONT>`) is the vendor's code: only the strict sync of step 1 changes it, never a hand edit.

## 1. Where am I (read only)

Say the machine, then read: the state file (last concluded upstream commit), the upstream checkout (`git log -1`, `git status
--short`), the fingerprint of the archive (`shasum -a 256 <archive>`), and what the verdict gate still lists as unjudged.
Done when you can state the last concluded commit, the archive fingerprint and whether the upstream checkout is clean.

## 2. Gates for the owner, one at a time, state re-read before each

Signed transactions or a deployment on a target declared PROD; starting machines that stop at night; announcing the
end-to-end pass to the owner (a session list on one machine does not show the other machine's sessions); the push, after
the pass concludes; any message to the vendor, which this skill never sends (points to signal carry an `S<n>` number).

## 3. The pass, in order, a verdict per step

1. Strict sync. The archive must have the shape of a full export (the module folders, a minimum file count). Find its root
   by a MARKER FILE (`find <extract> -maxdepth 3 -path '*/<MARQUEUR_RACINE>' -print -quit`), never by a folder name that
   repeats. `diff -rq` before and after, a dry-run `rsync -a -n -i --delete` whose `*deleting` count is read before the
   real one (stop above a threshold), local files excluded (`.env`). Commit the sync alone.
2. The vendor's own tests. A red there is a finding to return to the vendor, not a repair here; note the counts.
3. Derived artefacts (registries, fixtures) regenerated, then checked. A red means a source changed shape: adapt the
   reader, never the artefact.
4. Own typecheck, tests and build, including the mirror guards that read the upstream checkout.
5. The journal gate: each changed path has a verdict in the pass's journal (`<JOURNAL_PAR_PASSE>`).
6. Deployment, end-to-end pass, forms (only after the owner's word on step 2).
7. Conclude: the gate writes the state file once every step is green. A step that did not run is not green, and the
   conclusion is refused. Leave the runner file alone while it runs.

## 4. The work between the sync and the journal (not automatic)

`git -C <upstream> diff --stat <last concluded>..HEAD` lists the paths. Each gets a row named by path or file name, under one verdict:

| verdict | write |
|---|---|
| PORTED | where, as file and symbol |
| ALREADY THE CASE | where it is true today |
| WITHOUT EFFECT | their tests, docs, generated or ignored files |
| NOT PORTED | the reason: stub, topology, no counterpart |
| SIGNALLED | a defect on the vendor's side, numbered `S<n>`, never sent from here |

Copy interface labels word for word. Journal order: the archive, the vendor's gate, verdicts by zone, signalled points,
measurements, deployment and end-to-end, forms. Done when the gate lists no path without verdict.

## 5. After the end-to-end pass

Bring the second environment (`<BANC>`) to the day's export and prove it by CONTENT: a tree fingerprint on both sides, the
last migration, a field read inside the running artefact; a process listing proves nothing, and a witness that cannot
answer yes is discarded. Read any value fed from outside (a price, a rate) cold, after the last write, on two sources.

## 6. What passes taught

- A target without a static address changes its egress address at each cold start; an allow-list on a host then refuses
  writes with a bare 403 while reads answer 200. Compare the address seen from the machine with the list, and read the
  host's access log.
- Compare the variable NAMES of the new deployment file with the previous one, every `${VAR}`, not only the mandatory ones.
- A red caused by the environment is closed by replaying that step alone with a positive witness for the cause and its
  evidence in the journal; the runner keeps reading red, so conclude by hand.
- In a vitest `beforeEach`, `() => mock.mockReset()` returns the mock and vitest runs it as a cleanup; use braces.

## Seams to customize

`<RUNNER_MIROIR>`, `<PROCEDURE_MIROIR>`, `<FICHIER_ETAT>`: the runner, the written procedure, the state file.
`<DEPOT_AMONT>`, `<MARQUEUR_RACINE>`: the upstream checkout and the file that marks an export's root. `<JOURNAL_PAR_PASSE>`,
`<BANC>`: the journal of each pass and the second environment.

## Witness

The state file names the upstream HEAD, the gate says nothing is pending, every step is green or its red is explained in
the journal, the bench serves the day's export by content, and each owner gate is logged with its time.
