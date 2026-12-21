## Looping flight visuals for a projectile. Parent it to anything that moves
## (a Dragonfly projectile, a RigidBody3D, a PathFollow3D); it faces its parent's -Z.
## On impact call stop(): the core and glow vanish at once, the trail stops emitting
## and the node frees itself after the trail has faded, so nothing pops.
class_name ElementFlight
extends Node3D

signal faded

@export var free_after_stop := true


func stop() -> void:
	var longest := 0.0
	for child in get_children():
		if child is GPUParticles3D:
			child.emitting = false
			if child.name == "Glow":
				child.visible = false
			else:
				longest = maxf(longest, child.lifetime)
		elif child is MeshInstance3D or child is Light3D:
			child.visible = false
	# Keep the trail where it is in the world while it fades.
	var keep := global_transform
	top_level = true
	global_transform = keep
	await get_tree().create_timer(longest + 0.05).timeout
	faded.emit()
	if free_after_stop:
		queue_free()
