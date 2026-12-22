# Open-source references

Godot projects worth studying next to this toolkit. We link to them; no code or scene from them is copied here. The only files we ship from another project are seven CC0 textures from Kenney's Particle Pack, credited in `vfx/shared/textures/cc0_kenney/README.md`. Check each project's own LICENSE before reusing anything: code and art are often licensed differently.

| Project | License (as published) | What to study | Where it maps here |
| --- | --- | --- | --- |
| [gdquest-demos/godot-visual-effects](https://github.com/gdquest-demos/godot-visual-effects) | Code MIT, art CC BY 4.0 (credit GDQuest) | Particle layering, charge-up, shockwaves, fireballs, smooth trails | Cast → flight → hit timing in `build_element_presets.py` |
| [gdquest-demos/godot-4-vfx-assets](https://github.com/gdquest-demos/godot-4-vfx-assets) | MIT | Godot 4 particle examples and shaders | `GPUParticles3D` setups in `vfx/elements` |
| [gdquest-demos/godot-shaders](https://github.com/gdquest-demos/godot-shaders) | Code MIT, art CC-BY-NC-SA | 2D and 3D shader techniques with demos | **Used:** the stylized fire shader and settings (code only) for `vfx/fire/fire.tscn` |
| [eldskald/godot4-cel-shader](https://github.com/eldskald/godot4-cel-shader) | MIT | Cel lighting: diffuse curve, toon specular and Fresnel, outlines | `vfx_toon_mesh.gdshader` light bands and rim |
| [atzuk4451/FlexibleToonShaderGD-4.0](https://github.com/atzuk4451/FlexibleToonShaderGD-4.0) | See repo | Band count, steepness, wrap and colour ramps as parameters | Ramp-driven colour in `vfx_card` |
| [alexnikop/vfez-godot](https://github.com/alexnikop/vfez-godot) | MIT | Generating effects from parameters | Our spec table + generator approach |
| [metanoia83/Godot-4.0-Motion-Trail](https://github.com/metanoia83/Godot-4.0-Motion-Trail) | See repo | Mesh-based motion trails | A ribbon trail for `*_projectile.tscn` (roadmap) |
| [Calinou/kenney-particle-pack](https://github.com/Calinou/kenney-particle-pack) (Kenney Particle Pack) | CC0 | 80 painted particle sprites: flares, stars, smoke, twirls, scorches | **Used:** 7 textures in `vfx/shared/textures/cc0_kenney` (soft glow layer) |
| [RPicster/Godot-particle-and-vfx-textures](https://github.com/RPicster/Godot-particle-and-vfx-textures) | CC0 | Lens-flare, light and particle textures with careful gradients, plus Blender sources | Candidate for more soft layers |
| [REEBOO Stylized VFX Free Sample](https://github.com/REEBO0/reeboo-stylized-vfx-free) | MIT | Inspector-tunable colour, size and timing; under 100 particles per effect | **Used unchanged:** `addons/reeboo_vfx/` (hit spark, slash, pickup sparkle) |
| [gennai Free Godot 4 VFX](https://github.com/kai777123/godot-4-free-vfx) | MIT | One node per effect with palette resources; time-driven shaders | **Used unchanged** (commit 7549d83): nine folders in `addons/`, plus the fireball, smoke and shockwave samples from the author's separate repositories. Full list: [effect_references.md](effect_references.md) |
| [AnvilFX](https://github.com/P51moustache/anvilfx), [Emberset Lite](https://github.com/jv18creator/emberset-lite), [seloc0des VFX Lite](https://github.com/seloc0des/godot-explosion-vfx-lite), [XSXB-Slash](https://github.com/sparklecatta-lang/XSXB-Slash), [Rigmatik slashes](https://github.com/aturkkan94/rigmatik-sword-slash-vfx) | MIT; Rigmatik CC BY 4.0 | Painted flipbooks, small shared noise textures, shape masks tinted by presets | **Used unchanged** by `StylizedVfx`: [stylized_effects.md](stylized_effects.md) |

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

## Reading list by topic

Talks, articles and breakdowns worth reading before changing an effect here. Each line says what to take from it and where it applies in this repository.

### Principles: shape, colour, timing, readability

- GDC 2017, [Art Directing VFX for Stylized Games](https://gdcvault.com/play/1024715/Art-Directing-VFX-for-Stylized) (Epic, Volition, Double Fine, Motiga; [free video note](https://gamedeveloper.com/design/video-tips-on-art-directing-vfx-for-stylized-games)): turn a game's art direction into VFX pillars. Applies to the element spec table.
- GDC 2017, [Applying artistic principles to VFX design](https://gamedeveloper.com/art/video-applying-artistic-principles-to-vfx-design-for-games) (Blizzard and Riot): fundamentals that hold for any game.
- GDC, [Real-Time VFX: A Visual Language Spectrum](https://gdcvault.com/play/1025230/Real-Time-VFX-A-Visual) and [VFX as a Game Design Language](https://gdcvault.com/play/1027899/Visual-Effects-Summit-VFX-as): effects as a vocabulary the player learns.
- Game Developer, [VFX as game design tools in God of War Ragnarök and Halo Infinite](https://gamedeveloper.com/design/vfx-as-game-design-tools-the-ludology-of-vfx-in-god-of-war-ragnarok-and-halo-infinite): shape, colour, timing, scale, contrast; shapes for direction and area. Applies to ground rings and hit radius.
- 80.lv, [World of Warcraft VFX overview (Luis Aguas)](https://80.lv/articles/world-of-warcraft-vfx-overview-from-luis-aguas/): silhouette, motion and value as the three components.
- 80.lv, [From realism to stylization](https://80.lv/articles/from-realism-to-stylization-game-vfx-production/): less micro detail, larger shapes, animate on curves. Applies to our SDF masks and scale curves.
- VFX Apprentice, [What is timing in VFX?](https://www.vfxapprentice.com/blog/the-soul-of-effects-what-is-timing-in-vfx): rhythm, pace and variation.

### Stylized fire and smoke

- Simon Trümpler, [Stylized VFX in RiME](https://simonschreibt.de/gat/stylized-vfx-in-rime/) (article and [Unreal Fest talk](https://www.unrealengine.com/events/unreal-fest-europe-2018/stylized-vfx-in-rime)): fire, smoke and waterfall from simple meshes, noise distortion and a colour lookup. The reference for our gradient-mapped flames.
- Simon Trümpler, [Game Art Tricks](https://simonschreibt.de/?p=10809), including *How to create VFX textures* and *Cool stuff with textures* ([80.lv summary](https://80.lv/articles/simon-trumpler-cool-stuff-with-textures/)): textures that store data, not colour. Applies to `tools/texture_lab.py`.
- GDQuest, [Stylized fire (3D) shader](https://godotshaders.com/shader/stylized-fire-3d/) (MinionsArt-style, Godot): world-space noise panned upward over a mask. A Godot starting point for a mesh fire.
- 80.lv, [Stylized fire shader in Godot (Le Lu)](https://80.lv/articles/learn-how-to-create-stylized-fire-shader-in-godot): a swirling fire from a cylinder and shader maths.
- Charles Boury, [Making Fire](https://charlesboury.fr/articles/fire-fx-breakdown.html): mesh, embers, smoke and light; frank shapes, ~180 particles at the biggest size. Applies to particle budgets.
- 80.lv, [Campfire VFX (Erik Forsström)](https://80.lv/articles/creating-a-campfire-vfx-in-ue4): heat distortion from a normal map and soft mask; embers that flicker on a sine. Applies to `vfx_distort` and ember cards.
- realtimevfx, [Simple fire shader breakdown](https://realtimevfx.com/t/simple-fire-shader-breakdown/11213): gradient mapping and a map that weights the wave per area.
- 80.lv, [Creating a VFX explosion (Gasper Znoj)](https://80.lv/articles/creating-a-vfx-explosion-in-ue4): smoke meshes lit by a hand-set light vector, normal-map distortion. Same idea as `light_dir` in `vfx_toon_smoke`.
- realtimevfx, [Toon smoke with Substance](https://realtimevfx.com/t/toon-smoke-unity-vfx-with-substance/11387) and [Stylized smoke texture breakdown](https://realtimevfx.com/t/stylized-smoke-texture-substance-designer-breakdown/30038): toon smoke shapes and a 2×2 flipbook from soft circles. Matches our `toon_smoke_atlas.png` layout.
- Mitchell McClure, [2D toon shading for VFX flipbooks](https://mitjmcc.github.io/2D-toon-shading-for-vfx-flipbooks/): a generated normal map plus two-step toon lighting. Same technique as our smoke atlas.
- 80.lv, [Anime-inspired stylized explosions with EmberGen](https://80.lv/articles/making-anime-inspired-stylized-3d-explosions-with-jangafx-s-embergen): stylized flipbooks without drawing every frame.

### Water, ice and lightning

- Simon Trümpler, [RiME: breaking down the stylized water](https://80.lv/articles/rime-breaking-down-the-stylized-water/): many simple meshes and particles for waterfalls and ripples. Candidate for a Water projectile ribbon.
- 80.lv, [Water VFX with Niagara (Simran Vaidya)](https://80.lv/articles/making-vfx-with-unreal-engine-s-niagara/): an AOE splash built from animated meshes and an iterated water material.
- 80.lv, [Ice spikes VFX tips](https://80.lv/articles/ice-spikes-vfx-production-tips-and-tricks): ice shader research and timing.
- 80.lv, [Cartoony crystal shader in Unity (Sørb)](https://80.lv/articles/breakdown-creating-a-crystal-shader-in-unity): toon crystals; relevant to `crystal_shard_mesh.gd`.
- 80.lv, [Stylized lightning in Blender with procedural textures](https://80.lv/articles/stylized-lighting-vfx-created-in-blender-with-procedural-textures): a procedural 3D texture on crossed planes, baked to a small sprite sheet. Candidate for `bolt_atlas.png`.
- Epic community, [Stylized lightning in Niagara](https://forums.unrealengine.com/t/community-tutorial-from-concept-to-vfx-stylized-lightning-in-unreal-engine-5-niagara/2839603): shape, colour, timing, trails and glow for bolts.

### Godot reference

- Godot docs, [GPUParticles3D](https://docs.godotengine.org/en/4.8/classes/class_gpuparticles3d.html) and [ParticleProcessMaterial](https://docs.godotengine.org/cs/4.x/classes/class_particleprocessmaterial.html): transform align modes (`Z_BILLBOARD_Y_TO_VELOCITY`), trails, sub-emitters and the curves our generator writes.
