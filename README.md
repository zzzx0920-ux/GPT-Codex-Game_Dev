# Godot VFX Toolkit

**Reusable stylized 3D effects for Godot 4 games.** Copy the scenes and shared shaders into your own project to add impacts, slashes and readable area warnings without building every effect from scratch. Each effect is editable in Godot. The repository also includes example scenes and a Python checker for asset naming and texture conventions.

## New: 16 element presets

![Water, Fire, Void and Ice cast, flight and hit, then the four extras, at half speed](docs/images/element_presets.gif)

Water, Fire, Void and Ice each have a **cast**, **flight** and **hit** scene, plus four extras: electric slash, explosion, smoke burst and item pickup. All sixteen are generated from the same templates, and every texture is drawn procedurally.

```gdscript
ElementVfx.launch(ElementVfx.Element.FIRE, get_tree().current_scene, from, to)
```

Open `demo/element_showcase.tscn` and press **F6**. API, build notes and the regeneration commands: [docs/element_presets.md](docs/element_presets.md). Open-source projects worth studying alongside this toolkit: [docs/references.md](docs/references.md).

## Main toolkit gallery

![Each effect shown one at a time in the gallery scene](docs/images/gallery.gif)

*Recorded from `demo/gallery.tscn` in Godot 4.4.1 (Compatibility renderer): one effect at a time, with its name.*

## Finished third-party effects

Finished effects are used as published instead of being rebuilt here (see `docs/vfx_guidelines.md`, "finished first"):

