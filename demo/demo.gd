## Demo: a looping 3D toon fire; every second a hit impact or a sword slash is
## spawned from code with VfxSpawner (one-shot, self-freeing). The camera orbits
## so you can see the effects are real 3D meshes, not flat sprites.
extends Node3D

const HIT_IMPACT := preload("res://vfx/hit_impact/hit_impact.tscn")
const SLASH := preload("res://vfx/slash/slash.tscn")

@export var spawn_interval: float = 1.0
@export var orbit_speed: float = 0.35
@export var orbit_radius: float = 1.9
@export var orbit_height: float = 0.7
@export var orbit_center := Vector3(0.65, 0.6, 0.0)

var _timer := 0.0
var _angle := 0.0
var _count := 0

@onready var _camera: Camera3D = $Camera3D


func _process(delta: float) -> void:
	_angle += orbit_speed * delta
	_camera.position = orbit_center + Vector3(sin(_angle) * orbit_radius, orbit_height, cos(_angle) * orbit_radius)
	_camera.look_at(orbit_center)

	_timer += delta
	if _timer >= spawn_interval:
		_timer = 0.0
		_count += 1
		var spot := Vector3(1.3, 0.7, 0.0)
		VfxSpawner.spawn(SLASH if _count % 2 == 0 else HIT_IMPACT, self, spot)
