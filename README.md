# Godot VFX Toolkit

Reusable 3D VFX shaders, shared textures and **texture‑management standards for Godot 4** — with an automatic checker that keeps a project on those standards.

> Godot 4용 3D 이펙트 셰이더, 공용 텍스처, 그리고 텍스처 관리 기준을 모은 저장소입니다. 기준은 [가이드](docs/godot_3d_vfx_texture_guide.md)에 정리했고, `tools/check_assets.py`가 push마다 자동으로 검사합니다.

## What's inside

| Path | What it is |
|---|---|
| `vfx/shared/shaders/vfx_dissolve.gdshader` | Billboard fire/smoke/magic: channel‑packed mask, two scrolling noise layers, colour ramp, dissolve over particle lifetime |
| `vfx/shared/shaders/vfx_additive.gdshader` | Additive billboard for sparks, glows and flashes, tinted by particle colour |
| `vfx/shared/textures/` | Tileable noise, soft circle, spark shape, fire ramp — shared by every effect |
| `vfx/fire/fire.tscn` | Looping fire (`GPUParticles3D` + dissolve shader) |
| `vfx/hit_sparks/hit_sparks.tscn` | Burst of sparks with gravity and colour ramp |
| `demo/demo.tscn` | Main scene showing both effects |
| `docs/vfx_guidelines.md` | VFX production guidelines (Korean): purpose, timing, shape, colour, layers, budgets, checklist |
| `docs/2d_to_3d_vfx_tips.md` | Moving from 2D to 3D VFX in Godot 4 (Korean): billboards, mesh effects, soft particles, sorting, lighting |
| `docs/godot_3d_vfx_texture_guide.md` | Texture management guide (Korean): naming, folders, import settings, channel packing, particles, profiling |
| `tools/check_assets.py` | Checks snake_case names, texture usage suffixes and power‑of‑two sizes |

## Quick start

1. Install **Godot 4.4 or newer**.
2. Clone this repo, open Godot → **Import** → select `project.godot`.
3. Press **F5** to run the demo.

To use an effect in your own project, copy `vfx/shared/` and the effect's folder, keeping the same paths (or re‑link the resources after moving them inside Godot's FileSystem dock).

## Standards (short version)

- File and folder names: `snake_case` (Godot's own recommendation).
- Texture names end with a usage suffix: `_albedo`, `_normal`, `_orm`, `_mask`, `_emission`, `_noise`, `_ramp`, `_flipbook_8x8`.
- Sizes are powers of two. 3D textures import as **VRAM Compressed**; ramps and UI as **Lossless**.
- Only colour textures get `source_color` in shaders; masks, ORM and noise stay linear.
- Original art (`.psd`, `.kra`, `.blend`) lives in `source_art/`, which has a `.gdignore`.

Run the checker locally:

```bash
python3 tools/check_assets.py
```

Full details:
- [VFX guidelines](docs/vfx_guidelines.md)
- [2D → 3D VFX tips](docs/2d_to_3d_vfx_tips.md)
- [Texture management guide](docs/godot_3d_vfx_texture_guide.md)

## Roadmap

- Flipbook smoke with sub‑UV blending
- Ground decal shockwave and fresnel shield
- Mobile (Compatibility renderer) variants of each shader
- Import‑preset checker that reads `.import` files

## Contributing

Issues and pull requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Security reports: [SECURITY.md](SECURITY.md). Changes: [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE). The textures in `vfx/` are generated procedurally for this repo and are under the same license.
