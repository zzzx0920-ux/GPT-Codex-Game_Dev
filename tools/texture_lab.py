"""Texture lab: VFX textures made the way the reference artists make them, in code.

Every texture stores *gradients*, not flat white shapes, so one image gives the shader
shape, outline, erosion order and colour (through a ramp):

  toon_smoke_atlas.png  2x2 atlas of cartoon smoke puffs rendered from bundles of
                        random spheres (McGuire et al. 2004 "Real-Time Cartoon Rendering
                        of Smoke"): RG = normal.xy, B = erosion order, A = coverage SDF
  slash_sdf_mask.png    512x128 slash: R = shape distance field (0.5 = edge, 1 = core),
                        G = motion-blurred brush streaks, B = tiling breakup noise
  flare_sdf.png         round core + 4 long and 4 short rays, distance field with interior gradient
  spark_sdf.png         tapered streak, distance field with interior gradient
  cell_noise.png        tiling cellular (Voronoi) noise, rounded cells for toon breakup
  *_ramp.png            gradient maps (LUT): value -> colour, swapped to recolour effects

Usage: python3 tools/texture_lab.py <out_shared_textures> <out_slash_dir>
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

shared, slash_dir = sys.argv[1], sys.argv[2]
rng = np.random.default_rng(42)


def save_gray(a, path):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), 'L').save(path)


def sdf_from_mask(mask, spread):
    """Signed distance (in pixels) -> 0..1 with 0.5 on the edge, `spread` px each way."""
    inside = ndimage.distance_transform_edt(mask)
    outside = ndimage.distance_transform_edt(~mask)
    d = inside - outside
    return np.clip(0.5 + d / (2.0 * spread), 0, 1)


def tiling_noise(n, falloff, seed):
    r = np.random.default_rng(seed)
    f = np.fft.fftfreq(n)
    rad = np.sqrt(f[:, None] ** 2 + f[None, :] ** 2); rad[0, 0] = 1
    spec = (r.normal(size=(n, n)) + 1j * r.normal(size=(n, n))) / rad ** falloff
    spec[0, 0] = 0
    a = np.real(np.fft.ifft2(spec))
    return (a - a.min()) / (a.max() - a.min())


# ---------------------------------------------------------------- toon smoke atlas
def smoke_puff(size, seed):
    r = np.random.default_rng(seed)
    y, x = (np.mgrid[0:size, 0:size] + 0.5) / size * 2 - 1
    y = -y
    zbuf = np.full((size, size), -9.0)
    nrm = np.zeros((size, size, 3))
    # One big core sphere plus lumps around it (a cauliflower silhouette).
    spheres = [(0.0, -0.05, 0.0, 0.5)]
    for _ in range(r.integers(7, 11)):
        a = r.uniform(0, 2 * np.pi)
        d = r.uniform(0.25, 0.48)
        spheres.append((np.cos(a) * d, np.sin(a) * d * 0.9 + 0.05, r.uniform(-0.2, 0.25), r.uniform(0.22, 0.36)))
    for cx, cy, cz, rad in spheres:
        d2 = (x - cx) ** 2 + (y - cy) ** 2
        hit = d2 < rad ** 2
        z = cz + np.sqrt(np.clip(rad ** 2 - d2, 0, None))
        front = hit & (z > zbuf)
        zbuf[front] = z[front]
        n = np.stack([(x - cx), (y - cy), (z - cz)], -1) / rad
        nrm[front] = n[front]
    cover = zbuf > -9
    sdf = sdf_from_mask(cover, size * 0.035)
    # Erosion order: thin/back parts and rims go first, plus noise so it breaks into chunks.
    depth = np.where(cover, (zbuf - zbuf[cover].min()) / (np.ptp(zbuf[cover]) + 1e-6), 0)
    inner = ndimage.distance_transform_edt(cover)
    inner = inner / (inner.max() + 1e-6)
    noise = ndimage.gaussian_filter(tiling_noise(size, 1.6, seed + 100), 3)
    erosion = np.clip(0.55 * inner ** 0.6 + 0.3 * depth + 0.2 * noise, 0, 1) * cover
    nrm = np.where(cover[..., None], nrm, [0, 0, 1])
    return np.stack([nrm[..., 0] * 0.5 + 0.5, nrm[..., 1] * 0.5 + 0.5, erosion, sdf], -1)

S = 256
atlas = np.zeros((S * 2, S * 2, 4))
for k in range(4):
    atlas[(k // 2) * S:(k // 2 + 1) * S, (k % 2) * S:(k % 2 + 1) * S] = smoke_puff(S, k * 7 + 3)
Image.fromarray((atlas * 255 + 0.5).astype(np.uint8), 'RGBA').save(f'{shared}/toon_smoke_atlas.png')

# ---------------------------------------------------------------- slash SDF mask
W, H = 512, 128
X, V = np.meshgrid((np.arange(W) + 0.5) / W, (np.arange(H) + 0.5) / H)
def smooth(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
width = 0.1 + 0.9 * smooth(0.2, 0.9, X)
body = V > (1.0 - width)
body &= X < (0.99 - 0.07 * ((V - 0.55) / 0.45) ** 2)
teeth = np.zeros_like(body)
for v0, x_tip, x_base, half in [(0.2, 0.32, 0.8, 0.06), (0.38, 0.14, 0.72, 0.07), (0.56, 0.22, 0.7, 0.06),
                                (0.72, 0.06, 0.6, 0.08), (0.88, 0.0, 0.5, 0.1)]:
    t = smooth(x_tip, x_base, X)
    teeth |= (np.abs(V - v0) < half * t) & (X > x_tip) & (X < 0.8)
shape = body | teeth
sdf = sdf_from_mask(shape, 6)
# Core: distance to the blade edge (outer rim) and the head, folded into the SDF so the
# value keeps rising inside: 0.5 edge -> 1.0 hottest core.
core = smooth(0.5, 1.0, V) * smooth(0.1, 0.95, X)
shape_grad = np.where(sdf > 0.5, 0.5 + 0.5 * np.clip(0.55 * (sdf - 0.5) * 2 + 0.6 * core, 0, 1), sdf)
# Brush streaks: random lines along the arc, motion-blurred along X (the painters' trick).
streak = np.zeros((H, W))
for _ in range(60):
    row = rng.integers(0, H); x0 = rng.integers(0, W // 2); x1 = rng.integers(W // 2, W)
    streak[row, x0:x1] = rng.uniform(0.4, 1.0)
streak = ndimage.gaussian_filter(streak, (1.2, 0)); streak = ndimage.uniform_filter1d(streak, 41, axis=1)
streak = (streak - streak.min()) / (np.ptp(streak) + 1e-6)
noise = tiling_noise(512, 1.3, 9)[:H, :W]
Image.fromarray((np.stack([shape_grad, streak, noise], -1) * 255 + 0.5).astype(np.uint8), 'RGB').save(f'{slash_dir}/slash_sdf_mask.png')

# ---------------------------------------------------------------- card SDFs
n = 128
yy, xx = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
ang = np.arctan2(yy, xx); rad = np.sqrt(xx ** 2 + yy ** 2)
def inner_gradient(mask, spread, power=0.6):
    # Like sdf_from_mask, but the inside keeps rising to 1.0 at the thickest point,
    # so core_cut picks a real hot centre and erosion eats from the rim inward.
    inside = ndimage.distance_transform_edt(mask)
    outside = ndimage.distance_transform_edt(~mask)
    inner = (inside / max(inside.max(), 1e-6)) ** power
    return np.where(mask, 0.5 + 0.5 * inner, np.clip(0.5 - outside / (2.0 * spread), 0, 0.5))

# Flare: round core, four long rays and four short diagonal rays.
flare = (rad < 0.24) | (rad < (0.2 + 0.74 * np.abs(np.cos(2 * ang)) ** 22)) | (rad < (0.16 + 0.36 * np.abs(np.sin(2 * ang)) ** 30))
save_gray(inner_gradient(flare, 10, 0.5), f'{shared}/flare_sdf.png')
streak_shape = np.abs(xx) < 0.22 * np.clip(1 - np.abs(yy), 0, 1) ** 1.3
save_gray(inner_gradient(streak_shape, 6, 0.6), f'{shared}/spark_sdf.png')

# ---------------------------------------------------------------- cellular noise
m = 256; cells = 14
pts = rng.uniform(0, m, size=(cells, 2))
gy, gx = np.mgrid[0:m, 0:m]
d1 = np.full((m, m), 1e9); d2 = np.full((m, m), 1e9)
for oy in (-m, 0, m):
    for ox in (-m, 0, m):
        for px, py in pts:
            d = np.sqrt((gx - px - ox) ** 2 + (gy - py - oy) ** 2)
            d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
cell = np.clip((d2 - d1) / (m / cells * 0.9), 0, 1) ** 0.5   # rounded cells, dark seams
save_gray(cell, f'{shared}/cell_noise.png')

# ---------------------------------------------------------------- ramps (gradient maps)
def ramp(stops, path, w=256):
    t = np.linspace(0, 1, w)
    rgb = np.stack([np.interp(t, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], -1)
    Image.fromarray(rgb[None].astype(np.uint8), 'RGB').save(path)
ramp([(0, (20, 40, 120)), (0.3, (40, 90, 230)), (0.55, (90, 190, 255)), (0.8, (200, 245, 255)), (1, (255, 255, 255))], f'{slash_dir}/slash_ramp.png')
ramp([(0, (120, 40, 10)), (0.3, (220, 110, 20)), (0.6, (255, 190, 60)), (0.85, (255, 240, 170)), (1, (255, 255, 240))], f'{shared}/gold_ramp.png')
ramp([(0, (95, 80, 82)), (0.45, (170, 150, 140)), (0.75, (225, 210, 195)), (1, (250, 244, 232))], f'{shared}/dust_ramp.png')
print('ok')
