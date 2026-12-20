# Open-source references

Godot projects worth studying next to this toolkit. We link to them; no code or scene from them is copied here. The only files we ship from another project are seven CC0 textures from Kenney's Particle Pack, credited in `vfx/shared/textures/cc0_kenney/README.md`. Check each project's own LICENSE before reusing anything: code and art are often licensed differently.

| Project | License (as published) | What to study | Where it maps here |
| --- | --- | --- | --- |
| [gdquest-demos/godot-visual-effects](https://github.com/gdquest-demos/godot-visual-effects) | Code MIT, art CC BY 4.0 (credit GDQuest) | Particle layering, charge-up, shockwaves, fireballs, smooth trails | Cast → flight → hit timing in `build_element_presets.py` |
| [gdquest-demos/godot-4-vfx-assets](https://github.com/gdquest-demos/godot-4-vfx-assets) | MIT | Godot 4 particle examples and shaders | `GPUParticles3D` setups in `vfx/elements` |
| [gdquest-demos/godot-shaders](https://github.com/gdquest-demos/godot-shaders) | Dual licence (see repo) | 2D and 3D shader techniques with demos; still being ported to Godot 4 | `vfx/shared/shaders` |
| [eldskald/godot4-cel-shader](https://github.com/eldskald/godot4-cel-shader) | MIT | Cel lighting: diffuse curve, toon specular and Fresnel, outlines | `vfx_toon_mesh.gdshader` light bands and rim |
| [atzuk4451/FlexibleToonShaderGD-4.0](https://github.com/atzuk4451/FlexibleToonShaderGD-4.0) | See repo | Band count, steepness, wrap and colour ramps as parameters | Ramp-driven colour in `vfx_card` |
| [alexnikop/vfez-godot](https://github.com/alexnikop/vfez-godot) | MIT | Generating effects from parameters | Our spec table + generator approach |
| [metanoia83/Godot-4.0-Motion-Trail](https://github.com/metanoia83/Godot-4.0-Motion-Trail) | See repo | Mesh-based motion trails | A ribbon trail for `*_projectile.tscn` (roadmap) |
| [Calinou/kenney-particle-pack](https://github.com/Calinou/kenney-particle-pack) (Kenney Particle Pack) | CC0 | 80 painted particle sprites: flares, stars, smoke, twirls, scorches | **Used:** 7 textures in `vfx/shared/textures/cc0_kenney` (soft glow layer) |
| [RPicster/Godot-particle-and-vfx-textures](https://github.com/RPicster/Godot-particle-and-vfx-textures) | CC0 | Lens-flare, light and particle textures with careful gradients, plus Blender sources | Candidate for more soft layers |
| [REEBOO Stylized VFX Free Sample](https://godotengine.org/asset-library/asset/5561) | MIT | Inspector-tunable colour, size and timing; under 100 particles per effect | Particle budgets in `docs/vfx_guidelines.md` |

## What we took from them (ideas, not files)

- **Round first frame.** Hits now open on a bright toon sphere that pops and shrinks instead of a flat four-point star, which read as a cross at small sizes.
- **Ground-plane waves.** Shock rings lie almost flat so they never clip into the floor, and a smaller upright ring gives the silhouette.
- **Colour from ramps, not energy.** Flame cards use a lower `ramp_scale` and energy so they keep orange and yellow instead of clipping to white.
- **Readable flight.** Projectiles got a larger core, a softer glow and a denser trail.

## Talks and articles already used

`docs/moba_vfx_principles.md` (Riot Games' public VFX style guide), `docs/texture_production.md` (realtimevfx, GDC and SIGGRAPH references) and `docs/case_studies.md` (other Godot VFX repos).

## Articles and breakdowns used in the 0.2.0 research pass

- Riot Games, [VFX style guide (public PDF)](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf): scale of importance, shapes, timing.
- 80.lv, [VFX staples: shape, color and motion](https://80.lv/articles/vfx-staples-shape-color-and-motion/): anticipation, then the climax with the most elements and contrast.
- realtimevfx, [Groundbreaking lava attack breakdown](https://realtimevfx.com/t/groundbreaking-lava-attack-vfx-breakdown/17186): offset impact particle spawn times.
- 80.lv, [How to set up lightning effects](https://80.lv/articles/how-to-set-up-lightning-effects-with-unreal-engine-5): short bolt lifetimes, flash then thin out.
- realtimevfx, [Orson Favrel's sketchbook](https://realtimevfx.com/t/orson-favrel-vfx-sketchbook/22082/22): stroboscopic flicker on electric emissive.
- z4gon, [Ice Attack VFX](https://z4gon.github.io/project/ice-attack-vfx-unity) and realtimevfx, [Glacier Grenade re-create](https://realtimevfx.com/t/destiny2-glacier-grenade-re-create/31298): Fresnel edge on ice.
