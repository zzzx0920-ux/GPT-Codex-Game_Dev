#!/usr/bin/env python3
"""Build the original two 2x2 projectile mask atlases without dependencies.

Atlas row order is Water/Fire above Void/Ice. Each tile has a two-pixel
gutter. Encode linear data, not hue: R body, G highlight, B breakup, A coverage.
"""
import argparse
import math
from pathlib import Path
import struct
import zlib

TILE = 128
SIZE = TILE * 2
PAD = 2
PHASES = ("flight", "contact")
DEST = Path("vfx/shared/textures")
TAU = math.tau


def clamp(x):
    return min(1.0, max(0.0, x))


def smooth(lo, hi, x):
    a = clamp((x - lo) / (hi - lo))
    return a * a * (3.0 - 2.0 * a)


def hash01(x, y, salt):
    n = (x * 374761393 + y * 668265263 + salt * 1442695041) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535.0


def noise(u, v, freq, salt):
    """Value noise periodic across both tile edges."""
    x, y = u * freq, v * freq
    ix, iy = math.floor(x), math.floor(y)
    a, b = smooth(0, 1, x - ix), smooth(0, 1, y - iy)
    p = [hash01((ix + dx) % freq, (iy + dy) % freq, salt)
         for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1))]
    return (p[0] * (1 - a) + p[1] * a) * (1 - b) + (p[2] * (1 - a) + p[3] * a) * b


def flight(style, u, v, coarse, fine):
    a, b = TAU * u, TAU * v
    if style == 0:
        # A broad wave and a much thinner, offset foam ridge.
        wave = v + 0.095 * math.sin(2 * a) + 0.043 * math.sin(3 * a + b)
        main = 0.5 + 0.5 * math.cos(TAU * (2 * wave - u))
        r = 0.34 + 0.60 * main
        g = smooth(0.70, 0.98, 0.5 + 0.5 * math.cos(TAU * (2 * wave - u + 0.28)))
        alpha = 0.48 + 0.48 * main
    elif style == 1:
        # Unbalanced tongues: forked diagonal bands and a broken hot filament.
        phase = 3 * b - 2 * a + 0.53 * math.sin(3 * a + b)
        tongue = 0.5 + 0.5 * math.cos(phase + (coarse - 0.5) * 2.4)
        r = 0.27 + 0.67 * smooth(0.19, 0.92, tongue)
        g = smooth(0.62, 0.97, tongue) * (0.54 + fine * 0.44)
        alpha = 0.37 + 0.60 * tongue
    elif style == 2:
        # A single bright, migrating wave in a broad dark sleeve. The
        # thinner shoulder is deliberately offset from the main crest.
        center = 0.5 + 0.15 * math.sin(a) + 0.067 * math.sin(3 * a + 0.6)
        delta = abs(v - center)
        r = 0.12 + 0.84 * math.exp(-((delta / 0.128) ** 1.8))
        crest = math.exp(-((delta / 0.073) ** 1.8))
        shoulder = math.exp(-(((v - center + 0.105) / 0.057) ** 2.0))
        g = clamp(crest * (0.76 + 0.24 * fine) + shoulder * 0.25)
        alpha = clamp(0.06 + 0.90 * math.exp(-((delta / 0.183) ** 2.0)))
    else:
        # Two counter-wound filaments on a tapered tube. Both axes wrap.
        phase = b * 3 - a + 0.48 * math.sin(2 * a + b)
        ribbon = 0.5 + 0.5 * math.cos(phase + (coarse - 0.5) * 1.85)
        lace = 0.5 + 0.5 * math.cos(4 * b + 2 * a - 0.60 * math.cos(phase))
        r = 0.12 + 0.85 * smooth(0.19, 0.95, ribbon)
        g = max(ribbon ** 8, lace ** 12 * 0.72) * (0.72 + 0.28 * fine)
        alpha = clamp(0.10 + 0.68 * ribbon + 0.27 * g)
    return r, g, 0.17 + 0.83 * (coarse * 0.72 + fine * 0.28), alpha


def contact(style, u, v, coarse, fine):
    # R is the source contour, while moving the B threshold erodes it without
    # requiring an animated alpha texture.
    x, y = 2 * u - 1, 2 * v - 1
    radius, angle = math.hypot(x, y), math.atan2(y, x)
    rim = 0.66 + 0.07 * math.sin((3 + style * 2) * angle)
    band = 1.0 - smooth(0.018, 0.22, abs(radius - rim))
    if style == 0:
        lobes = 0.5 + 0.5 * math.cos(3 * angle + 0.75 * math.sin(5 * angle))
        r = band * (0.42 + 0.58 * lobes)
        g = band ** 2.7 * (0.39 + 0.61 * lobes)
    elif style == 1:
        tongues = smooth(0.24, 0.91, 0.5 + 0.5 * math.cos(7 * angle + 6 * radius))
        star = (1.0 - smooth(0.17, 0.93, radius)) * tongues
        r = max(band * 0.52, star)
        g = max(band ** 2.6 * 0.56, star ** 1.7)
    elif style == 2:
        spokes = smooth(0.67, 0.92, 0.5 + 0.5 * math.cos(8 * angle + radius))
        segments = smooth(0.16, 0.52, 0.5 + 0.5 * math.cos(5 * angle))
        r = max(band * segments, spokes * (1.0 - smooth(0.40, 1.0, radius)))
        g = band ** 2.4 * segments
    else:
        # Six blades with a fork at each tip, fractured by the erosion channel.
        crystal = abs(math.cos(3 * angle))
        fork = abs(math.cos(6 * angle + 0.35))
        ribs = smooth(0.78, 0.98, crystal) * (1 - smooth(0.45, 0.94, radius))
        frost = band * smooth(0.15, 0.95, fork)
        r = max(ribs, frost * 0.89)
        g = max(ribs ** 3, frost * 0.76)
    b = clamp(0.23 + 0.56 * coarse + 0.21 * fine + r * 0.22)
    return r, g, b, clamp(r * 0.75 + g * 0.20)


