## Runs the ice spike demo (godot-ice-spike-vfx, MIT) as an effect: the spikes run along
## this node's -Z. The demo's own camera, light, ground, screen flash and key press are
## left out.
extends "res://addons/frost_lance/scripts/FrostLanceExperiment.gd"


func _ready() -> void:
	super()
	rng.randomize()


func play() -> void:
	_spawn_cast()


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _setup_environment() -> void:
	world_environment.environment = Environment.new()  # the demo's next line reads it
	directional_light.free()


func _setup_ground() -> void:
	world_environment.free()
	ground.free()


func _setup_camera() -> void:
	camera.free()


func _update_debug_label() -> void:
	pass
