"""Shader-ready textures derived from finished CC0 textures.

Starting point is always a finished texture (see docs/texture_production.md): the
originals live in source_art/cc0_kenney (Kenney Particle Pack, CC0) and
source_art/cc0_picster (Raffaele Picca, CC0) with their licenses. This script keeps
their painted silhouettes and rebuilds the values so our shaders can use them:
threshold -> silhouette, distance transform -> interior gradient (0.5 = edge, 1 = core),
plus packed channels where a shader needs them.

  flame_shape_mask.png  R: Kenney flame_05 tongue, widened, base rounded, interior gradient hot
                        low and centred; G: distortion weight; B: erosion noise
  flame_tongue_atlas.png 2x2 tongues for particle cards (flame_05, flame_06 and mirrors)
  fire_toon_ramp.png    three hard tones: red outer, orange, yellow core (+ near-white tip)
  bolt_atlas.png        2x2 lightning from Kenney spark_05, spark_06, spark_01, spark_02
  impact_rays_mask.png  radial impact streaks from Picster effect_2 (gradient kept)
  orb_disc_sdf.png      toon disc from Kenney circle_05
  orb_ring_sdf.png      ring from Kenney circle_02

Usage: python3 tools/cc0_textures.py vfx/shared/textures
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

out = sys.argv[1]
K = "source_art/cc0_kenney/"
P = "source_art/cc0_picster/"


def lum(path, size=None):
    im = Image.open(path).convert("RGBA")
    if size:
        im = im.resize(size, Image.LANCZOS)
    a = np.asarray(im).astype(np.float32) / 255.0
    return (a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114) * a[..., 3]


def gradient(mask, spread, power=0.6):
    inside = ndimage.distance_transform_edt(mask)
    outside = ndimage.distance_transform_edt(~mask)
    inner = (inside / max(inside.max(), 1e-6)) ** power
    return np.where(mask, 0.5 + 0.5 * inner, np.clip(0.5 - outside / (2.0 * spread), 0, 0.5))


def save_l(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "L").save(f"{out}/{name}")


def fit(a, w, h, bottom=0.04, keep=0.92, tall=0.92):
    """Crop to the painted area and stretch it into w x h (keep of the width, tall of the
    height), standing on the bottom edge. Flames are stretched upward on purpose."""
    ys, xs = np.where(a > 0.12)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    im = Image.fromarray((a * 255).astype(np.uint8), "L").resize((int(w * keep), int(h * tall)), Image.LANCZOS)
    canvas = Image.new("L", (w, h), 0)
    canvas.paste(im, ((w - im.width) // 2, h - int(h * bottom) - im.height))
    return np.asarray(canvas).astype(np.float32) / 255.0


# ---- flame tongues: Kenney flame_05 / flame_06 (tall S-swoop tongues), stylized rules:
# thick rounded base, tapering curved tip, hottest low and in the middle.
def tongue(name, w, h, mirror=False, keep=0.5, tall=0.9, x=0.5):
    a = fit(lum(K + name + ".png"), w, h, keep=keep, tall=tall)
    if mirror:
        a = a[:, ::-1]
    if x != 0.5:
        a = np.roll(a, int((x - 0.5) * w), axis=1)
    m = a > 0.35
    yy, xx = np.mgrid[0:h, 0:w]
    cols = np.where(m.any(0))[0]
    if len(cols):
        rows = np.where(m.any(1))[0]
        top_y, base_y = rows.min(), rows.max()
        ry = (base_y - top_y) * 0.28
        low = yy > base_y - ry
        lc = np.where(m[int(base_y - ry)])[0]
        cx = (lc.min() + lc.max()) / 2 if len(lc) else w / 2
        rx = ((lc.max() - lc.min()) / 2 if len(lc) else w / 4) * 1.02
        # Round the flat, blurred cut at the bottom: inside the lowest part keep only an ellipse.
        m &= ~low | (((xx - cx) / max(rx, 1)) ** 2 + ((yy - (base_y - ry)) / max(ry, 1)) ** 2 < 1)
    return m


def heat_gradient(m, w, h, spread):
    g = gradient(m, spread, 0.55)
    v = 1 - (np.mgrid[0:h, 0:w][0] + 0.5) / h
    u = (np.mgrid[0:h, 0:w][1] + 0.5) / w
    heat = np.clip(1.25 - v * 0.8 - np.abs(u - 0.5) * 0.4, 0, 1)
    return np.where(m, 0.5 + (g - 0.5) * heat, g)


# 2x2 tongue atlas for particle cards: flame_05, flame_06 and their mirrors.
atlas = np.zeros((512, 512))
for k, (name, mir) in enumerate([("flame_05", False), ("flame_06", False), ("flame_05", True), ("flame_06", True)]):
    atlas[(k // 2) * 256:(k // 2 + 1) * 256, (k % 2) * 256:(k % 2 + 1) * 256] = heat_gradient(tongue(name, 256, 256, mir), 256, 256, 6)
save_l(atlas, "flame_tongue_atlas.png")

# Main flame body for vfx_flame: one wide Kenney flame_05 tongue; the particle tongues around it
# give the variety of heights (stylized rule: several separate tongues, not one blob).
W, H = 256, 512
mask = tongue("flame_05", W, H, keep=0.62, tall=0.9)
shape = heat_gradient(mask, W, H, 10)
v = 1 - (np.mgrid[0:H, 0:W][0] + 0.5) / H
distort_w = np.clip((v - 0.1) / 0.8, 0, 1) ** 1.4
noise = np.asarray(Image.open(f"{out}/perlin_noise.png").convert("L")).astype(np.float32) / 255.0
erosion = np.tile(noise, (2, 1))
rgb = np.stack([shape, distort_w, erosion], -1)
Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(f"{out}/flame_shape_mask.png")

# Three-tone toon fire ramp with hard steps: red outer, orange middle, yellow core.
t = np.linspace(0, 1, 256)
rgb = np.where(t[:, None] < 0.34, [214, 58, 30], np.where(t[:, None] < 0.68, [255, 140, 32], [255, 226, 110]))
rgb[t > 0.9] = [255, 248, 210]
Image.fromarray(rgb[None].astype(np.uint8), "RGB").save(f"{out}/fire_toon_ramp.png")

# ---- lightning atlas from Kenney sparks
atlas = np.zeros((512, 512))
for k, name in enumerate(["spark_05", "spark_06", "spark_01", "spark_02"]):
    a = lum(K + name + ".png", (256, 256))
    atlas[(k // 2) * 256:(k // 2 + 1) * 256, (k % 2) * 256:(k % 2 + 1) * 256] = gradient(a > 0.28, 256 * 0.03, 0.5)
save_l(atlas, "bolt_atlas.png")

# ---- radial impact streaks from Picster effect_2: keep its gradient, just firm it up
a = lum(P + "effect_2.png", (256, 256))
a = np.clip((a - 0.08) / 0.7, 0, 1) ** 0.8
save_l(a, "impact_rays_mask.png")

# ---- orb disc and ring from Kenney circles
save_l(gradient(lum(K + "circle_05.png", (256, 256)) > 0.3, 8, 0.7), "orb_disc_sdf.png")
save_l(gradient(lum(K + "circle_02.png", (256, 256)) > 0.35, 6, 0.6), "orb_ring_sdf.png")
print("ok")
