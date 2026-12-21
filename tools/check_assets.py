"""Checks this repo against docs/godot_3d_vfx_texture_guide.md.

- Every file and folder name is snake_case (Godot's recommendation),
  except well-known repo files and C# scripts.
- Textures under vfx/ and characters/ end with a usage suffix.
- Texture sizes are powers of two.

Standard library only, so it runs in CI without installs.
Usage: python3 tools/check_assets.py [root]
"""
import re
import struct
import sys
from pathlib import Path

SKIP_DIRS = {".git", ".godot", ".github", "source_art", "addons", "effects"}
ALLOWED_NAMES = {
    "README.md", "LICENSE", "CHANGELOG.md", "CONTRIBUTING.md", "SECURITY.md",
    ".gitignore", ".gitattributes", ".gdignore", "project.godot", "icon.svg",
}
SNAKE = re.compile(r"^[a-z0-9_]+(\.[a-z0-9_]+)*$")
TEXTURE_EXT = {".png", ".jpg", ".jpeg", ".tga", ".webp", ".exr", ".hdr"}
SUFFIX = re.compile(r"_(albedo|normal|orm|mask|emission|noise|ramp|sdf|atlas|flipbook_\d+x\d+)$")
TEXTURE_ROOTS = ("vfx", "characters")


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", head[16:24])


def power_of_two(n):
    return n > 0 and n & (n - 1) == 0


def main(root):
    root = Path(root).resolve()
    errors = []
    for path in sorted(root.rglob("*")):
        rel = path.relative_to(root)
        if any(part in SKIP_DIRS for part in rel.parts):
            continue
        name = path.name
        if name not in ALLOWED_NAMES and path.suffix != ".cs" and not SNAKE.match(name):
            errors.append(f"{rel}: use snake_case for file and folder names")
        if path.is_file() and path.suffix.lower() in TEXTURE_EXT and rel.parts[0] in TEXTURE_ROOTS:
            if not SUFFIX.search(path.stem):
                errors.append(f"{rel}: add a usage suffix (_albedo, _normal, _orm, _mask, _emission, _noise, _ramp, _sdf, _atlas, _flipbook_NxM)")
            size = png_size(path) if path.suffix.lower() == ".png" else None
            if size and not (power_of_two(size[0]) and power_of_two(size[1])):
                errors.append(f"{rel}: {size[0]}x{size[1]} is not a power of two")
    for line in errors:
        print("FAIL", line)
    print(f"{'FAIL' if errors else 'PASS'}: {len(errors)} problem(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]))
