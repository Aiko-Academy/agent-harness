"""Key out a pink or magenta background that is NOT flat (gradient, sun glow) from a locally generated image.
Usage: python -I key_by_hue.py IN.png OUT_RGBA.png [--preview PREVIEW.png] [--halo-top 0.26] [--reach 60]
The background is found by hue (magenta to pink, 285 to 343 degrees, saturation above 0.22), grown through pale lilac haze and the white
of a sun glow that touches it, then cleaned: haze islands, a 4 px fringe, small enclosed holes. Red roofs and bricks (hue above 343) stay.
Tuned for a magenta background; for another key colour the hue constants below need re-tuning, and check_key.py shows where.
Needs numpy, scipy, pillow. --preview composites the result over a flat blue to see the edges."""
import argparse
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ap = argparse.ArgumentParser()
ap.add_argument("src"); ap.add_argument("dst"); ap.add_argument("--preview")
ap.add_argument("--halo-top", type=float, default=0.26, help="fraction of the height where a white sun glow may be keyed (0.5 when the glow reaches the horizon)")
ap.add_argument("--reach", type=int, default=60, help="pale pink counts as background only within this many px of strong pink")
a = ap.parse_args()
im = Image.open(a.src).convert("RGB"); rgb = np.asarray(im).astype(np.float32) / 255
hsv = np.asarray(im.convert("HSV")).astype(np.float32)
h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
strong = (h > 285) & (h < 343) & (s > 0.22)                 # background; above 343 degrees it is red (roofs, bricks), which stays
tinted = (h > 262) & (h < 358)                              # pink to lilac hue, any saturation
pale = tinted & (s > 0.08)                                  # pale pink or lilac: haze and fringe, kept only when it touches the background
top = np.arange(h.shape[0])[:, None] < a.halo_top * h.shape[0]
halo = (s < 0.22) & (v > 0.85) & top                        # white of the sun, only in the upper part (a dome highlight below stays)
near = ndi.binary_dilation(strong, iterations=a.reach)
cand = strong | (pale & near) | halo
lab, _ = ndi.label(cand)
seed = np.unique(lab[strong]); bg = np.isin(lab, seed[seed > 0]) & cand
bg = ndi.binary_opening(bg, iterations=1)
haze = (h > 268) & (h < 310) & (s > 0.10) & (s < 0.26) & (v > 0.75) & ndi.binary_dilation(bg, iterations=40)   # horizon haze islands the connection misses
bg = bg | ndi.binary_opening(haze, iterations=1)
bg = bg | (ndi.binary_dilation(bg, iterations=4) & tinted & (s > 0.10))                          # fringe: blended pixels next to the background
lf, nf = ndi.label(bg)                                      # a pink roof taken for background leaves a small enclosed hole: fill islands that never touch the border
if nf:
    area = ndi.sum(bg, lf, range(1, nf + 1)); edge = np.zeros(bg.shape, bool); edge[[0, -1], :] = True; edge[:, [0, -1]] = True
    touching = set(np.unique(lf[edge & bg])) - {0}
    small = [i + 1 for i in range(nf) if area[i] < 0.0004 * bg.size and (i + 1) not in touching]
    bg = bg & ~np.isin(lf, small)
alpha = 1.0 - ndi.gaussian_filter(bg.astype(np.float32), 0.8)
out = rgb.copy(); grey = out.mean(2, keepdims=True)
tint = ndi.binary_dilation(bg, iterations=3) & tinted & (s > 0.10)   # includes the background itself: the blurred alpha makes its first pixels semi-visible
out[tint] = grey[tint] * np.array([0.93, 1.0, 1.08], np.float32)                      # pink fringe pulled to a cooler grey
Image.fromarray((np.dstack([out, alpha]) * 255).clip(0, 255).astype(np.uint8), "RGBA").save(a.dst)
if a.preview:
    blue = np.ones_like(rgb) * np.array([0.35, 0.62, 0.93], np.float32)
    Image.fromarray(((out * alpha[..., None] + blue * (1 - alpha[..., None])) * 255).astype(np.uint8)).save(a.preview)
print("background keyed: %.1f %% of the image" % (100 * bg.mean()))
