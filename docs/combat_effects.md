# Attacks on an enemy

![A knight fights skeletons: sword trails, bolts, status effects, dash, ground slam, parry, blink, chain lightning, meteor and heal](images/battle.gif)

`demo/battle.tscn` (open it and press F6): a knight fights skeletons. Every attack is one `AttackVfx.strike()` call and every reaction one `HitReaction.play()` call. The recording is Forward+.

## One attack

Call `strike()` when the weapon starts its cut, about 0.1 s before it lands. Both positions are at the feet.

```gdscript
# Attack, parent, attacker, enemy, callback at the hit, size
AttackVfx.strike("fire_slash", get_tree().current_scene, global_position, enemy.global_position,
		func(point: Vector3, direction: Vector3) -> void:
			enemy.health -= 25
			HitReaction.play(enemy, direction, 25))
```

The effect plays at the attacker or flies to the enemy, the hit effect plays on the enemy, and the callback runs at that moment.

| Attack | How it reaches the enemy | On the enemy |
| --- | --- | --- |
| `weapon`, `weapon_heavy` | no effect of its own, for a weapon with a `WeaponTrail` | steel spark; impact ring with sparks and dust |
| `slash`, `feather_slash`, `claw` | in front of the attacker | spark ring |
| `thrust` | in front of the attacker | impact ring |
| `fire_slash` | in front of the attacker | fire burst |
| `wave` | flies, 14 m/s | spark ring |
| `fire_bolt` | flies, 13 m/s | fire burst |
| `dark_bolt` | flies, 11 m/s | dark burst |
| `laser` | flies, 24 m/s | laser hit |
| `ice_spikes` | runs over the ground, 0.4 s | ice shards |
| `lightning` | comes down at the enemy | spark ring |
| `explosion`, `ground_slam` | at the enemy's feet | the blast itself, with cracks or a scorch on the ground |
| `ice_burst` | grows out of the ground under the enemy | ice shards |
| `meteor` | falls for 0.45 s | crater that burns for about a second |

Sizes, delays and speeds are in `AttackVfx.ATTACKS`, made for characters about 2 m tall. `size` scales the whole attack.

## A trail from the real weapon

`AttackVfx` slashes are drawn in front of the attacker. `WeaponTrail` instead follows the blade through the animation, so the arc always matches the swing.

```gdscript
# Once: the skeleton, the bone that holds the weapon, and the two ends of the blade in its space
var trail := WeaponTrail.on_bone(skeleton, "handslot.r", Vector3(0, 0.25, 0), Vector3(0, 1.3, 0))
# or, for a weapon that is its own node: WeaponTrail.attach(sword, hilt, tip)

animation_player.play("slash")
trail.swing(0.6)          # draw for the length of the cut; swing(0.6, true) throws sparks too
trail.throw_sparks()      # or throw them just before the hit
trail.look_like("crescent")
```

`feather` is XSXB-Slash's textured trail, `crescent` is EDGEFLUX's bright edge, and the sparks are maneki-vfx's.

## Status effects

```gdscript
StatusVfx.apply(enemy.get_node("Body"), "poison", 4.0)        # poison, burn, frost, curse
StatusVfx.apply(boss.get_node("Body"), "frost", 2.0, 1.6)     # size: 1 fits 1.8 m
```

The body takes the colour of the status and its aura rises around it. Pass the node above the character's meshes. It uses `material_overlay`; a hit does not flash an enemy while a status covers it.

## Dash and blink

```gdscript
BodyEcho.dash(player_body, 0.3)                      # afterimages while it dashes
await BodyEcho.blink(player, player_body, target)    # burns away, comes back at target
```

An echo copies every visible mesh in its current pose, which costs time on the CPU: keep dashes short for characters with many vertices.

## Lightning through several enemies

```gdscript
# The caster, then up to three enemies; the callback gets the number of the enemy, from 1
StylizedVfx.chain(self, [hand, enemy_1, enemy_2, enemy_3], func(hop: int) -> void: hit(hop))
```

## The reaction

`HitReaction.play(body, direction, damage, power)` flashes the enemy white, pushes it back, shows the damage number, slows the game for a few frames and shakes the camera. `power` scales the push, the stop and the shake. Each part can be called alone: `flash()`, `push()`, `number()`, `stop()`, `shake()`.

- `push()` moves the node directly. For a `CharacterBody3D` that must not pass through walls, call the other parts and add the push to its velocity instead.
- `stop()` changes `Engine.time_scale`. In a multiplayer game leave it out.

## When the weapon lands

Seconds into the KayKit animations at which the sword is fastest, measured on the sword tip: slice diagonal 0.43, slice horizontal 0.27, stab 0.40, chop 0.60, two-handed chop 0.83, two-handed spin 0.73.

## Known limits

- Turn environment fog off or keep it thin: in the Compatibility renderer, fog showed the parry flash and the `ping_attack` mark as pale boxes.
- The explosion and fire bursts look yellow-white in the Compatibility renderer and orange in Forward+.
- The heat-haze layers of the maneki-vfx effects read a black screen in the Compatibility renderer when glow is on, so they are off there.
- `StylizedVfx.screen_flash` (0.2) scales the full-screen flashes of the maneki-vfx effects. 1 is the original strength and is hard on the eyes; 0 turns them off.
- There is no finished stun effect yet; see [effect_checklist.md](effect_checklist.md).

## Sources

| Folder | Source | Commit |
| --- | --- | --- |
| `addons/kaykit` | Kay Lousberg, [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0), CC0: Knight, saved as a Godot scene | 672074b |
| `addons/kaykit` | Kay Lousberg, [KayKit Skeletons](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0), CC0: Skeleton Warrior and blade, saved as Godot scenes | 15b62b9 |

The effects are listed in [stylized_effects.md](stylized_effects.md). The knight and skeletons are only needed for the demo; `vfx/combat/` and `vfx/status/` work without them. The body overlay of `StatusVfx` and `BodyEcho` is from the free version of Binbun's [Status FX](https://binbun3d.itch.io/status-fx) (CC0, copy in rogue-gauntlet 36de2c0), recoloured.
