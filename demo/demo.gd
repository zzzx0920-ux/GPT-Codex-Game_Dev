## Demo: the fire loops in the scene; hit sparks are spawned from code
## every second at a random spot to show VfxSpawner (one-shot, self-freeing).
extends Node3D

const HIT_SPARKS := preload("res://vfx/hit_sparks/hit_sparks.tscn")

@export var spawn_interval: float = 1.0

var _timer := 0.0


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= spawn_interval:
		_timer = 0.0
		var spot := Vector3(randf_range(1.0, 2.2), randf_range(0.6, 1.6), randf_range(-0.5, 0.5))
		VfxSpawner.spawn(HIT_SPARKS, self, spot)
