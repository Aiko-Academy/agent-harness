---
name: local-image-plates
description: "Generate image plates locally with FLUX.2 Klein (mflux) and key out a pink or magenta background, at zero API cost. Use when a paid image API should be avoided, a flat magenta background comes back as a gradient, or a keyed plate shows a pink fringe or holes. (FR: images locales, detourer un fond)"
---

# Local image plates: generate, key, witness

A local model draws a plate on a magenta background, a hue key removes the background, and a witness measures the
result. The model does not keep the background flat (gradient, sun glow), so the classic magenta key fails and
the hue key in [`scripts/key_by_hue.py`](scripts/key_by_hue.py) replaces it. Plates are drafts and variants; a plate
already validated by the owner stays.

## Steps

1. **Install once.** `uv venv --python 3.12 ~/.venvs/mflux`, then `uv pip install -U mflux 'pillow<12'` in it. mflux
   0.9.x does not know FLUX.2 Klein and Pillow 13 breaks the import. The first call downloads about 12 GB; peak memory is about 10 GB.
   Done when `~/.venvs/mflux/bin/mflux-generate-flux2 --help` prints its options.
2. **Write the prompt file.** Ask for ONE flat uniform pure magenta `#FF00FF` background with no gradient, cloud, sun or haze,
   no text, no people. Name the style and the light. Size is a multiple of 16: 1344x768 (16:9), 1536x640 (21:9).
   Done when the file states the background, the style and the exclusions.
3. **Generate three seeds.** `mflux-generate-flux2 --model Runpod/FLUX.2-klein-4B-mflux-4bit --base-model flux2-klein-4b
   --steps 8 --width 1344 --height 768 --seed 7 --prompt-file p.txt --output out.png --no-metadata`. To match a composition or a
   drawing style, use `mflux-generate-flux2-edit` with `--image-paths` (a missing reference makes it fail: drop it or fall back to
   the text command). A seed fixes the result and changes the structure: replay a defect with another seed. 45 to 130 s per image.
   Done when each seed has a PNG.
4. **Key it.** `python -I scripts/key_by_hue.py in.png out_rgba.png --preview prev.png`. Add `--halo-top 0.5` when the sun
   glow reaches the horizon (landscapes seen from the air).
5. **Run the witness.** `python -I scripts/check_key.py out_rgba.png`, with `--solid X0 X1 Y0 Y1` on a part that must stay opaque and
   `--no-glow` when the subject is itself pale (clouds). Done when it prints `RESULT: 0 red`.
6. **Look at the preview over blue.** The witness missed two defects that the eye saw (a white glow floating on a deck, pink patches in
   the haze). When the eye finds one, add the measure to `check_key.py` and watch it go red before fixing the key.
7. **Solid dark objects: unite with a segmentation.** A graphite, metal or glossy object reflects the magenta, and the hue key
   removes its sides while `check_key.py` still prints 0 red. Run [`scripts/union_key.py`](scripts/union_key.py) in a rembg venv
   (`uv pip install 'rembg[cpu]'`) on the plate and the hue-keyed output; add `--strong` when pale glass keeps a pink cast, then
   [`scripts/recolour_cast.py`](scripts/recolour_cast.py) to move the remaining violet onto the charter's hue. Done when the
   preview over blue shows every face of the object and the palette witness of the charter passes.

## What goes wrong

| symptom | cause | remedy |
|---|---|---|
| holes in roofs or bricks | red hues above 343 degrees taken for background | the key stops at 343; enclosed islands are refilled |
| white blob above the subject | sun glow beyond the default 26 % of the height | `--halo-top` |
| pink band at the horizon | pale lilac haze cut off from the background | already keyed, check with `--preview` |
| keyed result fine, edge pink | fringe | the 4 px fringe pass; a blur of the alpha makes first pixels visible, so tint them too |
| a dark box loses a face, witness 0 red | the face reflects magenta and the key takes it for background | step 7, union with rembg |
| frosted glass reads violet after the union | the magenta cast survives the de-spill | `recolour_cast.py`; a recoloured share near 1 means the range is too wide |
| rembg alone on pale glass | segmentation drops low-contrast objects | never alone on pale subjects: the union keeps the hue key's alpha |

For another key colour (green screen) the hue constants in `key_by_hue.py` need re-tuning; the witness shows where.
