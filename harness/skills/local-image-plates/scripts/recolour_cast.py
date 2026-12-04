"""Remap the violet-to-magenta cast that a magenta background leaves in pale glass onto the charter's hue.

After union_key.py --strong, frosted glass still reads violet; a charter that allows blues only goes red on
check_image.py --palette. Pixels whose hue lies in [--from, --to] degrees take hue --hue and keep --keep of their
saturation; alpha is untouched. The script prints the share of opaque pixels it changed: a share near 1 on an object
meant to be coloured says the range is too wide.

usage (any venv with numpy and Pillow, e.g. rembg):
  python -I recolour_cast.py <in_rgba.png> <out_rgba.png> [--hue 215] [--from 240] [--to 345] [--keep 0.45]
"""
import argparse

import numpy as np
from PIL import Image


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--hue", type=float, default=215.0, help="target hue in degrees (215: a cool blue)")
    ap.add_argument("--from", dest="lo", type=float, default=240.0)
    ap.add_argument("--to", dest="hi", type=float, default=345.0)
    ap.add_argument("--keep", type=float, default=0.45, help="share of saturation kept")
    a = ap.parse_args()

    im = np.asarray(Image.open(a.src).convert("RGBA")).astype(np.float32) / 255.0
    rgb, alpha = im[..., :3], im[..., 3]
    hsv = np.asarray(Image.fromarray((rgb * 255).astype(np.uint8), "RGB").convert("HSV")).astype(np.float32)
    h = hsv[..., 0] * 360.0 / 255.0
    mask = (h >= a.lo) & (h <= a.hi) & (alpha > 0.02)
    hsv[..., 0] = np.where(mask, a.hue * 255.0 / 360.0, hsv[..., 0])
    hsv[..., 1] = np.where(mask, hsv[..., 1] * a.keep, hsv[..., 1])
    out = np.asarray(Image.fromarray(hsv.astype(np.uint8), "HSV").convert("RGB")).astype(np.float32) / 255.0
    Image.fromarray((np.dstack([out, alpha]) * 255).astype(np.uint8), "RGBA").save(a.dst)
    share = float(mask.sum() / max((alpha > 0.02).sum(), 1))
    print(f"recoloured share of opaque pixels: {share:.3f}")


if __name__ == "__main__":
    main()