def chunk(tag, data):
    payload = tag + data
    return struct.pack(">I", len(data)) + payload + struct.pack(">I", zlib.crc32(payload))


def png_bytes(raw):
    # Filter 0 + deterministic row order. Encode raw 8-bit mask data without
    # an sRGB or gamma chunk.
    data = b"".join(b"\x00" + raw[i:i + SIZE * 4] for i in range(0, len(raw), SIZE * 4))
    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
            + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))


def make(phase):
    raw = bytearray(SIZE * SIZE * 4)
    for y in range(SIZE):
        for x in range(SIZE):
            style = x // TILE + 2 * (y // TILE)
            u = clamp((x % TILE - PAD) / (TILE - 1 - 2 * PAD))
            v = clamp((y % TILE - PAD) / (TILE - 1 - 2 * PAD))
            coarse = noise(u, v, 8, style + 29)
            fine = noise(u, v, 31, style + 59)
            values = (flight if phase == "flight" else contact)(style, u, v, coarse, fine)
            at = (y * SIZE + x) * 4
            raw[at:at+4] = bytes(int(clamp(c) * 255 + 0.5) for c in values)
    return png_bytes(raw)


def payload(png):
    """Read this generator's PNG rows without depending on zlib's encoding."""
    if png[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")
    at, compressed, header = 8, bytearray(), None
    while at + 12 <= len(png):
        count = struct.unpack_from(">I", png, at)[0]
        tag = png[at + 4:at + 8]
        data = png[at + 8:at + 8 + count]
        if tag == b"IHDR":
            header = data
        elif tag == b"IDAT":
            compressed.extend(data)
        elif tag == b"IEND":
            break
        at += 12 + count
    return header, zlib.decompress(compressed)


# Each stroke is (root x, root y, tip x, tip y, half width). These original
# strokes are biased backward, towards the caster, instead of mirrored.
SPLASH_STROKES = (
    (-0.64, -0.52, -0.94, 0.00, 0.19),
    (-0.51, -0.55, -0.76, 0.52, 0.20),
    (-0.34, -0.57, -0.55, 0.83, 0.22),
    (-0.19, -0.56, -0.19, 0.44, 0.21),
    (0.03, -0.54, 0.14, 0.60, 0.18),
    (0.26, -0.55, 0.54, 0.24, 0.17),
    (0.44, -0.58, 0.76, -0.05, 0.14),
)
SPLASH_DROPS = (
    (-0.75, 0.75, 0.040, 0.092), (-0.28, 0.82, 0.047, 0.106),
    (-0.89, 0.36, 0.042, 0.075), (0.02, 0.70, 0.031, 0.073),
    (0.40, 0.44, 0.045, 0.075), (0.65, 0.11, 0.035, 0.063),
)


def splash_sheet():
    raw = bytearray(SIZE * SIZE * 4)
    for iy in range(SIZE):
        y = 1.0 - 2.0 * iy / (SIZE - 1)
        for ix in range(SIZE):
            x = 2.0 * ix / (SIZE - 1) - 1.0
            # Curved trough keeps all seven spikes connected at the root.
            field = (1.0 - math.hypot((x + 0.08) / 0.79, (y + 0.56) / 0.21)) * 0.20
            for hx, hy, tx, ty, width in SPLASH_STROKES:
                dx, dy = tx - hx, ty - hy
                q = clamp(((x - hx) * dx + (y - hy) * dy) / (dx * dx + dy * dy))
                bow = -0.075 * math.sin(math.pi * q)
                profile = width * (1.0 - q) ** 0.64 + 0.009
                field = max(field, profile - math.hypot(x - (hx + dx * q + bow), y - (hy + dy * q)))
            for cx, cy, rx, ry in SPLASH_DROPS:
                field = max(field, (1.0 - math.hypot((x - cx + (y - cy) * 0.28) / rx, (y - cy) / ry)) * rx)
            u, v = (x + 1) * 0.5, (y + 1) * 0.5
            n = noise(u, v, 19, 17)
            body = smooth(-0.014, 0.11, field)
            rim = (1.0 - smooth(0.019, 0.080, abs(field - 0.021))) * (0.62 + 0.38 * n)
            breakup = clamp(0.28 + 0.38 * n + 0.43 * body - 0.17 * smooth(0.10, 0.92, y))
            alpha = smooth(-0.014, 0.018, field)
            at = (iy * SIZE + ix) * 4
            raw[at:at+4] = bytes(int(clamp(v) * 255 + 0.5) for v in (body, rim, breakup, alpha))
    return png_bytes(raw)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--check", action="store_true", help="fail if generated PNGs differ")
    args = parser.parse_args()
    out = args.root / DEST
    if not args.check:
        out.mkdir(parents=True, exist_ok=True)
    for phase in (*PHASES, "water_splash"):
        path = out / f"projectile_{phase}_mask.png"
        data = splash_sheet() if phase == "water_splash" else make(phase)
        if args.check and (not path.is_file() or payload(path.read_bytes()) != payload(data)):
            raise SystemExit(f"Out of date: {path}")
        if not args.check:
            path.write_bytes(data)
        print(f"{phase}: 256x256 RGBA, " + ("full directional sheet" if phase == "water_splash" else "4 usable tiles"))


if __name__ == "__main__":
    main()
