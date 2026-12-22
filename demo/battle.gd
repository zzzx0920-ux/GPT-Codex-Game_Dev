## A knight fights skeletons with the effects of this repository: every attack is one
## AttackVfx.strike() call, every reaction one HitReaction.play(). Run with F6.
extends Node3D

const KNIGHT := "res://addons/kaykit/knight.scn"
const SKELETON := "res://addons/kaykit/skeleton_warrior.scn"
const BLADE := "res://addons/kaykit/skeleton_blade.scn"

## Seconds into each animation at which the weapon reaches the enemy (measured on the
## sword tip).
const IMPACT := {
	"1H_Melee_Attack_Slice_Diagonal": 0.4, "1H_Melee_Attack_Slice_Horizontal": 0.23, "1H_Melee_Attack_Stab": 0.37,
	"1H_Melee_Attack_Chop": 0.56, "Spellcast_Shoot": 0.28, "Spellcast_Raise": 0.4,
}

## The effect of a melee swing starts this much before the blow lands.
const LEAD := 0.1
const THROUGH := 0.07

var _knight: BattleFighter
var _trail: WeaponTrail
var _focus := Vector3.ZERO

@onready var _camera: Camera3D = $Camera3D
@onready var _name: Label = $Title/Name


func _ready() -> void:
	_knight = BattleFighter.create(KNIGHT, "Idle", ["1H_Sword_Offhand", "2H_Sword", "Badge_Shield", "Rectangle_Shield", "Spike_Shield"], Color(0.3, 0.85, 0.35))
	add_child(_knight)
	_knight.position = Vector3(-2.6, 0, 0)
	_knight.face(Vector3.RIGHT * 5.0)
	_knight.idle()
	_trail = WeaponTrail.on_bone(_knight.find_child("Skeleton3D", true, false), "handslot.r", Vector3(0, 0.25, 0), Vector3(0, 1.3, 0))
	_place_camera(1.0)
	while is_inside_tree():
		await _fight()


func _process(delta: float) -> void:
	_place_camera(1.0 - exp(-3.0 * delta))


func _place_camera(weight: float) -> void:
	var left := _knight.global_position.x
	var right := left + 1.5
	for enemy: BattleFighter in get_tree().get_nodes_in_group("enemy"):
		right = maxf(right, enemy.global_position.x)
	# x: the middle of the fight, y: how wide it is
	_focus = _focus.lerp(Vector3((left + right) * 0.5, right - left, 0.0), weight)
	var middle := Vector3(_focus.x, 1.05, 0.0)
	var distance := 4.2 + _focus.y * 0.55
	_camera.look_at_from_position(middle + Vector3(0.12, 0.27, 1.0) * distance, middle)


func _fight() -> void:
	# 1. Sword combo: the trail comes off the real blade
	var enemy := _spawn(Vector3(2.2, 0, 0))
	await _wait(0.9)
	await _attack("weapon", "1H_Melee_Attack_Slice_Diagonal", enemy, 18)
	await _attack("weapon", "1H_Melee_Attack_Slice_Horizontal", enemy, 22)
	_trail.look_like("crescent")
	await _attack("weapon_heavy", "1H_Melee_Attack_Chop", enemy, 60, 1.8)
	await _wait(1.4)

	# 2. Ranged, and the status each element leaves
	enemy = _spawn(Vector3(5.8, 0, 0))
	await _wait(0.8)
	await _attack("wave", "1H_Melee_Attack_Slice_Horizontal", enemy, 12)
	await _attack("fire_bolt", "Spellcast_Shoot", enemy, 16, 1.0, "burn")
	await _attack("dark_bolt", "Spellcast_Shoot", enemy, 18, 1.0, "curse")
	await _attack("ice_burst", "Spellcast_Raise", enemy, 24, 1.3, "frost")
	await _wait(0.6)

	# 3. Dash in and finish it
	_name.text = "BodyEcho.dash()"
	_knight.act("Running_B", 1.6, false)
	BodyEcho.dash(_knight.get_node("Body"), 0.32)
	await _move(_knight, enemy.global_position - _toward(_knight, enemy) * 2.2, 0.32)
	await _attack("ground_slam", "1H_Melee_Attack_Chop", enemy, 40, 2.0)
	await _wait(1.6)

	# 4. The enemy strikes first and is parried; blink behind it
	enemy = _spawn(Vector3(4.6, 0, 0))
	await _wait(0.8)
	await _parried(enemy)
	_name.text = "BodyEcho.blink()"
	_knight.idle()
	await BodyEcho.blink(_knight, _knight.get_node("Body"), enemy.global_position + _toward(_knight, enemy) * 2.2, 0.3, 0.25)
	_trail.look_like("feather")
	await _attack("fire_slash", "1H_Melee_Attack_Slice_Diagonal", enemy, 45, 1.2)
	await _attack("claw", "1H_Melee_Attack_Slice_Horizontal", enemy, 55, 1.6)
	await _wait(0.9)

	# 5. Three at once
	_knight.face(_knight.global_position + Vector3.RIGHT * 5.0)
	var group: Array[BattleFighter] = [_spawn(Vector3(3.0, 0, 0.9)), _spawn(Vector3(4.4, 0, -1.2)), _spawn(Vector3(5.6, 0, 0.5))]
	await _wait(0.9)
	_name.text = "StylizedVfx.chain()"
	_knight.act("Spellcast_Raise")
	await _wait(IMPACT["Spellcast_Raise"] - 0.1)
	var points := PackedVector3Array([_knight.global_position + Vector3(0.4, 1.7, 0.2)])
	for target in group:
		points.append(target.global_position + Vector3.UP * 1.1)
	StylizedVfx.chain(self, points, func(hop: int) -> void:
		StylizedVfx.play("hit_steel", self, points[hop], Vector3.LEFT, 1.4)
		group[hop - 1].take_hit(30, points[hop] - points[hop - 1]))
	await _wait(1.2)
	for target in group:
		StatusVfx.apply(target.get_node("Body"), "poison", 1.2, 1.2)
	_name.text = "StatusVfx.apply(\"poison\")"
	await _wait(1.3)
	_name.text = "meteor"
	_knight.act("Spellcast_Shoot")
	await _wait(IMPACT["Spellcast_Shoot"])
	var middle := (group[0].global_position + group[1].global_position + group[2].global_position) / 3.0
	AttackVfx.strike("meteor", self, _knight.global_position, middle, func(_point: Vector3, _direction: Vector3) -> void:
		for target in group:
			target.take_hit(80, target.global_position - middle, 1.4))
	await _wait(1.6)
	await _wait(1.0)

	# 6. Recover
	_name.text = "heal"
	StylizedVfx.play("heal", self, _knight.global_position, Vector3.ZERO, 1.2)
	await _wait(1.4)
	_name.text = "level_up_beam, coins"
	_knight.act("Cheer")
	StylizedVfx.play("level_up_beam", self, _knight.global_position, Vector3.ZERO, 1.1)
	StylizedVfx.play("coins", self, _knight.global_position + Vector3(1.8, 0.1, 0.6), Vector3.ZERO, 1.3)
	await _wait(2.2)
	_knight.act("Running_A", 1.0, false)
	await _move(_knight, Vector3(-2.6, 0, 0), 0.7)
	_knight.face(Vector3.RIGHT * 5.0)
	_knight.idle()


