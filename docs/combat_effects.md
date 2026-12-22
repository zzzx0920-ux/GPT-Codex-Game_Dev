# Attacks on an enemy

![A knight fights skeletons: slashes, thrust, bolts, ice spikes, parry, lightning and explosions](images/battle.gif)

`demo/battle.tscn` (open it and press F6): a knight fights skeletons. Every attack is one `AttackVfx.strike()` call and every reaction one `HitReaction.play()` call.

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
| `slash`, `feather_slash`, `thrust`, `claw` | in front of the attacker | spark ring |
| `fire_slash` | in front of the attacker | fire burst |
| `wave` | flies, 14 m/s | spark ring |
| `fire_bolt` | flies, 13 m/s | fire burst |
| `dark_bolt` | flies, 11 m/s | explosion |
| `laser` | flies, 24 m/s | laser hit |
| `ice_spikes` | runs over the ground, 0.4 s | the last, tallest spikes |
| `lightning` | comes down at the enemy | spark ring |
| `explosion` | at the enemy | explosion |

Sizes, delays and speeds are in `AttackVfx.ATTACKS`, made for characters about 2 m tall. `size` scales the whole attack.

## The reaction

`HitReaction.play(body, direction, damage, power)` flashes the enemy white, pushes it back, shows the damage number, slows the game for a few frames and shakes the camera. `power` scales the push, the stop and the shake. Each part can be called alone: `flash()`, `push()`, `number()`, `stop()`, `shake()`.

- `push()` moves the node directly. For a `CharacterBody3D` that must not pass through walls, call the other parts and add the push to its velocity instead.
- `stop()` changes `Engine.time_scale`. In a multiplayer game leave it out.

## When the weapon lands

Seconds into the KayKit animations at which the sword is fastest, measured on the sword tip: slice diagonal 0.43, slice horizontal 0.27, stab 0.40, chop 0.60, two-handed chop 0.83, two-handed spin 0.73.

## Known limits

- Turn environment fog off or keep it thin: in the Compatibility renderer, fog showed the parry flash and the `ping_attack` mark as pale boxes.
- The explosion and fire bursts look yellow-white in the Compatibility renderer and orange in Forward+. The recording is Forward+.

## Sources

| Folder | Source | Commit |
| --- | --- | --- |
| `addons/kaykit` | Kay Lousberg, [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0), CC0: Knight, saved as a Godot scene | 672074b |
| `addons/kaykit` | Kay Lousberg, [KayKit Skeletons](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0), CC0: Skeleton Warrior and blade, saved as Godot scenes | 15b62b9 |

The effects are listed in [stylized_effects.md](stylized_effects.md). The knight and skeletons are only needed for the demo; `vfx/combat/` works without them.
