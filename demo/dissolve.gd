## StylizedVfx.dissolve() burning a mesh away, and a shield that ripples where it is hit.
## Run with F6.
extends Node3D


func _ready() -> void:
	$Camera3D.look_at_from_position(Vector3(0, 1.6, 4.6), Vector3(0, 0.7, 0))
	var shield := StylizedVfx.play("shield", self, Vector3(1.4, 0.8, 0), Vector3.ZERO, 1.6)
	while is_inside_tree():
		var burn := StylizedVfx.dissolve($Body, $Body.global_position + Vector3(-0.3, 0.7, 0.3))
		for i in 4:
			await get_tree().create_timer(0.9).timeout
			var angle := randf() * TAU
			StylizedVfx.hit_shield(shield, shield.global_position + Vector3(cos(angle) * 0.4, sin(angle) * 0.4, 0.6))
		burn.restore(0.4)
		await get_tree().create_timer(1.0).timeout
		burn.queue_free()
