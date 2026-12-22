# Godot VFX Toolkit - free stylized 3D effects and shaders for Godot 4

[![Godot smoke test](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/actions/workflows/godot_smoke_test.yml/badge.svg?branch=main)](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/actions/workflows/godot_smoke_test.yml)
[![Asset standards](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/actions/workflows/check_assets.yml/badge.svg?branch=main)](https://github.com/zzzx0920-ux/GPT-Codex-Game_Dev/actions/workflows/check_assets.yml)
![Godot 4.4+](https://img.shields.io/badge/Godot-4.4%2B-478cbf?logo=godotengine&logoColor=white)
[![MIT license](https://img.shields.io/badge/license-MIT-green)](LICENSE)

**Reusable stylized 3D visual effects (VFX) for Godot Engine 4 games**: sword slashes, hit impacts, explosions, fire, smoke, magic projectiles and toon shaders, written in GDScript and Godot shaders. Copy the scenes and shared shaders into your own project to add impacts, slashes and readable area warnings without building every effect from scratch. Each effect is editable in Godot. The repository also includes example scenes and a Python checker for asset naming and texture conventions.

**한국어:** Godot 4용 무료 스타일라이즈드 3D 이펙트 모음입니다. 검기, 타격, 폭발, 불, 연기, 속성 마법(물·불·얼음·공허)과 툰 셰이더를 씬 단위로 복사해 쓸 수 있습니다. 제작 지침: [VFX 가이드라인](docs/vfx_guidelines.md) · [텍스처 제작](docs/texture_production.md) · [2D에서 3D로](docs/2d_to_3d_vfx_tips.md)

## Find an effect

| Looking for | Scene | Made by |
| --- | --- | --- |
| Sword slash, rising slash | `vfx/slash/slash.tscn`, `vfx/slash/slash_rising.tscn` | gennai EDGEFLUX |
| Weapon trail | `addons/edgeflux_fx/presets/3d/trail_steel.tscn` | gennai EDGEFLUX |
| Hit impact, hit spark | `vfx/hit_impact/hit_impact.tscn` | gennai EDGEFLUX |
| Explosion | `vfx/extras/explosion.tscn` | gennai PYROLUX |
| Shockwave, EMP pulse | `addons/blastlux_fx/presets/3d/`, `addons/arcflux_fx/presets/3d/` | gennai BLASTLUX, ARCFLUX |
| Fire, campfire, torch | `vfx/fire/fire.tscn`, `addons/pyrolux_fx/presets/3d/` | gennai PYROLUX |
| Smoke | `vfx/extras/smoke_burst.tscn` | gennai PYROLUX |
| Magic projectiles: water, fire, void, ice | `ElementVfx.launch()`, `vfx/elements/` | gennai UNDALUX, PYROLUX, GLYPHLUX, GLACILUX |
| Lightning bolt, laser, electric slash | `vfx/elements/lightning/`, `addons/arcflux_fx/presets/3d/`, `vfx/extras/electric_slash.tscn` | gennai ARCFLUX |
| Item pickup, loot sparkle | `vfx/extras/item_pickup.tscn` | REEBOO |
| Ground slam, ground crack | `vfx/slam/slam.tscn`, `addons/terralux_fx/presets/3d/` | gennai BLASTLUX, TERRALUX |
| Area-of-effect telegraph | `vfx/ground_blast/ground_blast.tscn` | Dezimos, gennai ARCFLUX |
| Rune circle, portal, loot beam, lightning strike | `StylizedVfx.play()`, `vfx/stylized/` | seloc0des, Emberset |
| Textured slash, parry sparks | `StylizedVfx.play()`, `addons/xsxb_slash/` | XSXB-Slash |
| Fire slash, claw, muzzle flash, dark orb, fire ring, ball lightning | `StylizedVfx.play()`, `addons/binbun_vfx*/` | Binbun, Priyansh Singh |
| Attack warning on the ground: circle, ring, cone, line, cross | `GroundWarning.warn()`, `vfx/telegraph/` | Dezimos |
| Painted laser, impact and beam flipbooks | `StylizedVfx.play()`, `effects/anvilfx-starter/` | AnvilFX |
| Thrust, sword wave, ice spikes, shield, level up, loot tiers, bullet hits, dust, rain, fireworks | `StylizedVfx.play()` | Binbun, Frost Lance, nojoule, seloc0des, gennai, Didi |
| Dissolve a mesh to ash | `StylizedVfx.dissolve()` | gennai CINELUX |
| Thrust (handmade) | `vfx/thrust/thrust.tscn` | this repository |
| Toon and dissolve shaders | `vfx/shared/shaders/` | this repository |

Setup: [Quick start](#quick-start). Third-party effects are MIT or CC0, except the two Rigmatik slashes (CC BY 4.0, credit required): [sources](#finished-third-party-effects).

## Attacks on an enemy

![A knight fights skeletons: sword trails, bolts, status effects, dash, ground slam, parry, blink, chain lightning, meteor and heal](docs/images/battle.gif)

Open `demo/battle.tscn` and press F6. An attack is one call, from the attacker to the reaction of the enemy:

```gdscript
AttackVfx.strike("fire_slash", get_tree().current_scene, global_position, enemy.global_position,
		func(point: Vector3, direction: Vector3) -> void: HitReaction.play(enemy, direction, 25))
```

17 attacks, a trail that follows the real weapon (`WeaponTrail`), poison, burn, frost and curse (`StatusVfx`), afterimages and blink (`BodyEcho`), with timing and limits: [docs/combat_effects.md](docs/combat_effects.md).

## Stylized effects with textures, position and direction

![Each effect at three points and in three directions, with its textures](docs/images/stylized_effects.gif)

![Fire slash, claw, muzzle flashes, fire, dark and lightning effects, and ground warnings](docs/images/stylized_effects_2.gif)

![Sword wave, thrust, ice spikes, level up, loot tiers, bullet hits, dust, fireworks, rain, fireflies, dissolve and shield](docs/images/stylized_effects_3.gif)

```gdscript
StylizedVfx.play("slash_steel", self, hand.global_position, -global_basis.z)   # name, parent, position, direction
StylizedVfx.shoot(get_tree().current_scene, muzzle.global_position, target_point, _on_hit)
GroundWarning.warn(self, "cone", global_position, -global_basis.z, 6.0, 1.2, _on_hit)  # shape, reach, seconds until the hit
StylizedVfx.beam(get_tree().current_scene, tool.global_position, target_point) # held until stop()
StylizedVfx.textures("explosion")                                              # the image files behind it
```

69 finished effects: impacts, ground slam, meteor, ice burst, summoning circle, charge, heal, buff, coins, slashes, thrust, sword wave, ice spikes, shield, level up, loot tiers, bullet hits, rain, claw, muzzle flashes, fire, dark and lightning magic, explosion, fire impact, rune circle, lightning strike, portal, loot beam, campfire, parry sparks, and painted laser, impact, ping and beam flipbooks. Open `demo/stylized_showcase.tscn` and press **F6**. List and sources: [docs/stylized_effects.md](docs/stylized_effects.md).

## Element magic in one line

![Water, Fire, Void, Ice and Lightning: cast, flight and hit, then the extras](docs/images/element_presets.gif)

```gdscript
var shot := ElementVfx.launch(ElementVfx.Element.ICE, get_tree().current_scene, from, to)
shot.arrived.connect(func(point: Vector3) -> void: apply_damage(point))
```

Five elements, each with a cast, a projectile and a hit. Open `demo/element_showcase.tscn` and press **F6**. API: [docs/element_presets.md](docs/element_presets.md).

## Gallery

![Each effect shown one at a time in the gallery scene](docs/images/gallery.gif)

*Recorded from `demo/gallery.tscn` in Godot 4.4.1 (Compatibility renderer): one effect at a time, with its name.*

## Finished third-party effects

The effects are finished assets used as published. This repository adds the scenes that combine, place and size them, the one-line API and the checks. Which reference guided each choice, with exact sources and commits: [docs/effect_references.md](docs/effect_references.md) (Korean).

| Source | License | Where |
| --- | --- | --- |
| [gennai Free Godot 4 VFX](https://github.com/kai777123/godot-4-free-vfx), plus the separate [fireball](https://github.com/kai777123/godot-4-free-fireball-vfx), [smoke](https://github.com/kai777123/godot-4-free-smoke-vfx) and [shockwave](https://github.com/kai777123/godot-4-free-shockwave-vfx) samples | MIT | The nine folders in `addons/` ending in `lux_fx` or `flux_fx` (license inside each) |
| [REEBOO Stylized VFX Free Sample](https://github.com/REEBO0/reeboo-stylized-vfx-free) | MIT | `addons/reeboo_vfx/` |
| [AnvilFX starter](https://github.com/P51moustache/anvilfx), [Emberset Lite](https://github.com/jv18creator/emberset-lite), seloc0des [Explosion](https://github.com/seloc0des/godot-explosion-vfx-lite), [Elemental Impact](https://github.com/seloc0des/godot-elemental-impact-vfx-lite) and [Magic Cast](https://github.com/seloc0des/godot-magic-cast-vfx-lite) Lite | MIT | `addons/anvilfx/`, `effects/anvilfx-starter/`, `addons/emberset/`, `addons/*_lite/` |
| [XSXB-Slash](https://github.com/sparklecatta-lang/XSXB-Slash) (one slash, one parry; textures made with tools or AI, per its author) | MIT | `addons/xsxb_slash/` |
| [Binbun](https://binbun3d.itch.io/) Muzzle Flash and Loot VFX, and the free Battle, Dark Magic, Electric and Elemental Magic FX | CC0 | `addons/binbun_vfx/`, `addons/binbun_vfx_vol2/` |
| [Fiery Slash](https://github.com/priyanshsingh102005/Fiery-Slash-Shader-for-Godot-Dynamic-Sword-Trail-VFX-3D-), [Constructive telegraph decals](https://github.com/Dezimos/constructive-telegraph-decals-godot) | MIT | `addons/fiery_slash/`, `addons/constructive_telegraphs/` |
| [Ice spikes](https://github.com/358100557/godot-ice-spike-vfx), [Energy Shield](https://github.com/nojoule/energy-shield), seloc0des [Pickup & Buff Lite](https://github.com/seloc0des/godot-pickup-buff-vfx-lite) | MIT | `addons/frost_lance/`, `addons/nojoule-energy-shield/`, `addons/buff_pickup_vfx_lite/` |
| [KayKit](https://github.com/KayKit-Game-Assets) Knight and Skeleton Warrior by Kay Lousberg (demo characters) | CC0 | `addons/kaykit/` |
| [Didi-Dev-Lab](https://github.com/ffttasd/Didi-Dev-Lab) fireworks | CC0 | `addons/didi_fireworks/` |
| [Rigmatik Sword Slash VFX](https://github.com/aturkkan94/rigmatik-sword-slash-vfx) (two slashes) | **CC BY 4.0**: credit "VFX by Rigmatik, rigmatik.com" | `addons/rigmatik_sword_slash_vfx/` |
| [GDQuest Godot Shaders](https://github.com/gdquest-demos/godot-shaders) "Stylized fire" | MIT (code) | `vfx/fire/fire_gdquest.tscn`, `vfx/shared/shaders/third_party/` |

The earlier handmade versions are kept in `vfx/handmade/` with their build notes: [elements](docs/handmade_elements.md), [slash](docs/slash_breakdown.md), [attacks](docs/attack_breakdown.md).

## Textures

Textures carry gradients (distance fields, erosion order, normals) and colour comes from ramps — see [docs/texture_production.md](docs/texture_production.md) and `tools/texture_lab.py`.

![Before / after](docs/images/texture_before_after.png)

## Combo: 5 attacks

![One character, five attacks: slash, reverse slash, rising slash, thrust, ground slam](docs/images/combo.gif)

Slash, reverse slash, rising slash, thrust and ground slam on one character. Demo: `demo/combo_showcase.tscn`.

## Sword slash

![Slash attached to a character, forward and reverse swings](docs/images/slash.gif)

Attach the scene to a character with `autoplay` and `auto_free` off and call `play()` on every swing. Demo: `demo/slash_showcase.tscn`.

## Effects at a glance

![Every effect, stage by stage](docs/images/effects_overview.png)

Open `demo/gallery.tscn` and press **F6** to watch them one by one; `demo/demo.tscn` (F5) plays them all together with an orbiting camera.

See the [texture management guide](docs/godot_3d_vfx_texture_guide.md) for asset conventions; `tools/check_assets.py` validates them on pushes.

## What's inside

| Path | What it is |
|---|---|
| `vfx/shared/shaders/third_party/` | GDQuest's stylized fire shader, unchanged (MIT, license included) |
| `vfx/shared/shaders/vfx_toon_mesh.gdshader` | Toon shader for VFX meshes: 3 flat light bands, hard rim, noise dissolve with a burn edge over particle age, optional vertex wobble |
| `vfx/shared/shaders/vfx_slash_mask.gdshader` | Slash: slides a hand-painted-style mask (R shape, G core, B noise) along an arc mesh with VFX UVs; fast-start sweep, eroding tail |
| `vfx/shared/shaders/vfx_toon_smoke.gdshader` | Cartoon smoke cards: normal-mapped puff atlas lit in 3 tones, SDF outline, erosion map |
| `tools/texture_lab.py` | Makes the textures: toon smoke atlas, slash SDF mask, flare/spark SDFs, cell noise, colour ramps |
| `vfx/shared/shaders/vfx_card.gdshader` | Cards for small layers: camera-facing or velocity-stretched, hard-cut mask, hot core |
| `vfx/vfx_effect.gd` | Timeline-driven effect root (AnimationPlayer) used by the handmade effects |
| `vfx/shared/textures/perlin_noise.png` | Tileable noise shared by every effect (dissolve, wobble) |
| `vfx/fire/fire.tscn` | Looping campfire (PYROLUX); `fire_gdquest.tscn` is GDQuest's stylized fire with a CC0 mask |
| `vfx/hit_impact/hit_impact.tscn` | Hit spark: flash, ring and sparks (EDGEFLUX) |
| `vfx/slash/` | Sword slash and rising slash (EDGEFLUX), facing +X |
| `vfx/combat/` | `AttackVfx.strike()`: a whole attack on an enemy; `HitReaction.play()`: flash, push, damage number, hit stop, camera shake; `WeaponTrail`: a trail from the real blade; `BodyEcho`: afterimages and blink |
| `vfx/status/` | `StatusVfx.apply()`: poison, burn, frost, curse on a character |
| `vfx/telegraph/ground_warning.gd` | `GroundWarning.warn()`: fills until the hit, then calls you back |
| `vfx/stylized/stylized_vfx.gd` | `StylizedVfx.play / shoot / beam / chain / textures`: 69 effects by name, position and direction |
| `vfx/vfx_sequence.gd` | Plays several finished presets as one effect, each after its own delay, then frees them |
| `vfx/thrust/` | Thrust: twisted cone mesh (`thrust_cone_mesh.gd`) with the slash mask, speed-line cards, tip flash, sparks, light |
| `vfx/slam/` | Ground slam: ring (BLASTLUX), three fissures (TERRALUX), spark (EDGEFLUX) |
| `vfx/ground_blast/` | MOBA‑style area ability: ground telegraph (exact hit radius, fill = time to impact, team colour) → ARCFLUX pulse that stops on the ring |
| `vfx/shared/shaders/vfx_toon_telegraph.gdshader` | Ground telegraph shader: crisp radius ring, growing fill with bright leading edge, dark secondary area |
| `vfx/elements/element_vfx.gd` | `ElementVfx.cast / launch / attach_flight / hit` for water, fire, void, ice and lightning |
| `vfx/handmade/` | The earlier handmade effects; `tools/build_element_presets.py` regenerates the element ones |
| `tests/effects_test.gd` | Headless check: every scene loads, one-shots free themselves, projectiles arrive once and on time |
| `demo/element_showcase.tscn` | A caster plays cast → flight → hit for each element, then the extras (F6) |
| `vfx/vfx_spawner.gd` | `VfxSpawner.spawn(scene, parent, position)` — one line to play an effect; one-shot effects free themselves |
| `demo/combo_showcase.tscn` | One character plays a 5-hit combo; slam shakes the camera |
| `demo/slash_showcase.tscn` | Slash attached to a stand-in character, replayed every swing, forward/reverse |
| `demo/gallery.tscn` | Gallery: each effect alone, centred, with its name (F6) |
| `demo/demo.tscn` | Main scene: looping campfire; hit, slash and ground blast (enemy red / ally blue) spawned every second; orbiting camera |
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

**In your own game:** Copy the `vfx/`, `addons/` and `effects/` folders into your project, keeping their paths: the scenes in `vfx/` use the presets in the other two. There is no plugin to enable. Once Godot imports it, either instance a scene in the editor or play a one-shot hit effect from a Node3D script. Call it only when your own game logic confirms a hit:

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
godot --headless --path . --fixed-fps 60 --script res://tests/effects_test.gd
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

Full details:
- [Attacks on an enemy](docs/combat_effects.md)
- [Effect checklist: what is covered, what is missing](docs/effect_checklist.md) (Korean)
- [Effect references](docs/effect_references.md)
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
- **Done:** finished MIT effects behind every main scene, and five elements with a one-line API.
- **Planned:** validate import presets, check the presets on Mobile/Web renderers, and publish tagged releases. No published release is required to try the demo from source.

## Contributing

Issues and pull requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Security reports: [SECURITY.md](SECURITY.md). Changes: [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE). Third-party parts keep their own licenses: the effects in `addons/` and `effects/` (MIT or CC0, except `addons/rigmatik_sword_slash_vfx`, which is CC BY 4.0 and needs credit; license files inside); the looping fire shader is GDQuest's (MIT, `vfx/shared/shaders/third_party/`); CC0 textures in `vfx/shared/textures/cc0_kenney` and the originals in `source_art/` (Kenney's Particle Pack, Raffaele Picca's Godot particle textures) from which `tools/cc0_textures.py` derives the lightning, impact-streak and orb textures. See `source_art/README.md`.
