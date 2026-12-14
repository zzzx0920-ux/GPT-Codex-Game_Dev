"""Masks for the thrust / slam attacks, made in code (all MIT, no external art).

vfx/slam/crack_mask.png  (256 x 256): R = jagged radial cracks from the centre,
                                      G = 1 at the centre -> 0 at the edge (for fade/glow)
vfx/shared/textures/puff_mask.png (128 x 128): lumpy toon puff for dust and smoke
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

slam_dir, shared_dir = sys.argv[1], sys.argv[2]
rng = np.random.default_rng(5)
N = 256
img = Image.new('L', (N * 2, N * 2), 0)
d = ImageDraw.Draw(img)
c = N
def branch(x, y, ang, length, width, depth):
    pts = [(x, y)]
    for _ in range(int(length / 14)):
        ang += rng.normal(0, 0.28)
        x += np.cos(ang) * 14; y += np.sin(ang) * 14
        pts.append((x, y))
        width *= 0.9
        if depth < 1 and rng.random() < 0.1:
            branch(x, y, ang + rng.choice([-1, 1]) * rng.uniform(0.5, 1.0), length * 0.35, width * 0.8, depth + 1)
    for (x0, y0), (x1, y1), k in zip(pts, pts[1:], range(len(pts))):
        d.line([(x0, y0), (x1, y1)], fill=255, width=max(2, int(width * (1 - k / len(pts)))))
for k in range(9):
    a = 2 * np.pi * k / 9 + rng.uniform(-0.25, 0.25)
    branch(c, c, a, rng.uniform(170, 240), 16, 0)
d.ellipse([c - 30, c - 30, c + 30, c + 30], fill=255)
shape = np.array(img.resize((N, N), Image.LANCZOS)) / 255.0
yy, xx = (np.mgrid[0:N, 0:N] + 0.5) / N * 2 - 1
dist = np.clip(1 - np.sqrt(xx ** 2 + yy ** 2), 0, 1)
rgb = np.stack([shape, dist, np.zeros_like(shape)], -1)
Image.fromarray((rgb * 255).astype(np.uint8), 'RGB').save(f'{slam_dir}/crack_mask.png')

n = 128
y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
r = np.sqrt(x ** 2 + y ** 2); a = np.arctan2(y, x)
lumps = 0.8 + 0.05 * np.sin(7 * a + 0.7) + 0.03 * np.sin(11 * a + 2.1)
puff = np.clip((lumps - r) / 0.5, 0, 1) ** 0.8
Image.fromarray((puff * 255).astype(np.uint8), 'L').save(f'{shared_dir}/puff_mask.png')
print('ok')
