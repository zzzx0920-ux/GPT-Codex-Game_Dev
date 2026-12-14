"""Hand-painted-style masks for the slash effect, made in code.

slash_mask.png (512 x 128), UV.x along the arc (0 = tail, 1 = head),
UV.y across the band (0 = inner edge, 1 = outer blade edge):
  R = shape: solid rounded head, body that thins toward the tail and splits
      into tapering spikes (hard edges, 1-2 px anti-aliasing)
  G = core: brightest along the blade edge and near the head
  B = breakup noise used for erosion
Card masks (128 x 128, white shapes on black): spark streak, four-point flare, ember dot.
"""
import sys
import numpy as np
from PIL import Image

out_slash, out_shared = sys.argv[1], sys.argv[2]
rng = np.random.default_rng(11)
W, H = 512, 128
x = (np.arange(W) + 0.5) / W
v = (np.arange(H) + 0.5) / H
X, V = np.meshgrid(x, v)          # V row index -> v (top of image = v 0)

def aa(d, px):                    # signed distance (in uv) -> 0..1 with ~px pixel edge
    return np.clip(0.5 + d / (px / H), 0.0, 1.0)

def smooth(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

# Body: anchored on the outer edge (v = 1), width grows toward the head.
width = 0.12 + 0.88 * smooth(0.25, 0.92, X)
body = aa(V - (1.0 - width), 1.5)
# Rounded head: cut the very end into a curve.
head_end = 0.985 - 0.06 * ((V - 0.55) / 0.45) ** 2
body *= aa(head_end - X, 1.5)
# Spikes: tapering teeth that tear the inner part of the tail.
spikes = np.zeros_like(X)
for v0, x_tip, x_base, half in [(0.18, 0.30, 0.80, 0.07), (0.36, 0.12, 0.74, 0.08),
                                (0.55, 0.20, 0.70, 0.07), (0.72, 0.05, 0.62, 0.09),
                                (0.88, 0.00, 0.55, 0.12)]:
    t = smooth(x_tip, x_base, X)                      # 0 at tip, 1 at base
    w = half * t
    spikes = np.maximum(spikes, aa(w - np.abs(V - v0), 1.2) * (X > x_tip))
# Tail = spikes where the body has thinned out, plus a clean blade line on the outer edge.
tail_zone = 1.0 - smooth(0.55, 0.8, X)
shape = np.maximum(body, spikes)
blade = aa(0.035 - np.abs(V - 0.965), 1.0) * aa(X - 0.0, 1.0)
shape = np.clip(np.maximum(shape, blade), 0, 1)
core = np.clip(smooth(0.55, 0.97, V) * (0.35 + 0.65 * smooth(0.3, 0.95, X)), 0, 1)
f = np.fft.fftfreq(H)[:, None]; g = np.fft.fftfreq(W)[None, :]
r = np.sqrt(f ** 2 + (g * 0.5) ** 2); r[0, 0] = 1
noise = np.real(np.fft.ifft2((rng.normal(size=(H, W)) + 1j * rng.normal(size=(H, W))) / r ** 1.4))
noise = (noise - noise.min()) / (noise.max() - noise.min())
rgb = (np.stack([shape, core, noise], -1) * 255).astype(np.uint8)
Image.fromarray(rgb, 'RGB').save(f'{out_slash}/slash_mask.png')

n = 128
y, xx = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
def save(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'L').save(f'{out_shared}/{name}')
# Streak: long along Y (velocity axis), tapered, hard edge.
streak = np.clip((1 - np.abs(xx) / (0.28 * (1 - np.abs(y)) + 1e-3)), 0, 1)
save(np.clip(streak * 3, 0, 1) * (np.abs(y) < 1), 'spark_streak_mask.png')
ang = np.arctan2(y, xx); rad = np.sqrt(xx ** 2 + y ** 2)
flare_r = 0.22 + 0.75 * np.abs(np.cos(2 * ang)) ** 14
save(np.clip((flare_r - rad) / 0.04, 0, 1), 'flare_mask.png')
save(np.clip((0.75 - rad) / 0.75, 0, 1) ** 0.7, 'ember_mask.png')
print('ok')
