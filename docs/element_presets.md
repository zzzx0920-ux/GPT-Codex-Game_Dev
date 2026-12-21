# Element effects

Water, Fire, Void, Ice and Lightning, each with a cast, a projectile and a hit. The looks are finished MIT effects by gennai, unchanged in `addons/`; this repository adds the one-line API and the scenes that place and size them. Which references guided each choice: [effect_references.md](effect_references.md) (Korean).

## Try it

Open `demo/element_showcase.tscn` and press **F6**.

## Use it from game code

```gdscript
ElementVfx.cast(ElementVfx.Element.FIRE, self, hand.global_position)

var shot := ElementVfx.launch(ElementVfx.Element.FIRE, get_tree().current_scene, from, to)
shot.arrived.connect(func(point: Vector3) -> void: apply_damage(point))

ElementVfx.hit(ElementVfx.Element.ICE, get_tree().current_scene, contact_point)
```

`launch(element, parent, from, to, speed := 0.0, size := 1.0)`

- `speed` 0 keeps the published speed. Lightning is instant.
- `arrived` is emitted once, at `to`. The shot flies straight and ignores collisions: your game decides what was hit.
- Everything frees itself.

For a projectile that your own code moves:

```gdscript
var flight := ElementVfx.attach_flight(ElementVfx.Element.ICE, my_projectile)
# ...on impact:
flight.stop()
ElementVfx.hit(ElementVfx.Element.ICE, get_tree().current_scene, contact_point)
```

The finished projectiles fly themselves and cannot follow a node, so `attach_flight()` still uses the handmade flight visuals. It has no lightning version.

## What is behind each element

| Element | Cast and hit | Projectile |
| --- | --- | --- |
| Water | UNDALUX splash | UNDALUX `projectile_bolt` |
| Fire | PYROLUX `fire_torch` / `explosion_grenade` | PYROLUX `fireball_small` |
| Void | GLYPHLUX `dark_impact` | GLYPHLUX `dark_bolt_orb` |
| Ice | GLACILUX `impact_shards` | GLACILUX `projectile_ice_lance` |
| Lightning | ARCFLUX `emp_pulse_small`, EDGEFLUX `hit_spark_steel` | ARCFLUX `bolt_blue` |

## Combining finished effects

`VfxSequence` (`vfx/vfx_sequence.gd`) plays its children together, each after its own delay, and frees the group. To build your own: add a Node3D with that script, instance presets under it with `autoplay` off, and set `duration` and `delays`. `vfx/slam/slam.tscn` is an example with five children.

## Checks

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/effects_test.gd
```

It loads every scene in `vfx/`, checks that one-shots free themselves, and that each projectile arrives once, on target and on time. CI runs it on every push. It does not judge how the effects look.

The earlier generated presets and how they were built: [handmade_elements.md](handmade_elements.md).
