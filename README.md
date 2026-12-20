# Godot VFX Toolkit

**Reusable stylized 3D effects for Godot 4 games.** Copy the scenes and shared shaders into your own project to add impacts, slashes and readable area warnings without building every effect from scratch. Each effect is editable in Godot. The repository also includes example scenes and a Python checker for asset naming and texture conventions.

## Latest update: Water contact timing and Void refraction (Dec 16, 2026)

![Rendered Godot footage comparing Water, Fire, and Void in flight and on impact](https://raw.githubusercontent.com/zzzx0920-ux/GPT-Codex-Game_Dev/c11b6cac9ec68934af6e0f179b155a68bf7cfd60/docs/images/projectile_elements_preview.gif)

*Rendered in Godot 4.8 Compatibility mode, one effect at a time like the gallery below. Water's white flash is followed by a directional splash. Void uses a dark flare and refracts opaque pixels behind the hit. Fire is unchanged.*

| Style | Flight and impact |
| --- | --- |
| **Water** | A white contact flash first; the original directional sheet starts 65 ms later. |
| **Fire** | A hot, stretched core and rising embers; a brief expanding shock ring on contact. |
| **Void** | A dark core with a bright wave ribbon; on hit, a dark flare and local refraction. |

**Run the latest preview:** This scene is on the [projectile study branch](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/pull/18), not on `main` yet. Clone it with `git clone --branch vfx/projectile-layer-study https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev.git`. Import its `project.godot` in Godot 4, open [`demo/projectile_layers.tscn`](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/blob/c11b6cac9ec68934af6e0f179b155a68bf7cfd60/demo/projectile_layers.tscn), and press **F6**. For the main toolkit gallery instead, open [`demo/gallery.tscn`](demo/gallery.tscn) and press **F6**.

| Keys | Action |
| --- | --- |
| **4 / 5 / 6** | Select Water / Fire / Void |
| **1 / 2 / 3** | Toggle the projectile head / trail / hit |
| **J / I** | Freeze at +35 ms / +125 ms after contact |
| **D** | Toggle Void refraction |
| **T** | Compare the generated masks with flat data |
| **P / Space** | Toggle pause / rewind to the start |

**What changed:** The new [directional splash mask](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/blob/c11b6cac9ec68934af6e0f179b155a68bf7cfd60/vfx/shared/textures/projectile_water_splash_mask.png) controls the silhouette and breakup of the sheet. Void's ribbon uses independently scrolling detail; it no longer uses the shared tube shape. Start with the [texture generator](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/blob/c11b6cac9ec68934af6e0f179b155a68bf7cfd60/tools/generate_projectile_masks.py) and the [Godot shader](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/blob/c11b6cac9ec68934af6e0f179b155a68bf7cfd60/vfx/shared/shaders/vfx_projectile_atlas.gdshader). No vendor texture files are distributed. The target is a demonstration marker, not a physics collider. [Implementation notes](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/blob/c11b6cac9ec68934af6e0f179b155a68bf7cfd60/docs/projectile_layers.md)

[Compare the matched impact frames](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/blob/c11b6cac9ec68934af6e0f179b155a68bf7cfd60/docs/images/projectile_impact_phase_comparison.png): initial vs. later Water impact, and Void refraction off vs. on.

## Main toolkit gallery

![Each effect shown one at a time in the gallery scene](docs/images/gallery.gif)

*Recorded from `demo/gallery.tscn` with Godot 4.4.1 Movie Maker (Compatibility renderer): one effect at a time, with its name.*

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
| 1 | Fire | looping | rising toon spheres that swell, shrink and burn away from the top |
| 2 | Hit impact | one‑shot, 0.7 s | flash sphere → shockwave torus → velocity‑aligned cone spikes → debris cubes |
| 3 | Sword slash | one‑shot, 0.35 s | open cylinder band; bright head sweeps, tail thins out |
| 4 | Ground blast | telegraph 0.8 s + impact | ground ring at the exact hit radius fills up, then flash column, shockwave and spikes land on the ring |
| 5 | Ground blast (ally) | same as 4 | `team_color` switched to blue |

Open `demo/gallery.tscn` and press **F6** to watch them one by one; `demo/demo.tscn` (F5) plays them all together with an orbiting camera.

The samples use stylized geometry and shaders rather than relying only on flat sprites. See the [texture management guide](docs/godot_3d_vfx_texture_guide.md) for asset conventions; `tools/check_assets.py` validates them on pushes.

## What's inside

| Path | What it is |
|---|---|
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
- **Planned:** validate import presets and prepare the first tagged preview. No published release is required to try the demo from source.

## Contributing

Issues and pull requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Security reports: [SECURITY.md](SECURITY.md). Changes: [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE). The noise texture is generated procedurally for this repo; meshes are Godot primitives. Everything is under the same license.
