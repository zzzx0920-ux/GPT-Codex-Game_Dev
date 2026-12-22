## Plays Priyansh Singh's fiery slash: its shader runs from 0 to `duration` through `speed`,
## which the original demo leaves to an animation of your own.
extends Node3D

const SECONDS := 0.55

@onready var _mesh: MeshInstance3D = $Slash/MeshInstance3D


func play() -> void:
	var material: ShaderMaterial = _mesh.get_surface_override_material(0).duplicate()
	_mesh.set_surface_override_material(0, material)
	var length: float = material.get_shader_parameter("duration")
	material.set_shader_parameter("speed", 0.0)
	create_tween().tween_property(material, "shader_parameter/speed", length, SECONDS)
