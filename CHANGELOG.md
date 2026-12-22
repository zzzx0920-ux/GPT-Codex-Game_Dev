# Changelog

## Unreleased
- **`WeaponTrail`**: a trail and sparks from the real blade of an animated character. **`StatusVfx`**: poison, burn, frost and curse. **`BodyEcho`**: dash afterimages and blink. `StylizedVfx.chain()`: lightning through up to three enemies
- 19 more `StylizedVfx` effects (69 in all): impact, steel, ice and dark hits, blast, ground slam, meteor, ice burst, summoning circle, charge, heal, buff, level up beam, coins, water splash, four auras. New in `addons/`: maneki-vfx (MIT), Binbun's Status FX overlay (CC0)
- `AttackVfx`: `weapon`, `weapon_heavy`, `ground_slam`, `ice_burst`, `meteor`; hits differ by element; the dark bolt is purple. The white flash of a hit is weaker in Forward+
- **`demo/battle.tscn`**: a knight fights skeletons with 17 attacks. `AttackVfx.strike()` plays an attack from the attacker to the enemy, `HitReaction.play()` the reaction; `docs/combat_effects.md`. Characters: KayKit (CC0)
- **`StylizedVfx`**: finished stylized effects, played by name at a position and in a direction; `shoot()` for muzzle, flight and hit; `beam()` between two moving points; `textures()` lists the image files. New in `addons/` and `effects/`: AnvilFX starter, Emberset Lite, seloc0des Explosion, Elemental Impact and Magic Cast Lite, XSXB-Slash (MIT), two Rigmatik slashes (CC BY 4.0, credit required)
- New in `addons/`: Binbun muzzle flashes and free Battle, Dark Magic, Electric and Elemental Magic FX (CC0), Priyansh Singh's fiery slash, Dezimos constructive telegraphs (MIT)
- **`GroundWarning.warn()`**: finished circle, ring, cone, line and cross warnings with a callback at the hit; `demo/ground_warnings.tscn`
- `StylizedVfx.shoot()` takes a kind: laser, fire, dark or wave; `tint()`, `hit_shield()` and `dissolve()`
- New in `addons/`: Frost Lance ice spikes, nojoule Energy Shield, seloc0des Pickup & Buff Lite, gennai bullet hits, footfall dust, rain, fog, fireflies and dissolve (MIT); Binbun loot tiers, Didi fireworks (CC0)
- `ground_blast` warns with `GroundWarning`; its `Telegraph` node is gone
- `docs/effect_checklist.md`: which kinds of effect are covered and what is still missing
- `demo/stylized_showcase.tscn` shows each effect's position, direction and textures; `docs/stylized_effects.md`
- **Every main effect now uses finished MIT assets** instead of handmade ones: `vfx/hit_impact`, `slash`, `slam`, `extras`, `elements`, `fire` and the impact of `ground_blast`. Scene paths are unchanged; the earlier versions moved to `vfx/handmade/`. `vfx/thrust` stays handmade; `StylizedVfx.play("thrust")` is the finished one
- New finished effects in `addons/`, unchanged: water bolt (UNDALUX), ice lance (GLACILUX), dark bolt (GLYPHLUX), lightning, laser and EMP pulse (ARCFLUX), ground fissures (TERRALUX), fireball and smoke (PYROLUX)
- `ElementVfx.Element.LIGHTNING`; `launch()` takes `size`, and `speed` 0 keeps the published speed
- **Changed:** `launch()` no longer has `arc_height`; projectiles fly straight. The roots of `vfx/slash` and `vfx/slam` are `VfxSequence`, not `VfxEffect` (same `play()`, `autoplay`, `auto_free`, `finished`). `vfx/` now needs `addons/`
- `VfxSequence`: plays several presets as one effect
- `tests/effects_test.gd`, run in CI
- `docs/effect_references.md`: the reference behind each effect, and the source and commit of each asset
- Brighter demo scenes, so smoke and water are visible
- README: effect finder by type, Korean summary, CI and license badges, third-party license note

