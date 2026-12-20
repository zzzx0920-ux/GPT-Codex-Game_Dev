# Element presets

Sixteen ready-to-use 3D effects for Godot 4, generated from one set of shared templates.

| Set | Scenes |
| --- | --- |
| Water, Fire, Void, Ice | `vfx/elements/<element>/<element>_cast.tscn`, `_projectile.tscn`, `_hit.tscn` |
| Extras | `vfx/extras/electric_slash.tscn`, `explosion.tscn`, `smoke_burst.tscn`, `item_pickup.tscn` |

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

Extras are plain one-shots: `VfxSpawner.spawn(preload("res://vfx/extras/explosion.tscn"), parent, position)`.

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
