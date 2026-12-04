"""Union of two alphas: the rembg segmentation (solid dark objects) and the hue key (pale glass, soft edges).

The hue key alone removes the sides of a graphite or metal object that reflects the magenta background, and
check_key.py still prints 0 red (measured on 2026-10-27: a server box lost its left face, the witness passed).
The segmentation keeps solid objects whole but fails on pale glass; the union keeps both.

usage (rembg venv): python -I union_key.py <plate.png> <hue_rgba.png> <out_rgba.png> [--strong]
  <hue_rgba.png> is the output of key_by_hue.py on the same plate.
  --strong also pulls the magenta cast out of pale glass (it then reads violet: run recolour_cast.py after).
"""
import sys

import numpy as np
from PIL import Image
from rembg import new_session, remove


def main():
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    src, hue, dst = sys.argv[1:4]
    strong = "--strong" in sys.argv[4:]
    plate = Image.open(src).convert("RGB")
    seg = remove(plate, session=new_session("isnet-general-use"), only_mask=True)
    a_seg = np.asarray(seg, dtype=np.float32) / 255.0
    a_hue = np.asarray(Image.open(hue).convert("RGBA"), dtype=np.float32)[..., 3] / 255.0
    alpha = np.maximum(a_seg, a_hue)
    rgb = np.asarray(plate, dtype=np.float32) / 255.0
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # de-spill: where red and blue both exceed green, the pixel carries the background's magenta
    spill = np.clip(np.minimum(r, b) - g, 0, 1)
    rgb[..., 0] -= spill * (0.95 if strong else 0.85)
    rgb[..., 2] -= spill * (0.25 if strong else 0.55)
    if strong:
        cast = np.clip(r - g, 0, 1) * (b > g)
        rgb[..., 0] -= cast * 0.5
    out = np.dstack([np.clip(rgb, 0, 1), alpha])
    Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(dst)
    print(f"opaque share {float((alpha > 0.5).mean()):.3f}")


if __name__ == "__main__":
    main()