## Walks into reach when the attack needs it, then plays the animation and calls the effect
## when the weapon gets there.
func _attack(attack: String, animation: String, enemy: BattleFighter, damage: int, power := 1.0, status := "") -> void:
	var melee: bool = AttackVfx.ATTACKS[attack]["kind"] == AttackVfx.Kind.MELEE
	_knight.face(enemy.global_position)
	if melee and _knight.global_position.distance_to(enemy.global_position) > 2.6:
		_knight.act("Running_B", 1.4, false)
		await _move(_knight, enemy.global_position - _toward(_knight, enemy) * 2.2, 0.3)
	_name.text = attack if status == "" else "%s, StatusVfx \"%s\"" % [attack, status]
	_knight.act(animation)
	if animation.begins_with("1H_Melee"):
		_trail.swing(IMPACT[animation] + 0.2)
	# With a real trail the hit has to wait until the blade is through the enemy.
	var by_blade := attack.begins_with("weapon")
	await _wait(IMPACT[animation] - (LEAD if melee else 0.0) + (THROUGH if by_blade else 0.0))
	if by_blade:
		_trail.throw_sparks()
	AttackVfx.strike(attack, self, _knight.global_position, enemy.global_position,
			func(_point: Vector3, direction: Vector3) -> void: 
				enemy.take_hit(damage, direction, power)
				if status != "" and enemy.health > 0:
					StatusVfx.apply(enemy.get_node("Body"), status, 1.0, 1.2))
	await _wait(0.75 if melee else 1.0)


func _parried(enemy: BattleFighter) -> void:
	_name.text = "GroundWarning + parry"
	var toward := _toward(enemy, _knight)
	GroundWarning.warn(self, "cone", enemy.global_position, toward, 4.2, 0.9)
	enemy.act("Taunt")
	await _wait(0.55)
	enemy.act("Running_B", 1.6, false)
	_knight.act("Blocking", 1.0, false)
	await _move(enemy, _knight.global_position - toward * 2.0, 0.3)
	enemy.act("1H_Melee_Attack_Chop", 1.5)
	await _wait(IMPACT["1H_Melee_Attack_Chop"] / 1.5)
	_knight.act("Block_Hit")
	var clash := _knight.global_position - toward * 0.8 + Vector3.UP * 1.1
	StylizedVfx.play("parry", self, clash, -toward, 1.4)
	HitReaction.stop(get_tree(), 0.12)
	HitReaction.shake(_camera, 0.12)
	enemy.act("Hit_B")
	HitReaction.push(enemy, -toward, 0.9)
	await _wait(0.7)


func _spawn(at: Vector3) -> BattleFighter:
	var enemy := BattleFighter.create(SKELETON, "Idle_Combat", [], Color(1.0, 0.3, 0.2))
	enemy.add_to_group("enemy")
	add_child(enemy)
	enemy.hold(BLADE)
	enemy.global_position = Vector3(_knight.global_position.x, 0, 0) + at
	enemy.face(_knight.global_position)
	enemy.act("Spawn_Ground", 1.6)
	StylizedVfx.play("step_dust", self, enemy.global_position, Vector3.ZERO, 3.0)
	_name.text = ""
	return enemy


func _move(fighter: BattleFighter, to: Vector3, seconds: float) -> void:
	fighter.face(to)
	StylizedVfx.play("step_dust", self, fighter.global_position, Vector3.ZERO, 2.0)
	var tween := create_tween()
	tween.tween_property(fighter, "global_position", Vector3(to.x, 0.0, to.z), seconds)
	await tween.finished


func _toward(from: BattleFighter, to: BattleFighter) -> Vector3:
	return (to.global_position - from.global_position).normalized()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
