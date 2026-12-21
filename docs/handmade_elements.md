# Handmade element presets (archived)

> The element effects now use finished third-party assets: see [element_presets.md](element_presets.md). This page describes the earlier generated versions, kept in `vfx/handmade/`. API examples below are from that version.

Sixteen ready-to-use 3D effects for Godot 4, generated from one set of shared templates.

| Set | Scenes |
| --- | --- |
| Water, Fire, Void, Ice | `vfx/handmade/elements/<element>/<element>_cast.tscn`, `_projectile.tscn`, `_hit.tscn` |
| Extras | `vfx/handmade/extras/electric_slash.tscn`, `explosion.tscn`, `smoke_burst.tscn`, `item_pickup.tscn` |

![Every preset at half speed](images/element_presets.gif)

![Hit stages: Water, Fire, Void, Ice and the explosion at 30, 80, 150, 250 and 400 ms](images/element_hits_stages.png)

## Try it

Open `demo/element_showcase.tscn` and press **F6**. A caster plays cast → flight → hit for each element against a dummy, then the four extras. Set `time_scale` on the root node to slow it down.

## Use it from game code

```gdscript
ElementVfx.cast(ElementVfx.Element.FIRE, self, hand.global_position)

# Fire-and-forget: flies from A to B and plays the hit on arrival.
ElementVfx.launch(ElementVfx.Element.WATER, get_tree().current_scene, from, to, 9.0, 0.6)

# Your own projectile moves itself; the preset only draws the flight.
var flight := ElementVfx.attach_flight(ElementVfx.Element.ICE, my_projectile)
# ...on impact:
flight.stop()
ElementVfx.hit(ElementVfx.Element.ICE, get_tree().current_scene, contact_point)
```

Extras are plain one-shots: `VfxSpawner.spawn(preload("res://vfx/handmade/extras/explosion.tscn"), parent, position)`.

## How they are built

Every preset uses the same parts: camera-facing or velocity-stretched cards (`vfx_card.gdshader`), toon-lit meshes with noise dissolve (`vfx_toon_mesh.gdshader`), ring waves, toon smoke cards, a light, and one `AnimationPlayer` timeline. Only the element spec changes (ramp, colours, burst shape, ring direction).

| Element | Read | Burst | Ring |
| --- | --- | --- | --- |
| Water | bright, wobbling core | droplets | expands |
| Fire | hot core, rising smoke | flame atlas | expands |
| Void | dark core, magenta rim | swirl | implodes |
| Ice | hard core, crystal shards | shards (`crystal_shard_mesh.gd`) | expands |

## Regenerate

```bash
python3 tools/element_textures.py      # ramps, SDF masks, flame and bolt atlases, noises
python3 tools/build_element_presets.py # writes every .tscn above
```

Both scripts are deterministic and use only the Python standard library plus Pillow. Every texture is drawn procedurally; no third-party texture, mesh or effect file is used.

`vfx_card.gdshaderinc` gained atlas frames (`frames_h/frames_v`), a gradient ramp (`use_ramp`, `ramp_tex`, `ramp_scale`) and an optional inner outline band. Defaults keep existing effects unchanged. `vfx_distort.gdshader` is included but off by default (`DISTORT = False`) so presets look the same in Compatibility, Mobile and Forward+.

## 0.2.0 polish

- Hits open on a round toon flash sphere plus a smaller star glint turned 45°, instead of a flat cross.
- Hit rings lie almost flat on the ground and a small upright ring carries the silhouette; cast rings close in flat around the hand.
- Flame cards keep their colour (`ramp_scale` 0.55, lower energy); fire hits and the explosion no longer clip to white.
- Projectiles: core 0.17 → 0.22 m, softer glow, denser trail; the ice crystal keeps three colour bands.

Ideas behind these changes, with links: [references.md](references.md).

## Textures and materials (0.2.0)

![Shape textures before and after: flat fills became interior gradients](images/element_textures_gradients.png)

- **Interior gradients.** Flame, swirl, droplet, bolt, flare and spark masks kept their 0.5 edge but now rise to 1.0 at the thickest point (`shape_gradient` in `tools/element_textures.py`, `inner_gradient` in `tools/texture_lab.py`). Before, they saturated to flat white a few pixels inside the edge. Now one channel gives size (`cut`), a real hot core (`core_cut`), rim-first erosion and the full ramp.
- **Flames** are hotter low and in the middle and broken up with noise, so the tips burn away first.
- **`burst_sdf.png`**: an uneven 12-spike starburst for hit glints, replacing the flare cross.
- **Card breakup** (`breakup`, `breakup_tex`, `breakup_scale` in `vfx_card.gdshaderinc`): tiling noise is subtracted from the mask as the particle ages, leaving ragged holes instead of a shrinking clean outline. Flames use Perlin noise, void swirls use cell noise. The default 0 keeps other effects unchanged.
- Ice shards use a higher rim threshold so they keep three blue bands instead of reading white.

