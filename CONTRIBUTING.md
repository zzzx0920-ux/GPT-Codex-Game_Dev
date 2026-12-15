# Contributing

Thanks for helping! / 기여해 주셔서 감사합니다.

1. Open an issue first for anything bigger than a small fix.
2. Follow the standards in [docs/godot_3d_vfx_texture_guide.md](docs/godot_3d_vfx_texture_guide.md):
   snake_case names, texture usage suffixes, power‑of‑two sizes.
3. New effect = one folder under `vfx/` with its `.tscn` and only the textures it alone uses.
   Reuse `vfx/shared/` whenever you can.
4. Before sending a PR, run the demo in Godot 4.4+ and:
   ```bash
   python3 tools/check_assets.py
   ```
5. Do not commit `.godot/` (import cache). Do commit `*.import` files.
6. Only add textures you made or that are CC0 / compatible with MIT; say where they came from in the PR.

For a VFX change, include the affected scene, exact Godot version and renderer,
the commands you ran, and a short before/after capture at the same camera
angle where useful. Say explicitly which targets you did not test. For a bug
report, include steps starting from a clean import and the first error line.
