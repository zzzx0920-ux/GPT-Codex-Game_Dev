## Demo: a looping campfire; every second a hit impact, a sword slash or a
## MOBA-style ground blast (enemy red / ally blue) is
## spawned from code with VfxSpawner (one-shot, self-freeing). The camera orbits
## so you can see the effects from every side.
extends Node3D

const HIT_IMPACT := preload("res://vfx/hit_impact/hit_impact.tscn")
const SLASH := preload("res://vfx/slash/slash.tscn")
const GROUND_BLAST := preload("res://vfx/ground_blast/ground_blast.tscn")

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
		match _count % 3:
			0:
				VfxSpawner.spawn(SLASH, self, Vector3(0.9, 0.2, 0.0)).scale = Vector3.ONE * 0.5
			1:
				VfxSpawner.spawn(HIT_IMPACT, self, spot)
			2:
				var blast := GROUND_BLAST.instantiate()
				blast.radius = 0.9
				# Alternate enemy red / ally blue to show team colours.
				blast.team_color = Color(1.0, 0.28, 0.2) if (_count / 3) % 2 == 0 else Color(0.25, 0.6, 1.0)
				add_child(blast)
				blast.position = Vector3(1.1, 0.0, -0.4)
