## A whole attack from one call: the effect at the attacker, whatever travels, and the hit
## on the enemy. Call it when the weapon starts its cut, about 0.1 s before it lands:
##
##   AttackVfx.strike("fire_slash", get_tree().current_scene, global_position,
##           enemy.global_position, func(point, direction): enemy.take_hit(25, direction))
##
## Both positions are at the feet. `on_hit` gets the point that was hit and the direction of
## the blow at the moment the effect reaches the enemy: deal damage and call
## HitReaction.play() there. The looks come from StylizedVfx.
class_name AttackVfx
extends RefCounted

## MELEE   an effect of the weapon, `ahead` metres in front of the attacker
## BOLT    flies to the enemy
## GROUND  runs over the ground to the enemy
## STRIKE  comes down on the enemy, or bursts from the ground under it
enum Kind { MELEE, BOLT, GROUND, STRIKE }

## fx: played at the attacker (MELEE, GROUND), or at the enemy's feet (STRIKE).
## hit: played on the enemy's body. delay: seconds from the effect to the hit.
const ATTACKS := {
	# No effect of its own: for a weapon that draws a WeaponTrail.
	"weapon": {"kind": Kind.MELEE, "fx": "", "size": 1.0, "ahead": 0.0, "delay": 0.1, "hit": "hit_steel", "hit_size": 1.4},
	"weapon_heavy": {"kind": Kind.MELEE, "fx": "", "size": 1.0, "ahead": 0.0, "delay": 0.1, "hit": "impact", "hit_size": 0.9},
	"slash": {"kind": Kind.MELEE, "fx": "slash_steel", "size": 1.9, "ahead": 0.8, "delay": 0.14, "hit": "hit_spark", "hit_size": 1.0},
	"feather_slash": {"kind": Kind.MELEE, "fx": "slash_feather", "size": 2.8, "ahead": 0.3, "delay": 0.14, "hit": "hit_spark", "hit_size": 1.0},
	"fire_slash": {"kind": Kind.MELEE, "fx": "fire_slash", "size": 1.9, "ahead": 0.5, "delay": 0.14, "hit": "fire_impact", "hit_size": 0.8},
	"claw": {"kind": Kind.MELEE, "fx": "claw", "tint": Color(1.0, 0.25, 0.2), "size": 1.5, "ahead": 0.6, "delay": 0.08, "hit": "hit_spark", "hit_size": 0.8},
	"thrust": {"kind": Kind.MELEE, "fx": "thrust", "size": 1.3, "ahead": 1.9, "delay": 0.06, "hit": "impact", "hit_size": 0.7},
	"wave": {"kind": Kind.BOLT, "bolt": "wave", "size": 1.2, "ahead": 1.0, "speed": 14.0},
	"fire_bolt": {"kind": Kind.BOLT, "bolt": "fire", "size": 1.0, "ahead": 1.2, "speed": 13.0},
	"dark_bolt": {"kind": Kind.BOLT, "bolt": "dark", "size": 1.0, "ahead": 1.2, "speed": 11.0},
	"laser": {"kind": Kind.BOLT, "bolt": "laser", "size": 3.0, "ahead": 1.2, "speed": 24.0},
	# The spikes reach 9 m at size 1 in about 0.45 s.
	"ice_spikes": {"kind": Kind.GROUND, "fx": "ice_spikes", "reach": 9.0, "delay": 0.4, "hit": "hit_ice", "hit_size": 1.0},
	"lightning": {"kind": Kind.STRIKE, "fx": "lightning_strike", "size": 1.0, "delay": 0.08, "hit": "hit_spark", "hit_size": 1.2},
	"explosion": {"kind": Kind.STRIKE, "fx": "blast", "size": 0.8, "delay": 0.05, "hit": "", "hit_size": 1.0},
	"ground_slam": {"kind": Kind.STRIKE, "fx": "ground_slam", "size": 1.0, "delay": 0.06, "hit": "", "hit_size": 1.0},
	"ice_burst": {"kind": Kind.STRIKE, "fx": "ice_burst", "size": 1.2, "delay": 0.06, "hit": "hit_ice", "hit_size": 1.0},
	"meteor": {"kind": Kind.STRIKE, "fx": "meteor", "size": 1.3, "delay": 0.45, "hit": "", "hit_size": 1.0},
}
const CHEST := 1.0


static func names() -> PackedStringArray:
	return PackedStringArray(ATTACKS.keys())


## Plays the attack and returns true, or false when `attack` is not in ATTACKS.
static func strike(attack: String, parent: Node, attacker: Vector3, enemy: Vector3, on_hit := Callable(), size := 1.0) -> bool:
	if not ATTACKS.has(attack):
		push_error("AttackVfx: unknown attack \"%s\". Known: %s" % [attack, ", ".join(names())])
		return false
	var entry: Dictionary = ATTACKS[attack]
	var chest := Vector3.UP * CHEST * size
	var body := enemy + chest
	var direction := body - (attacker + chest)
	direction = direction.normalized() if direction.length() > 0.01 else Vector3.FORWARD
	match entry["kind"]:
		Kind.BOLT:
			StylizedVfx.shoot(parent, attacker + chest + direction * entry["ahead"] * size, body,
					func(point: Vector3) -> void: _report(on_hit, point, direction),
					entry["speed"], entry["size"] * size, entry["bolt"])
			return true
		Kind.MELEE:
			var fx := null if entry["fx"] == "" else StylizedVfx.play(entry["fx"], parent, attacker + chest + direction * entry["ahead"] * size, direction, entry["size"] * size)
			if entry.has("tint"):
				StylizedVfx.tint(fx, entry["tint"])
		Kind.GROUND:
			StylizedVfx.play(entry["fx"], parent, attacker + direction * 0.8 * size, direction,
					maxf(attacker.distance_to(enemy), 1.0) / entry["reach"])
		Kind.STRIKE:
			StylizedVfx.play(entry["fx"], parent, enemy, Vector3.ZERO, entry["size"] * size)
	parent.create_tween().tween_callback(func() -> void:
		if entry["hit"] != "":
			var point: Vector3 = body - direction * 0.15 * size
			StylizedVfx.play(entry["hit"], parent, point, -direction, entry["hit_size"] * size)
		_report(on_hit, body, direction)).set_delay(entry["delay"])
	return true


static func _report(on_hit: Callable, point: Vector3, direction: Vector3) -> void:
	if on_hit.is_valid():
		on_hit.call(point, direction)
