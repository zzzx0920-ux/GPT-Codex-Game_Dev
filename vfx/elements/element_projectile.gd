## Self-moving projectile used by ElementVfx.launch() and the test scene: flies from
## its start to `target` at `speed`, then plays the hit preset there. In a real game
## you normally keep your own projectile and only attach the flight preset to it.
class_name ElementProjectile
extends Node3D

signal arrived(position: Vector3)

var target := Vector3.ZERO
var speed := 9.0
var hit_scene: PackedScene
var arc_height := 0.0

var _flight: ElementFlight
var _start := Vector3.ZERO
var _t := 0.0
var _duration := 1.0


func setup(flight_scene: PackedScene, p_hit_scene: PackedScene, from: Vector3, to: Vector3, p_speed: float, p_arc := 0.0) -> void:
	hit_scene = p_hit_scene
	target = to
	speed = p_speed
	arc_height = p_arc
	_start = from
	_duration = maxf(from.distance_to(to) / maxf(speed, 0.01), 0.05)
	_flight = flight_scene.instantiate()
	add_child(_flight)


func _ready() -> void:
	global_position = _start


func _physics_process(delta: float) -> void:
	_t = minf(_t + delta / _duration, 1.0)
	var p := _start.lerp(target, _t) + Vector3.UP * sin(PI * _t) * arc_height
	var dir := p - global_position
	if dir.length_squared() > 1e-6:
		look_at(global_position + dir, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.FORWARD)
	global_position = p
	if _t >= 1.0:
		set_physics_process(false)
		arrived.emit(target)
		if hit_scene:
			VfxSpawner.spawn(hit_scene, get_parent(), target)
		_flight.reparent(get_parent())
		_flight.stop()
		queue_free()
