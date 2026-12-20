"""Element textures for the cast / flight / hit presets, made in code (MIT, no outside art).

All shape textures are distance fields with an interior gradient (0.5 = edge, rising to
1.0 at the thickest point), so the shaders cut shape + outline + erosion + hot core from
one channel. Colour always comes from a ramp.

  flame_atlas.png      2x2 hand-drawn-style flame tongues (SDF), for fire cards
  swirl_sdf.png        three-arm spiral, for void / cast swirls
  droplet_sdf.png      tear drop pointing up (+Y = travel direction), for water splashes
  bolt_atlas.png       2x2 jagged lightning bolts (SDF), for the electric slash
  burst_sdf.png        uneven 12-spike comic starburst, for hit glints
  flame_shape_mask.png RGB-packed flame for vfx_flame: R shape gradient, G distortion weight, B erosion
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


def shape_gradient(mask, spread, power=0.7, detail=None, detail_amount=0.0):
    """0.5 at the edge like an SDF, but the inside keeps rising to 1.0 at the thickest
    point instead of saturating after `spread` pixels. Cut = size, core_cut = hot core,
    erosion eats from the rim inward. `detail` (0..1 noise) breaks the interior up."""
    inside = ndimage.distance_transform_edt(mask)
    outside = ndimage.distance_transform_edt(~mask)
    inner = (inside / max(inside.max(), 1e-6)) ** power
    if detail is not None:
        inner = np.clip(inner - detail_amount * (1 - detail) * (1 - inner) * 2.0, 0, 1)
    return np.where(mask, 0.5 + 0.5 * inner, np.clip(0.5 - outside / (2.0 * spread), 0, 0.5))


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
    noise = tiling_noise(n, 1.6, seed + 300)
    g = shape_gradient(mask, n * 0.03, power=0.6, detail=noise, detail_amount=0.35)
    # Hotter low and in the middle, cooler at the tips: tips erode first, base stays.
    heat = np.clip(1.15 - y * 0.55, 0, 1)
    return np.where(mask, 0.5 + (g - 0.5) * heat, g)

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
save_gray(shape_gradient(swirl, n * 0.025, power=0.8), 'swirl_sdf.png')

# ---- droplet: tear drop pointing up
drop = big_mask(lambda d, N: (d.ellipse([N * 0.3, N * 0.45, N * 0.7, N * 0.85], fill=255),
                              d.polygon([(N * 0.31, N * 0.6), (N * 0.5, N * 0.08), (N * 0.69, N * 0.6)], fill=255)))
save_gray(shape_gradient(drop, 8, power=0.6), 'droplet_sdf.png')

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
    return shape_gradient(m, n * 0.03, power=0.5)

bl = np.zeros((512, 512))
for k in range(4):
    bl[(k // 2) * 256:(k // 2 + 1) * 256, (k % 2) * 256:(k % 2 + 1) * 256] = bolt(k + 40)
save_gray(bl, 'bolt_atlas.png')

# ---- flame shape mask (256x512, channel-packed) for vfx_flame.gdshader, the RiME-style fire:
#   R = flame silhouette with an interior gradient (hot low and centred, 0.5 = edge)
#   G = how much the panning noise may push the UVs (0 at the base -> 1 at the tip)
#   B = tiling erosion noise (where holes open first)
W, H = 256, 512
fy, fx = (np.mgrid[0:H, 0:W] + 0.5)
u = fx / W; v = 1 - fy / H                          # v: 0 bottom, 1 top
mask = ((u - 0.5) / 0.3) ** 2 + ((v - 0.2) / 0.17) ** 2 < 1        # round base
body_half = 0.29 * np.clip(1 - (v - 0.2) / 0.72, 0, 1) ** 1.35      # tapering tongue
mask |= (np.abs(u - 0.5 - 0.05 * np.sin(v * 7.0) * v) < body_half) & (v > 0.15)
for cx, top, w in [(0.33, 0.62, 0.11), (0.67, 0.7, 0.1)]:              # two side licks
    t = np.clip((v - 0.18) / (top - 0.18), 0, 1)
    mask |= (np.abs(u - (cx + (0.5 - cx) * 0.35 * t ** 2)) < w * (1 - t) ** 1.2 + 0.002) & (v > 0.16) & (v < top)
shape = shape_gradient(mask, 10, power=0.55)
heat = np.clip(1.2 - v * 0.7 - np.abs(u - 0.5) * 0.6, 0, 1)
shape = np.where(mask, 0.5 + (shape - 0.5) * heat, shape)
distort_w = np.clip((v - 0.12) / 0.8, 0, 1) ** 1.4
erosion = tiling_noise(256, 1.4, 515)
erosion = np.tile(erosion, (2, 1))
rgb = np.stack([shape, distort_w, erosion], -1)
Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGB').save(f'{out}/flame_shape_mask.png')

# ---- impact burst: uneven comic starburst (12 spikes, alternating long/short), for hit glints
n = 256
yy, xx = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
rad = np.sqrt(xx ** 2 + yy ** 2); ang = np.arctan2(yy, xx)
spikes = 12
lengths = np.where(np.arange(spikes) % 2 == 0, 0.95, 0.62) * np.random.default_rng(91).uniform(0.85, 1.0, spikes)
k = (ang / (2 * np.pi) * spikes) % spikes
i0 = np.floor(k).astype(int) % spikes; f = k - np.floor(k)
tri = 1 - np.abs(f - 0.5) * 2                     # 0 between spikes, 1 at the spike
reach = 0.3 + (lengths[i0] - 0.3) * tri ** 2.2
burst = rad < reach
save_gray(shape_gradient(burst, 6, power=0.55), 'burst_sdf.png')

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
