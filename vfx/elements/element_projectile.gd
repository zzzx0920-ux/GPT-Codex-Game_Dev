## Fires one published projectile preset at a point and reports when it lands.
## Created by ElementVfx.launch(). Connect `arrived` for damage; it is emitted once.
class_name ElementProjectile
extends Node3D

signal arrived(position: Vector3)

const PRESETS := {
	ElementVfx.Element.WATER: "res://addons/undalux_fx/presets/3d/projectile_bolt.tscn",
	ElementVfx.Element.FIRE: "res://addons/pyrolux_fx/presets/3d/fireball_small.tscn",
	ElementVfx.Element.VOID: "res://addons/glyphlux_fx/presets/3d/dark_bolt_orb.tscn",
	ElementVfx.Element.ICE: "res://addons/glacilux_fx/presets/3d/projectile_ice_lance.tscn",
	ElementVfx.Element.LIGHTNING: "res://addons/arcflux_fx/presets/3d/bolt_blue.tscn",
}
## The packs draw their projectiles at different sizes; this evens them out at size 1.
const PRESET_SCALE := {ElementVfx.Element.WATER: 2.0}
## Seconds the node stays after landing, so trails and built-in splashes can fade.
const LINGER := 2.5

var element := ElementVfx.Element.WATER
var target := Vector3.ZERO
var speed := 0.0
var size := 1.0

var _start := Vector3.ZERO
var _landed := false


func setup(p_element: ElementVfx.Element, from: Vector3, to: Vector3, p_speed: float, p_size: float) -> void:
	element = p_element
	_start = from
	target = to
	speed = p_speed
	size = p_size


func _ready() -> void:
	global_position = _start
	var shot: Node3D = load(PRESETS[element]).instantiate()
	if "autoplay" in shot:
		shot.autoplay = false
	if speed > 0.0 and "speed" in shot:
		shot.speed = speed
		if shot is GlaciluxProjectile3D:
			shot.speed /= size  # this one multiplies speed by its scale
	shot.scale = Vector3.ONE * size * PRESET_SCALE.get(element, 1.0)
	var aim := target
	if shot is GlaciluxProjectile3D:
		shot.use_raycast = false  # land on `target`, like the other elements
		shot.impact_preset = ""
		# The lance is drawn ahead of its flight point: stop when the tip arrives.
		var to_target := target - _start
		aim -= to_target.normalized() * minf(shot.body_length * size, to_target.length() * 0.5)
		if speed > 0.0 and to_target.length() > 0.0:
			# Shorter path, same travel time: `arrived` stays on the requested speed.
			shot.speed *= _start.distance_to(aim) / to_target.length()
	elif shot is GlyphluxBolt3D:
		shot.draw_hit = false
	add_child(shot)
	if shot.has_signal(&"hit"):
		# The packs emit different arguments (point; point, normal; ...).
		shot.connect(&"hit", _land.unbind(_hit_argument_count(shot)))
	if shot is ArcfluxBolt3D:
		shot.strike(_start, target)
		get_tree().create_timer(shot.leader_time).timeout.connect(_land)
	elif shot is PyroluxFireball3D:
		shot.launch(_start, aim)
	else:
		shot.fire_at(aim)


func _hit_argument_count(shot: Node) -> int:
	for s in shot.get_signal_list():
		if s["name"] == "hit":
			return s["args"].size()
	return 0


func _land() -> void:
	if _landed:
		return
	_landed = true
	arrived.emit(target)
	# Water and fire burst on their own; the others get their hit scene.
	if element in [ElementVfx.Element.VOID, ElementVfx.Element.ICE, ElementVfx.Element.LIGHTNING]:
		var burst := ElementVfx.hit(element, get_parent(), target)
		burst.scale = Vector3.ONE * size
	get_tree().create_timer(LINGER).timeout.connect(queue_free)
