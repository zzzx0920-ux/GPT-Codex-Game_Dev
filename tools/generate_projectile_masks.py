#!/usr/bin/env python3
"""Build the original two 2x2 projectile mask atlases without dependencies.

Atlas row order is Water/Fire above Void/unused. Each tile has a two-pixel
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
    else:
        # Oblique, segmented energy facets rather than a softer recolor.
        slash = 0.5 + 0.5 * math.cos(4 * b + 3 * a)
        notch = smooth(0.25, 0.67, 0.5 + 0.5 * math.sin(2 * a - b))
        r = 0.21 + 0.74 * smooth(0.23, 0.70, slash) * notch
        g = smooth(0.83, 0.98, slash) * notch
        alpha = 0.40 + 0.58 * slash * notch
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
    else:
        spokes = smooth(0.67, 0.92, 0.5 + 0.5 * math.cos(8 * angle + radius))
        segments = smooth(0.16, 0.52, 0.5 + 0.5 * math.cos(5 * angle))
        r = max(band * segments, spokes * (1.0 - smooth(0.40, 1.0, radius)))
        g = band ** 2.4 * segments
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
            if style == 3:
                continue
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--check", action="store_true", help="fail if generated PNGs differ")
    args = parser.parse_args()
    out = args.root / DEST
    if not args.check:
        out.mkdir(parents=True, exist_ok=True)
    for phase in PHASES:
        path = out / f"projectile_{phase}_mask.png"
        data = make(phase)
        if args.check and (not path.is_file() or payload(path.read_bytes()) != payload(data)):
            raise SystemExit(f"Out of date: {path}")
        if not args.check:
            path.write_bytes(data)
        print(f"{phase}: 256x256 RGBA, 3 usable tiles")


if __name__ == "__main__":
    main()
