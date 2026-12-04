"""Witness for key_by_hue.py: measures what a keyed RGBA image must not show. Exit 1 on any breach.
Usage: python -I check_key.py KEYED.png [--sky X0 X1 Y0 Y1] [--solid X0 X1 Y0 Y1] [--no-glow]
Boxes are fractions of the image. Defaults: sky = top centre (0.40 0.60 0.02 0.15), must be transparent.
Measures: (1) pink fringe within 3 px of the removed background, under 0.05 % of the image; (2) floating pale pink-white glow
(sun halo, pink haze) above the bottom quarter, under 0.02 % (skip with --no-glow when the subject itself is pale, e.g. clouds);
(3) sky box mean alpha under 0.02; (4) no enclosed transparent island under 0.04 % of the image (a red roof taken for background);
(5) optional --solid box mean alpha above 0.97 (a part that must stay opaque, e.g. a dome).
A green here is only as strong as its measures: always look at the --preview of key_by_hue.py too."""
import argparse, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ap = argparse.ArgumentParser(); ap.add_argument("img")
ap.add_argument("--sky", type=float, nargs=4, default=[0.40, 0.60, 0.02, 0.15]); ap.add_argument("--solid", type=float, nargs=4)
ap.add_argument("--no-glow", action="store_true")
a = ap.parse_args()
im = Image.open(a.img); alpha = np.asarray(im)[..., 3] / 255; H, W = alpha.shape
hsv = np.asarray(im.convert("RGB").convert("HSV")).astype(float); h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255

def mean_alpha(box):
    x0, x1, y0, y1 = box
    return alpha[int(H * y0):int(H * y1), int(W * x0):int(W * x1)].mean()

edge = ndi.binary_dilation(alpha < 0.1, iterations=3)
fringe = ((alpha > 0.1) & edge & (h > 285) & (h < 355) & (s > 0.15)).mean() * 100
glow = ((alpha > 0.5) & (h > 262) & (h < 358) & (s > 0.04) & (s < 0.30) & (v > 0.85) & (np.arange(H)[:, None] < 0.75 * H)).mean() * 100
lab, n = ndi.label(alpha < 0.5)
border = np.zeros(alpha.shape, bool); border[[0, -1], :] = True; border[:, [0, -1]] = True
touching = set(np.unique(lab[border]))
area = ndi.sum(np.ones(alpha.shape), lab, range(1, n + 1))
holes = sum(1 for i in range(1, n + 1) if i not in touching and area[i - 1] < 0.0004 * alpha.size)

rows = []
def check(name, val, ok, rule): rows.append((name, val, ok, rule))
check("pink fringe", fringe, fringe < 0.05, "< 0.05")
if not a.no_glow: check("floating glow", glow, glow < 0.02, "< 0.02")
sky = mean_alpha(a.sky); check("sky alpha", sky, sky < 0.02, "< 0.02")
check("enclosed holes", holes, holes == 0, "== 0")
if a.solid: solid = mean_alpha(a.solid); check("solid alpha", solid, solid > 0.97, "> 0.97")
for name, val, ok, rule in rows: print("%-15s %s %.3f (%s)" % (name, "OK  " if ok else "RED ", val, rule))
bad = sum(not ok for _, _, ok, _ in rows)
print("RESULT: %d red" % bad); sys.exit(1 if bad else 0)
