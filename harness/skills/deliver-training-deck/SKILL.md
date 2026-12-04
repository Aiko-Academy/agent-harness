---
name: deliver-training-deck
description: "Deliver a training deck by scratch check, worktree, PDF and fingerprints."
disable-model-invocation: true
---

# /deliver-training-deck: from sources to a delivered deck, without surprising the owner

Pattern for a deck built from sources (a build script, a checker, speaker notes, handouts) and delivered into a folder
the owner opens in the office application. The scripts are the deployment's own, named in the seams below; read the header
of each before running it. This file orders them, names the owner's gates and keeps what the deliveries taught.

Another session may work in the build folder of the same checkout (uncommitted sources, untracked files). Never stage, edit
or commit those paths, and build from a temporary worktree, never from the checkout.

## 1. Where am I

Print the machine name: the delivered decks are built on ONE authoritative machine, and the delivery script refuses on the
others. Then `git fetch -q origin main` and `git log origin/main..HEAD --format='%h %s'` (what is not pushed). Done when you
can say which commit the delivery will build.

## 2. Scratch check, no gate needed

```
W=$(mktemp -d)/wt; git -C <repo> worktree add -q --detach "$W" origin/main
bash "$W/<SCRIPT_SCRATCH>" <scratch dir> render1
```

Use `HEAD` instead of `origin/main` when the commits are not pushed yet. The scratch dir lies outside the repository. The
script copies the delivered files into it, builds, checks and renders; it never touches the delivered files. It prints one
verdict line per stage with its rc (build, language check of the text files, structural check of each deck, render, page
count). Read the rendered pages as images: the changed slides, the first and the last. A green build does not mean a box
fits its text.

Done when every rc is 0, the checker reports no unjustified finding and the file-format validation passes on each deck, the
page count equals the slide count, and the changed slides were looked at. Remove the worktree with `git worktree remove --force "$W"`.

## 3. Gates, one at a time, state re-read just before each

Asked with the question tool, in this order: the push, the delivery, the PDF export. An answer that arrives hours after
the question covers the state at the time of the question, so before each outgoing action re-read `git fetch` and
`git log origin/main..HEAD`, the lock files of the office application in the delivered folder (a lock means the owner holds
a deck), and whether the application runs with a presentation open.

## 4. Save, deliver, export

1. In the delivered folder, `shasum -a 256 -c <FICHIER_EMPREINTES>` must print one OK per file. Copy the current decks, notes
   and handouts into `before-<what>-<UTC stamp>/`: the delivery replaces them.
2. Deliver (owner's word) with `<SCRIPT_LIVRAISON>`. It builds in a temporary worktree and must refuse on the wrong machine,
   on a lock file and on an open presentation. Its verdict line is the only success.
3. Export PDFs (owner's word: it drives the owner's application) with `<SCRIPT_PDF>`. It works on COPIES inside the
   application's container, starts the application only when it is not running and quits it only if it started it. It
   does not touch the delivered PDFs: archive the old ones, copy the new ones. A full-screen capture is not a check.
4. Read some PDF pages as images (`pdftoppm -r 100 -png`): the slides that changed, since the application wraps lines
   differently from the renderer used in step 2.
5. Rewrite the fingerprints in the delivered folder, one line per file (decks, PDFs, notes, handouts):
   `shasum -a 256 <files> > <FICHIER_EMPREINTES>`, then `shasum -a 256 -c <FICHIER_EMPREINTES>` prints one OK per file.

Done when the delivery verdict is the success one, each PDF has the slide count, the fingerprint check is all OK, and the
journal has a dated entry with the time read from `date -u`, never typed.

## What the deliveries taught

- A fingerprint protects a file at rest. Two builds of the same sources differ (an office file dates its members), so
  compare outputs by their checks and by looking, never by rebuilding and diffing bytes.
- A hand edit by the owner survives a rebuild only through the patch the build replays; a conflict is a stop, not a retry.
- A delivery from a commit that is not on origin leaves the delivered folder one push ahead of origin: say it.
- A working copy on a second machine is never copied over the authoritative one.

## Seams to customize

`<SCRIPT_SCRATCH>`, `<SCRIPT_LIVRAISON>`, `<SCRIPT_PDF>`, `<FICHIER_EMPREINTES>`: the scratch check, the delivery, the PDF
export, and the fingerprint file; plus the delivered folder and the machine that owns it.

## Witness

`shasum -a 256 -c <FICHIER_EMPREINTES>` is all OK, the decks open on the slide count, and each owner gate is logged with its time.
