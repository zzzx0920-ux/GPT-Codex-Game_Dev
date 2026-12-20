"""Element textures for the cast / flight / hit presets, made in code (MIT, no outside art).

All shape textures are distance fields (0.5 = edge, rising inside), so the shaders cut
shape + outline + erosion from one channel. Colour always comes from a ramp.

  flame_atlas.png      2x2 hand-drawn-style flame tongues (SDF), for fire cards
  swirl_sdf.png        three-arm spiral, for void / cast swirls
  droplet_sdf.png      tear drop pointing up (+Y = travel direction), for water splashes
  bolt_atlas.png       2x2 jagged lightning bolts (SDF), for the electric slash
  frost_noise.png      tiling crystalline noise (sharp facets) for ice
  ripple_noise.png     tiling stretched wave noise for water flow
  <element>_ramp.png   water, fire, void, ice, electric, smoke, pickup

Usage: python3 tools/element_textures.py vfx/shared/textures
"""
import sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

out = sys.argv[1]
rng = np.random.default_rng(2026)


def sdf_from_mask(mask, spread):
    inside = ndimage.distance_transform_edt(mask)
    outside = ndimage.distance_transform_edt(~mask)
    return np.clip(0.5 + (inside - outside) / (2.0 * spread), 0, 1)


def save_gray(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), 'L').save(f'{out}/{name}')


def tiling_noise(n, falloff, seed, aspect=1.0):
    r = np.random.default_rng(seed)
    fy = np.fft.fftfreq(n)[:, None] / aspect; fx = np.fft.fftfreq(n)[None, :]
    rad = np.sqrt(fx ** 2 + fy ** 2); rad[0, 0] = 1
    spec = (r.normal(size=(n, n)) + 1j * r.normal(size=(n, n))) / rad ** falloff
    spec[0, 0] = 0
    a = np.real(np.fft.ifft2(spec))
    return (a - a.min()) / (a.max() - a.min())


def big_mask(draw_fn, n=256, ss=4):
    img = Image.new('L', (n * ss, n * ss), 0)
    draw_fn(ImageDraw.Draw(img), n * ss)
    return np.array(img.resize((n, n), Image.LANCZOS)) > 127


# ---- flame tongues: a fat base that splits into 2-3 licks curling upward
def flame(seed, n=256):
    r = np.random.default_rng(seed)
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n
    y = 1 - y                                      # 0 bottom, 1 top
    mask = np.zeros((n, n), bool)
    base = ((x - 0.5) / 0.26) ** 2 + ((y - 0.2) / 0.17) ** 2 < 1
    mask |= base
    for k in range(r.integers(2, 4)):
        cx = 0.5 + r.uniform(-0.15, 0.15)
        top = r.uniform(0.7, 0.95)
        bend = r.uniform(-0.12, 0.12)
        t = np.clip((y - 0.2) / (top - 0.2), 0, 1)
        center = cx + bend * t ** 2
        half = 0.2 * (1 - t) ** 1.1 + 0.004
        mask |= (np.abs(x - center) < half) & (y > 0.15) & (y < top)
    return sdf_from_mask(mask, n * 0.03)

