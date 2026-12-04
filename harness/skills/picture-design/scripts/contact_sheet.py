"""Contact sheet: every image of a set on one PNG, labelled, at one thumbnail width, so the owner judges
the set as a set (consistency of palette, weight, framing) in one look.

    python -I contact_sheet.py sheet.png img1.png img2.png ... [--cols 3] [--thumb 480] [--bg "#2B2B2B"]

Transparent images are laid over a checkerboard, so a halo or a fringe shows instead of hiding on the
sheet's own background.
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageFont


def checker(size, step=12):
    im = Image.new("RGB", size, (200, 200, 200))
    d = ImageDraw.Draw(im)
    for y in range(0, size[1], step):
        for x in range((y // step) % 2 * step, size[0], step * 2):
            d.rectangle([x, y, x + step - 1, y + step - 1], fill=(150, 150, 150))
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("images", nargs="+")
    ap.add_argument("--cols", type=int, default=3)
    ap.add_argument("--thumb", type=int, default=480)
    ap.add_argument("--bg", default="#2B2B2B")
    a = ap.parse_args()

    font = ImageFont.load_default()
    thumbs = []
    noms = [os.path.basename(p) for p in a.images]
    # Two files with the same name would carry the same label: name the parent folder too.
    etiquette = {p: (os.path.join(os.path.basename(os.path.dirname(os.path.abspath(p))), os.path.basename(p))
                     if noms.count(os.path.basename(p)) > 1 else os.path.basename(p)) for p in a.images}
    for p in a.images:
        im = Image.open(p).convert("RGBA")
        ratio = a.thumb / im.width
        im = im.resize((a.thumb, max(1, round(im.height * ratio))), Image.LANCZOS)
        base = checker(im.size)
        base.paste(im, (0, 0), im)
        thumbs.append((etiquette[p], base))

    pad, label_h = 16, 18
    rows = (len(thumbs) + a.cols - 1) // a.cols
    cell_h = max(t.height for _, t in thumbs) + label_h
    sheet = Image.new("RGB", (pad + a.cols * (a.thumb + pad), pad + rows * (cell_h + pad)), a.bg)
    d = ImageDraw.Draw(sheet)
    for i, (name, t) in enumerate(thumbs):
        x = pad + (i % a.cols) * (a.thumb + pad)
        y = pad + (i // a.cols) * (cell_h + pad)
        sheet.paste(t, (x, y))
        d.text((x, y + t.height + 3), name, fill=(235, 235, 235), font=font)
    sheet.save(a.out)
    print(f"{a.out} {sheet.width}x{sheet.height}, {len(thumbs)} image(s)")


main()
