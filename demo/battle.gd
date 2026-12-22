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

var _knight: BattleFighter
var _focus := Vector3.ZERO

@onready var _camera: Camera3D = $Camera3D
@onready var _name: Label = $Title/Name


func _ready() -> void:
	_knight = BattleFighter.create(KNIGHT, "Idle", ["1H_Sword_Offhand", "2H_Sword", "Badge_Shield", "Rectangle_Shield", "Spike_Shield"], Color(0.3, 0.85, 0.35))
	add_child(_knight)
	_knight.position = Vector3(-2.6, 0, 0)
	_knight.face(Vector3.RIGHT * 5.0)
	_knight.idle()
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
	# 1. Sword combo
	var enemy := _spawn(Vector3(2.2, 0, 0))
	await _wait(0.9)
	await _attack("slash", "1H_Melee_Attack_Slice_Diagonal", enemy, 22)
	await _attack("feather_slash", "1H_Melee_Attack_Slice_Horizontal", enemy, 26)
	await _attack("thrust", "1H_Melee_Attack_Stab", enemy, 52, 1.6)
	await _wait(0.9)

	# 2. Ranged
	enemy = _spawn(Vector3(5.6, 0, 0))
	await _wait(0.8)
	await _attack("wave", "1H_Melee_Attack_Slice_Horizontal", enemy, 18)
	await _attack("fire_bolt", "Spellcast_Shoot", enemy, 22)
	await _attack("dark_bolt", "Spellcast_Shoot", enemy, 24)
	await _attack("ice_spikes", "1H_Melee_Attack_Chop", enemy, 36, 1.8)
	await _wait(2.6)

	# 3. The enemy strikes first and is parried
	enemy = _spawn(Vector3(4.6, 0, 0))
	await _wait(0.8)
	await _parried(enemy)
	await _attack("fire_slash", "1H_Melee_Attack_Slice_Diagonal", enemy, 45, 1.2)
	await _attack("claw", "1H_Melee_Attack_Slice_Horizontal", enemy, 55, 1.6)
	await _wait(0.9)

	# 4. Three at once
	var group: Array[BattleFighter] = [_spawn(Vector3(3.4, 0, 0.9)), _spawn(Vector3(4.4, 0, -1.2)), _spawn(Vector3(5.6, 0, 0.5))]
	await _wait(0.9)
	await _attack_all("lightning", "Spellcast_Raise", group, 45, 0.12)
	await _attack_all("explosion", "Spellcast_Shoot", group, 60, 0.08)
	await _wait(0.5)

	_name.text = "level_up"
	_knight.act("Cheer")
	var loot := StylizedVfx.play("loot_legendary", self, _knight.global_position + Vector3(2.0, 0.05, 0.6), Vector3.ZERO, 1.6)
	StylizedVfx.play("level_up", self, _knight.global_position + Vector3.UP * 1.1, Vector3.ZERO, 1.6)
	await _wait(2.0)
	loot.queue_free()
	_knight.act("Running_A", 1.0, false)
	await _move(_knight, Vector3(-2.6, 0, 0), 0.7)
	_knight.face(Vector3.RIGHT * 5.0)
	_knight.idle()


## Walks into reach when the attack needs it, then plays the animation and calls the effect
## when the weapon gets there.
func _attack(attack: String, animation: String, enemy: BattleFighter, damage: int, power := 1.0) -> void:
	var melee: bool = AttackVfx.ATTACKS[attack]["kind"] == AttackVfx.Kind.MELEE
	_knight.face(enemy.global_position)
	if melee and _knight.global_position.distance_to(enemy.global_position) > 2.6:
		_knight.act("Running_B", 1.4, false)
		await _move(_knight, enemy.global_position - _toward(_knight, enemy) * 2.2, 0.3)
	_name.text = attack
	_knight.act(animation)
	await _wait(IMPACT[animation] - (LEAD if melee else 0.0))
	AttackVfx.strike(attack, self, _knight.global_position, enemy.global_position,
			func(_point: Vector3, direction: Vector3) -> void: enemy.take_hit(damage, direction, power))
	await _wait(0.75 if melee else 1.0)


## One animation, one strike per enemy, `gap` seconds apart.
func _attack_all(attack: String, animation: String, enemies: Array[BattleFighter], damage: int, gap: float) -> void:
	_knight.face(enemies[1].global_position)
	_name.text = "%s x %d" % [attack, enemies.size()]
	_knight.act(animation)
	await _wait(IMPACT[animation])
	for enemy in enemies:
		AttackVfx.strike(attack, self, _knight.global_position, enemy.global_position,
				func(_point: Vector3, direction: Vector3) -> void: enemy.take_hit(damage, direction, 1.4))
		await _wait(gap)
	await _wait(1.0)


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