fl = np.zeros((512, 512))
for k in range(4):
    fl[(k // 2) * 256:(k // 2 + 1) * 256, (k % 2) * 256:(k % 2 + 1) * 256] = flame(k + 10)
save_gray(fl, 'flame_atlas.png')

# ---- swirl: three tapered spiral arms around a small core
n = 256
yy, xx = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
rad = np.sqrt(xx ** 2 + yy ** 2); ang = np.arctan2(yy, xx)
arms = 3
phase = (ang * arms / (2 * np.pi) - rad * 1.4) % 1.0
width = 0.22 * (1 - rad) + 0.02
swirl = ((np.abs(phase - 0.5) < width) & (rad < 0.95) & (rad > 0.08)) | (rad < 0.14)
save_gray(sdf_from_mask(swirl, n * 0.025), 'swirl_sdf.png')

# ---- droplet: tear drop pointing up
drop = big_mask(lambda d, N: (d.ellipse([N * 0.3, N * 0.45, N * 0.7, N * 0.85], fill=255),
                              d.polygon([(N * 0.31, N * 0.6), (N * 0.5, N * 0.08), (N * 0.69, N * 0.6)], fill=255)))
save_gray(sdf_from_mask(drop, 8), 'droplet_sdf.png')

# ---- lightning bolts: midpoint displacement polylines with branches, thick core
def bolt(seed, n=256):
    r = np.random.default_rng(seed)
    def subdivide(pts, disp, depth):
        if depth == 0:
            return pts
        out_pts = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            mid = (a + b) / 2
            d = b - a
            perp = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-9)
            out_pts += [mid + perp * r.normal(0, disp), b]
        return subdivide(np.array(out_pts), disp * 0.55, depth - 1)
    img = Image.new('L', (n * 4, n * 4), 0); d = ImageDraw.Draw(img)
    main = subdivide(np.array([[0.5, 0.02], [0.5, 0.98]]) * n * 4, n * 4 * 0.12, 6)
    d.line([tuple(p) for p in main], fill=255, width=int(n * 4 * 0.035), joint='curve')
    for _ in range(r.integers(2, 4)):
        i = r.integers(10, len(main) - 15)
        start = main[i]; dirv = np.array([r.choice([-1, 1]) * r.uniform(0.3, 0.6), r.uniform(0.2, 0.5)]) * n * 4
        br = subdivide(np.array([start, start + dirv * 0.6]), n * 4 * 0.05, 4)
        d.line([tuple(p) for p in br], fill=255, width=int(n * 4 * 0.018), joint='curve')
    m = np.array(img.resize((n, n), Image.LANCZOS)) > 100
    return sdf_from_mask(m, n * 0.03)

bl = np.zeros((512, 512))
for k in range(4):
    bl[(k // 2) * 256:(k // 2 + 1) * 256, (k % 2) * 256:(k % 2 + 1) * 256] = bolt(k + 40)
save_gray(bl, 'bolt_atlas.png')

# ---- frost noise: faceted (sharp cellular) tiling noise
m = 256; cells = 22
pts = rng.uniform(0, m, size=(cells, 2)); vals = rng.uniform(0.2, 1.0, cells)
gy, gx = np.mgrid[0:m, 0:m]
best = np.full((m, m), 1e9); val = np.zeros((m, m)); d2 = np.full((m, m), 1e9)
for oy in (-m, 0, m):
    for ox in (-m, 0, m):
        for (px, py), v in zip(pts, vals):
            d = np.sqrt((gx - px - ox) ** 2 + (gy - py - oy) ** 2)
            closer = d < best
            d2 = np.where(closer, best, np.minimum(d2, d)); val = np.where(closer, v, val); best = np.minimum(best, d)
edge = np.clip((d2 - best) / 6.0, 0, 1)
save_gray(val * (0.55 + 0.45 * edge), 'frost_noise.png')

# ---- ripple noise: stretched along X for flowing water bands
save_gray(tiling_noise(256, 1.5, 77, aspect=0.25), 'ripple_noise.png')

# ---- ramps (gradient maps): 0 = darkest / outer, 1 = hottest core
def ramp(stops, name, w=256):
    t = np.linspace(0, 1, w)
    rgb = np.stack([np.interp(t, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], -1)
    Image.fromarray(rgb[None].astype(np.uint8), 'RGB').save(f'{out}/{name}')
ramp([(0, (10, 40, 110)), (0.35, (25, 120, 220)), (0.65, (90, 210, 255)), (0.85, (200, 250, 255)), (1, (255, 255, 255))], 'water_ramp.png')
ramp([(0, (110, 15, 10)), (0.3, (220, 60, 15)), (0.6, (255, 150, 30)), (0.85, (255, 230, 120)), (1, (255, 255, 230))], 'fire_ramp.png')
ramp([(0, (8, 0, 20)), (0.35, (45, 10, 90)), (0.6, (130, 40, 220)), (0.85, (235, 110, 255)), (1, (255, 225, 255))], 'void_ramp.png')
ramp([(0, (40, 80, 150)), (0.35, (110, 180, 235)), (0.65, (190, 235, 255)), (0.9, (240, 252, 255)), (1, (255, 255, 255))], 'ice_ramp.png')
ramp([(0, (30, 20, 120)), (0.35, (70, 90, 255)), (0.6, (120, 200, 255)), (0.85, (230, 250, 255)), (1, (255, 255, 255))], 'electric_ramp.png')
ramp([(0, (40, 38, 46)), (0.45, (95, 92, 104)), (0.75, (150, 148, 158)), (1, (205, 203, 210))], 'smoke_ramp.png')
ramp([(0, (150, 90, 10)), (0.4, (255, 190, 40)), (0.75, (255, 240, 140)), (1, (255, 255, 240))], 'pickup_ramp.png')
print('ok')
