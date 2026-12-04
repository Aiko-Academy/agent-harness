---
name: picture-design
description: "Design and produce a set of still images (illustrations, key visuals, covers, deck or page images, pictograms) in validated steps. Use when the user asks for an illustration, a visual, a cover, pictograms or picture design; video is motion-design. (FR: illustration, visuel, image)"
---

# Picture design: a set of still images, end to end

The still-image counterpart of `motion-design`. A set is decided once as a **spec** (`DESIGN.md`), then every image
is produced against it and checked against it: consistency comes from the spec, not from the agent's taste on each
image. Each step ends on a criterion; steps 1 and 4 end on the owner's choice.

The recipient's charter wins: when the image goes to an institution or a client, its palette, logo and fonts are the
spec's starting point, also when modernising. Logos of companies and institutions are public: use the official file.

## Install once (per machine)

`uv venv --python 3.12 ~/.venvs/picture-design && uv pip install --python ~/.venvs/picture-design/bin/python 'pillow<12'`.
Chrome at its default path (or `CHROME=<binary>`). For illustrated plates, the venv of `local-image-plates`.
Below, `PY=~/.venvs/picture-design/bin/python` and `K=~/.claude/skills/picture-design/scripts`.

## Before step 1: the brief

Ask once, in one grouped question, what is missing: the destination (deck, Word document, site, social post, print)
and who reads it; the number of images, their sizes and formats; the charter to respect; whether text sits in the
image; the deadline. Create `<working folder>/picture-design/<project>/` and write `BRIEF.md`, one row per image
(name, size in pixels, format, destination, alpha yes or no). Done when every image has its row.

## 1. Three directions (gate)

Three truly different directions for the same brief, each with: a concept in one line, a palette as roles (ground,
text, one accent), a type pairing, a light or rendering style, a technique (flat vector, illustrated plate, photo-like
plate, line pictogram, isometric). One **styleframe** per direction at the final size of the main image: a composition
`styleframes/<d>.html` rendered by `$K/render_html.sh <in.html> <out.png> <w> <h>`, with a plate from
`local-image-plates` when the technique asks for one. Then `$PY -I $K/contact_sheet.py directions.png styleframes/*.png`.
Show the sheet and wait for the choice. Done when the owner names one direction (or a mix, in their words).

## 2. The spec (`DESIGN.md`)

The single source of the set: palette by role with hex values; fonts as LOCAL files beside the compositions
(`@font-face url(...)`); grid, margins, corner radius, stroke widths, shadows; for pictograms the canvas and stroke
(for example 48 px canvas, 3 px stroke, round caps); what is too much; the `check_image.py` thresholds (palette list,
`--min-palette`, `--max-kb`). Every composition copies these values as CSS variables. Done when `grep -n "{{" DESIGN.md`
prints nothing and the thresholds are written.

## 3. Produce

For each row of `BRIEF.md`:

1. Plate if the image needs one: `local-image-plates` (magenta background, hue key, its witness `check_key.py`).
2. Composition `src/<name>.html` with the variables of `DESIGN.md`, the plate and the text.
3. Render: `$K/render_html.sh src/<name>.html out/<name>.png <w> <h>` (scale 2 for a retina or print master).

Seed, prompt and composition stay in `src/`, so that a variant replays. A third-party design tool (an editor, an
image CLI) is used only once `try-third-party-tool` has adopted it, and always through `run-in-sandbox`.
Done when every row of `BRIEF.md` has its file in `out/`.

## 4. Check (gate)

1. Each file: `$PY -I $K/check_image.py out/<name>.png --size <w>x<h> --alpha <required|forbidden> --palette "<hex,...>"
   --min-palette <spec> --max-kb <spec>`. Done when every file prints `RESULT: 0 red`.
2. The set: `$PY -I $K/contact_sheet.py set.png out/*.png`. Look at it at full size and at the size the reader will see
   (a slide thumbnail, a phone): text that cannot be read there is a defect.
3. In its destination: insert into a COPY of the deck or document and look at the destination application's own
   render (PowerPoint or Word export to PDF), since that is what the recipient reads.
4. Show the sheet and the destination render; wait for the go. Done when all witnesses are at 0 red and the owner says go.

## 5. Deliver

Files named `<project>-<nn>-<subject>.<ext>` (PNG, plus SVG or WebP when the destination takes them). `DELIVERY.md`
lists for each file: size, weight, alternative text, destination, and the replay command. Images placed into an
existing deck or document are inserted in place (python-pptx or python-docx), the document is never regenerated.
Done when `DELIVERY.md` has a row per file and the destination copy renders as shown at step 4.

## What goes wrong

| symptom | remedy |
|---|---|
| the render differs between two machines | a remote or system font: put the font files beside the composition |
| a model plate drifts off the palette | `check_image.py --palette` goes red: regenerate with another seed or recolour in the composition |
| a pink fringe or halo on a keyed plate | `local-image-plates`, its witness, and the sheet's checkerboard |
| text readable at full size, lost on the slide | check at the reader's size (step 4.2), then enlarge in `DESIGN.md`, not image by image |
| PowerPoint "save as PNG" writes nothing | export the copy to PDF and rasterise it (`pdftoppm -r 80`) |
| a paid image API is tempting | local generation first; a paid call only after the owner confirms its cost |
