"""Shader-ready textures derived from finished CC0 textures.

Starting point is always a finished texture (see docs/texture_production.md): the
originals live in source_art/cc0_kenney (Kenney Particle Pack, CC0) and
source_art/cc0_picster (Raffaele Picca, CC0) with their licenses. This script keeps
their painted silhouettes and rebuilds the values so our shaders can use them:
threshold -> silhouette, distance transform -> interior gradient (0.5 = edge, 1 = core),
plus packed channels where a shader needs them.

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