## 0.2.0 - 2026-12-22
- **16 element presets**: Water, Fire, Void and Ice cast / flight / hit, plus electric slash, explosion, smoke burst and item pickup (`vfx/elements`, `vfx/extras`)
- `ElementVfx` one-line API (`cast`, `launch`, `attach_flight`, `hit`), `ElementProjectile`, `ElementFlight`, procedural `crystal_shard_mesh.gd`
- `tools/element_textures.py` (ramps, SDF masks, flame/bolt atlases, noises) and `tools/build_element_presets.py` + `tools/vfx_tscn.py` (scene writer)
- `vfx_card` include: atlas frames, gradient ramp, optional outline band (defaults unchanged); `vfx_distort` shader (off by default)
- `demo/element_showcase.tscn`, `docs/element_presets.md`, README landing GIF
- Polish: round toon flash + 45° glint on hits, ground-plane shock rings, flame colour kept via `ramp_scale`, larger projectile cores and denser trails
- Texture pass: interior-gradient shape masks (flame, swirl, droplet, bolt, flare, spark), new `burst_sdf.png`, noise `breakup` on cards (off by default)
- Soft glow layer: 7 CC0 textures from Kenney's Particle Pack (`vfx/shared/textures/cc0_kenney`, credited) and a `soft` mode on cards
- Research pass (sources cited in the docs): staggered hit layers with a second spark wave, flickering five-burst lightning with a strobe light curve, Fresnel-edged ice
- Fix: `crystal_shard_mesh.gd` generated inward normals, so crystals rendered as solid rim colour
- **Texture-first guideline** (`docs/vfx_guidelines.md` §8): shape from channel-packed textures on cards, motion from panning noise in the UVs, colour from a banded ramp; no visible primitive blobs
- Looping fire replaced by **GDQuest's finished "Stylized fire"** (shader unchanged in `vfx/shared/shaders/third_party/`, MIT); its NC-licensed textures swapped for Kenney's CC0 `circle_05` and GDQuest's `CloudNoise` resource
- Hit flashes use a flare SDF card instead of a toon sphere
- **REEBOO Stylized VFX Free Sample** (MIT) added unchanged in `addons/reeboo_vfx/`: hit spark, slash, pickup sparkle; shown in the gallery (items 6–8)
- **gennai Free Godot 4 VFX** (MIT) added unchanged: `addons/edgeflux_fx`, `pyrolux_fx`, `blastlux_fx`, `cinelux_fx` (12 presets); six are shown in the gallery (items 9–14)
- **Textures start from finished CC0 art** (`source_art/`, `tools/cc0_textures.py`): lightning atlas from Kenney sparks, radial impact streaks from Raffaele Picca's `effect_2`, projectile orb disc and ring from Kenney circles (projectile cores are no longer spheres)
- `docs/references.md`: open-source Godot VFX and toon-shading projects to study (linked, nothing copied)
- Onboarding: reproducible quick start pinned to Godot 4.4.1, contribution evidence (version, renderer, repro), CI smoke test propagates failures (#16)

## 0.1.0 - 2026-12-14
- **Texture pipeline** (`tools/texture_lab.py`) from realtimevfx / GDC / SIGGRAPH references: toon smoke atlas with normals + erosion + SDF, slash distance-field mask with brush streaks, SDF flare/spark, cell noise, colour ramps
- `vfx_toon_smoke` shader; `vfx_slash_mask` now SDF + outline + gradient-mapped colour; slam dust uses toon smoke; old flat masks removed
- `docs/texture_production.md`
- New attacks: rising slash (inherited scene), thrust (twisted cone mesh), ground slam (rings, cracks, dust, debris); `demo/combo_showcase.tscn`; `docs/attack_breakdown.md`
- Card shader split into a shared include with additive and alpha-blended versions; two-tone puff shading and life erosion
- **Slash rebuilt the way shipped games do it** (from analysing Chop Chop, Godot TPS Demo, REEBOO files): UV arc mesh generated in code, hand-painted-style channel-packed mask, echo arc, velocity-stretched spark cards, embers, flash card, light flash, one AnimationPlayer timeline
- `VfxEffect` timeline root, `vfx_card` and `vfx_slash_mask` shaders, `demo/slash_showcase.tscn`, `docs/slash_breakdown.md`
- Removed `vfx_toon_slash`
- `demo/gallery.tscn`: shows each effect alone with its name; README gallery GIF and stage-by-stage overview image
- `ground_blast`: MOBA-style telegraph → impact, hit radius matches visuals, team colours; `vfx_toon_telegraph` shader
- `VfxSpawner` supports script-driven effects with `play()` + `finished`
- `docs/moba_vfx_principles.md`: principles from Riot Games' public VFX style guide, applied to original effects
- Demo: ground plane, ground blast in the rotation
- **Stylized 3D rewrite**: effects are now real meshes with toon shading instead of flat billboards
  - `vfx_toon_mesh` shader (light bands, rim, noise dissolve with burn edge, wobble) and `vfx_toon_slash` shader
  - Fire (sphere blobs), hit impact (flash sphere, shockwave torus, aligned cone spikes, debris cubes), new sword slash
  - Removed billboard shaders, hit sparks and their textures
  - Demo camera orbits; GIF and previews re-recorded in Godot 4.4.1
- VFX guidelines: stylized 3D section
- Demo GIF and stills recorded in Godot 4.4.1 (Movie Maker)
- CI smoke test: runs the demo in Godot 4.4.1 on every push
- Fire tuned: 64 particles, narrower quad, softer intensity, earlier dissolve; closer demo camera
- `docs/.gdignore` so documentation images are not imported
- `VfxSpawner.spawn()` one-line API; one-shot effects free themselves
- Demo spawns hit sparks from code; project icon; texture preview image in README
- `docs/case_studies.md`: comparison with other Godot VFX repos
- `docs/vfx_guidelines.md`: VFX production guidelines and checklist
- `docs/2d_to_3d_vfx_tips.md`: tips for moving 2D effects to 3D in Godot 4
- Repository refocused on Godot 4 VFX; the iPhone face-capture app was removed (still in git history)
- `vfx_dissolve` and `vfx_additive` shaders; fire and hit-spark effects; demo scene
- Procedural shared textures (noise, soft circle, spark, fire ramp, channel-packed fire mask)
- `tools/check_assets.py` + CI workflow enforcing naming, suffix and power-of-two rules
- Godot 4 texture management guide updated to match the repo

## 2026-12-14
- README, MIT license, CONTRIBUTING, SECURITY, issue templates

## 2026-11-16
- Initial commits