Same techniques as the references: distance fields plus gradient maps, and noise erosion (see [references.md](references.md) and [texture_production.md](texture_production.md)).

## Soft glow layer (CC0 textures from Kenney)

Toon shapes now sit on a soft painted glow, the usual "hard core + soft bloom" pairing:

- Hits and casts: a soft halo (`kenney_circle_05_mask.png`) and a long soft star (`kenney_star_07_mask.png`) behind the toon flash and burst glint.
- Fire hits and the explosion: a hot scorch core (`kenney_scorch_02_mask.png`) through the fire ramp.
- Void hits: three spinning arcs (`kenney_twirl_01_mask.png`) that shrink inward with the implosion.
- Projectiles: a soft aura around the core.

These seven textures come from Kenney's **Particle Pack** (CC0), via [Calinou/kenney-particle-pack](https://github.com/Calinou/kenney-particle-pack); see `vfx/shared/textures/cc0_kenney/README.md`. The card shader gained a `soft` mode for them: the mask drives alpha and brightness instead of a hard cut, faded by `erode` over the particle's life.

## Research pass: what we changed and where it comes from

| Change | Why | Source |
| --- | --- | --- |
| Hits are staggered: flash and first sparks at 0 ms, upright shock 20 ms, ground ring 30 ms, burst 40 ms, a second slower spark wave 60 ms, puffs 80 ms | One beat reads flat; offsetting spawn times gives anticipation → climax → follow-through | Riot's public [VFX style guide](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf) (timing section); 80.lv, [VFX staples: shape, color and motion](https://80.lv/articles/vfx-staples-shape-color-and-motion/); realtimevfx feedback in [Groundbreaking lava attack](https://realtimevfx.com/t/groundbreaking-lava-attack-vfx-breakdown/17186) |
| Electric slash: bolts live 0.1 s in five uneven bursts across ~0.3 s, a soft glow along the arc, and a stroboscopic light curve | Lightning should be short-lived and flicker rather than fade smoothly | 80.lv, [How to set up lightning effects](https://80.lv/articles/how-to-set-up-lightning-effects-with-unreal-engine-5) (0.3–0.4 s lifetime); Orson Favrel's [breakdown on realtimevfx](https://realtimevfx.com/t/orson-favrel-vfx-sketchbook/22082/22) (stroboscopic noise on emissive) |
| Ice: deep blue facets with a thin bright Fresnel edge; **fixed inverted normals** in `crystal_shard_mesh.gd` that made every crystal render as solid rim white | Stylized ice reads as dark body + bright edge | z4gon's [Ice Attack VFX](https://z4gon.github.io/project/ice-attack-vfx-unity) (dissolve + Fresnel spikes); realtimevfx, [Destiny 2 Glacier Grenade re-create](https://realtimevfx.com/t/destiny2-glacier-grenade-re-create/31298) (Fresnel outer glow) |

![Hit stages after the research pass](images/element_hits_stages.png)

## Looping fire: GDQuest's finished stylized fire (`vfx/fire/fire_gdquest.tscn`)

![Fire before and after](images/fire_before_after.png)

The fire is no longer built here. It is GDQuest's finished **Stylized fire** demo (MinionsArt-style) from [gdquest-demos/godot-shaders](https://github.com/gdquest-demos/godot-shaders), used as published: the same shader (`vfx/shared/shaders/third_party/gdquest_stylized_fire.gdshader`, unchanged, MIT), the same particle settings, colour gradient and light. GDQuest's own `FireMask.png` and `HoleNoise.png` are CC-BY-NC-SA, which does not fit an MIT repository, so the mask is Kenney's CC0 `circle_05` (cropped to its disc) and the noise is GDQuest's own `CloudNoise` resource (a Godot `NoiseTexture2D`, MIT).

## Finished CC0 textures as the starting point

From now on every texture starts from a finished texture that we are allowed to modify, not from scratch (see `docs/texture_production.md`). This pass:

- **Fire**: GDQuest's finished stylized fire (see above).
- **Projectiles**: the sphere cores of Water, Fire and Void are now a toon disc (from Kenney `circle_05`) coloured by the element ramp, with a ring (from Kenney `circle_02`). Ice keeps its crystal mesh.
- **Hits**: radial impact streaks from Raffaele Picca's CC0 `effect_2` under the flash.
- **Electric slash**: `bolt_atlas.png` is rebuilt from Kenney's lightning sparks.

Originals and licenses: `source_art/cc0_kenney`, `source_art/cc0_picster` (`source_art/README.md`). Derivation: `tools/cc0_textures.py`.