| Effect | Source | License | Where |
| --- | --- | --- | --- |
| Hit spark, sword slash, pickup sparkle | [REEBOO Stylized VFX Free Sample](https://github.com/REEBO0/reeboo-stylized-vfx-free) | MIT | `addons/reeboo_vfx/` (unchanged, license inside) |
| Looping stylized fire | [GDQuest Godot Shaders](https://github.com/gdquest-demos/godot-shaders) "Stylized fire" | MIT (code) | `vfx/fire/fire.tscn`, `vfx/shared/shaders/third_party/` |

![REEBOO hit spark, slash and pickup sparkle in this project](docs/images/reeboo_effects.png)

They also play in `demo/gallery.tscn` (items 6–8). REEBOO's effects look best with Glow on in a `WorldEnvironment` (Forward+ or Mobile).

## Textures

Textures carry gradients (distance fields, erosion order, normals) and colour comes from ramps — see [docs/texture_production.md](docs/texture_production.md) and `tools/texture_lab.py`.

![Before / after](docs/images/texture_before_after.png)

## Combo: 5 attacks

![One character, five attacks: slash, reverse slash, rising slash, thrust, ground slam](docs/images/combo.gif)

Slash, rising slash (inherits the slash), thrust and ground slam — all built the same way. Breakdown: [docs/attack_breakdown.md](docs/attack_breakdown.md). Demo: `demo/combo_showcase.tscn`.

## Sword slash

![Slash attached to a character, forward and reverse swings](docs/images/slash.gif)

Built the way the analysed games build theirs — breakdown: [docs/slash_breakdown.md](docs/slash_breakdown.md). Demo: `demo/slash_showcase.tscn`.

## Effects at a glance

![Every effect, stage by stage](docs/images/effects_overview.png)

| # | Effect | Type | Built from |
| --- | --- | --- | --- |
| 1 | Fire | looping | GDQuest's finished "Stylized fire" (MinionsArt-style alpha erosion with world-space noise), used as published; MIT code, CC0 mask |
| 2 | Hit impact | one‑shot, 0.7 s | flash sphere → shockwave torus → velocity‑aligned cone spikes → debris cubes |
| 3 | Sword slash | one‑shot, 0.35 s | open cylinder band; bright head sweeps, tail thins out |
| 4 | Ground blast | telegraph 0.8 s + impact | ground ring at the exact hit radius fills up, then flash column, shockwave and spikes land on the ring |
| 5 | Ground blast (ally) | same as 4 | `team_color` switched to blue |

Open `demo/gallery.tscn` and press **F6** to watch them one by one; `demo/demo.tscn` (F5) plays them all together with an orbiting camera.

The samples use stylized geometry and shaders rather than relying only on flat sprites. See the [texture management guide](docs/godot_3d_vfx_texture_guide.md) for asset conventions; `tools/check_assets.py` validates them on pushes.

## What's inside

| Path | What it is |
|---|---|
| `vfx/shared/shaders/third_party/` | GDQuest's stylized fire shader, unchanged (MIT, license included) |
| `vfx/shared/shaders/vfx_toon_mesh.gdshader` | Toon shader for VFX meshes: 3 flat light bands, hard rim, noise dissolve with a burn edge over particle age, optional vertex wobble |
| `vfx/shared/shaders/vfx_slash_mask.gdshader` | Slash: slides a hand-painted-style mask (R shape, G core, B noise) along an arc mesh with VFX UVs; fast-start sweep, eroding tail |
| `vfx/shared/shaders/vfx_toon_smoke.gdshader` | Cartoon smoke cards: normal-mapped puff atlas lit in 3 tones, SDF outline, erosion map |
| `tools/texture_lab.py` | Makes the textures: toon smoke atlas, slash SDF mask, flare/spark SDFs, cell noise, colour ramps |
| `vfx/shared/shaders/vfx_card.gdshader` | Cards for small layers: camera-facing or velocity-stretched, hard-cut mask, hot core |
| `vfx/vfx_effect.gd` | Timeline-driven effect root (AnimationPlayer): per-layer start times, light curves, `finished`, auto-free or replay |
| `vfx/shared/textures/perlin_noise.png` | Tileable noise shared by every effect (dissolve, wobble) |
| `vfx/fire/fire.tscn` | Looping toon fire: rising low‑poly spheres that swell, shrink and burn away |
| `vfx/hit_impact/hit_impact.tscn` | Hit: flash sphere, expanding shockwave torus, velocity‑aligned cone spikes, tumbling debris cubes |
| `vfx/slash/` | **Sword slash built like shipped games**: UV arc mesh (`slash_arc_mesh.gd`), slash mask, echo arc, spark/ember/flash cards, light flash, one AnimationPlayer timeline — see [breakdown](docs/slash_breakdown.md) |
| `vfx/slash/slash_rising.tscn` | Rising slash: inherits the slash scene, only the pivot rotation changes |
| `vfx/thrust/` | Thrust: twisted cone mesh (`thrust_cone_mesh.gd`) with the slash mask, speed-line cards, tip flash, sparks, light |
| `vfx/slam/` | Ground slam: flash, double shockwave ring, glowing cracks, toon dust puffs, tumbling debris, light |
| `vfx/ground_blast/` | MOBA‑style area ability: ground telegraph (exact hit radius, fill = time to impact, team colour) → flash column, shockwave, spikes |
| `vfx/shared/shaders/vfx_toon_telegraph.gdshader` | Ground telegraph shader: crisp radius ring, growing fill with bright leading edge, dark secondary area |
| `vfx/elements/element_vfx.gd` | `ElementVfx.cast / launch / attach_flight / hit` for the 16 element presets in `vfx/elements` and `vfx/extras` |
| `tools/build_element_presets.py` | Writes every element preset scene from one spec table; `tools/element_textures.py` draws their textures |
| `demo/element_showcase.tscn` | A caster plays cast → flight → hit for each element, then the extras (F6) |
| `vfx/vfx_spawner.gd` | `VfxSpawner.spawn(scene, parent, position)` — one line to play an effect; one-shot effects free themselves |
| `demo/combo_showcase.tscn` | One character plays a 5-hit combo; slam shakes the camera |
| `demo/slash_showcase.tscn` | Slash attached to a stand-in character, replayed every swing, forward/reverse |
| `demo/gallery.tscn` | Gallery: each effect alone, centred, with its name (F6) |
| `demo/demo.tscn` | Main scene: looping fire; hit, slash and ground blast (enemy red / ally blue) spawned every second; orbiting camera |
| `docs/moba_vfx_principles.md` | MOBA VFX principles from Riot Games' public style guide and dev blogs, and how this repo applies them (Korean) |
| `docs/case_studies.md` | What we learned from other Godot VFX repos and what was adopted (Korean) |
| `docs/vfx_guidelines.md` | VFX production guidelines (Korean): purpose, timing, shape, colour, layers, budgets, checklist |
| `docs/2d_to_3d_vfx_tips.md` | Moving from 2D to 3D VFX in Godot 4 (Korean): billboards, mesh effects, soft particles, sorting, lighting |
| `docs/godot_3d_vfx_texture_guide.md` | Texture management guide (Korean): naming, folders, import settings, channel packing, particles, profiling |
| `tools/check_assets.py` | Checks snake_case names, texture usage suffixes and power‑of‑two sizes |
| `.github/workflows/godot_smoke_test.yml` | CI: downloads Godot 4.4.1 (checksum verified), imports the project and runs the demo; fails on any engine or script error |

## Quick start

1. Install [Godot 4.4.1](https://godotengine.org/download/archive/4.4.1-stable/) to match the version pinned in CI.
2. Clone this repository and import `project.godot` in the Godot project manager.
3. Press **F5** for the main demo. Open `demo/gallery.tscn` and press **F6** to inspect one effect at a time.

**In your own game:** Copy the entire `vfx/` folder to `res://vfx/`, including its shared shaders and textures. Once Godot imports it, either instance a scene in the editor or play a one-shot hit effect from a Node3D script. Call it only when your own game logic confirms a hit:

```gdscript
const HIT_EFFECT := preload("res://vfx/hit_impact/hit_impact.tscn")

func show_hit(world_position: Vector3) -> void:
    VfxSpawner.spawn(HIT_EFFECT, get_tree().current_scene, world_position)
```

The toolkit supplies visuals, not hit detection or damage. Keep gameplay logic separate from the cue so visuals cannot award damage twice.

### Verify changes

Run the asset checker from the repository root. With Godot on your PATH, run the same import and headless demo commands used in CI (replace `godot` with your executable name if needed):

```bash
python3 tools/check_assets.py
godot --headless --path . --import
godot --headless --path . --quit-after 120
```

The screenshot and GIF gallery was captured in Compatibility. The headless smoke test checks startup errors, not visual correctness or renderer parity. Run the changed effect in the editor and record the renderer and Godot version when reporting differences.

## Standards (short version)

- File and folder names: `snake_case` (Godot's own recommendation).
- Texture names end with a usage suffix: `_albedo`, `_normal`, `_orm`, `_mask`, `_emission`, `_noise`, `_ramp`, `_sdf`, `_atlas`, `_flipbook_8x8`.
- Sizes are powers of two. 3D textures import as **VRAM Compressed**; ramps and UI as **Lossless**.
- Only colour textures get `source_color` in shaders; masks, ORM and noise stay linear.
- Original art (`.psd`, `.kra`, `.blend`) lives in `source_art/`, which has a `.gdignore`.

Run the checker locally:

```bash
python3 tools/check_assets.py
```

| Hit impact | Slash |
| --- | --- |
| ![Hit impact](docs/images/hit_impact_preview.png) | ![Slash](docs/images/slash_preview.png) |

Ground blast — telegraph fills up, then the impact lands exactly on the ring:

![Ground blast](docs/images/ground_blast_preview.png)

Full details:
- [Texture production](docs/texture_production.md)
- [Attack breakdown](docs/attack_breakdown.md)
- [Slash breakdown](docs/slash_breakdown.md)
- [MOBA VFX principles](docs/moba_vfx_principles.md)
- [VFX guidelines](docs/vfx_guidelines.md)
- [2D → 3D VFX tips](docs/2d_to_3d_vfx_tips.md)
- [Texture management guide](docs/godot_3d_vfx_texture_guide.md)

## Roadmap

- **Open work:** follow the [issue tracker](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/issues) for smoke, shields, and mobile/web checks.
- **In review:** [Tidal Breaker water study (#15)](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/pull/15) is a separate draft, not part of `main`.
- **Done in 0.2.0:** 16 element presets with a one-line API.
- **Planned:** validate import presets, check the presets on Mobile/Web renderers, and publish tagged releases. No published release is required to try the demo from source.

## Contributing

Issues and pull requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Security reports: [SECURITY.md](SECURITY.md). Changes: [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE). Exceptions: the looping fire shader is GDQuest's (MIT, `vfx/shared/shaders/third_party/`); CC0 textures in `vfx/shared/textures/cc0_kenney` and the originals in `source_art/` (Kenney's Particle Pack, Raffaele Picca's Godot particle textures) from which `tools/cc0_textures.py` derives the lightning, impact-streak and orb textures. See `source_art/README.md`.
