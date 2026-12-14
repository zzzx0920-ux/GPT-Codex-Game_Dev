## Spawns a VFX scene at a position and frees it when it finishes.
##
##   VfxSpawner.spawn(preload("res://vfx/hit_impact/hit_impact.tscn"), self, global_position)
##
## Every GPUParticles3D / CPUParticles3D in the effect is switched to one-shot
## and restarted. When all of them have finished, the effect root is freed,
## so one-shot effects never leak nodes.
class_name VfxSpawner
extends RefCounted


static func spawn(scene: PackedScene, parent: Node, position: Vector3) -> Node3D:
	var effect := scene.instantiate() as Node3D
	if effect == null:
		push_error("VfxSpawner: scene root must be a Node3D")
		return null
	if effect.has_method("play") and effect.has_signal("finished"):
		# Script-driven effects (e.g. GroundBlast) time and free themselves.
		parent.add_child(effect)
		effect.global_position = position
		return effect
	parent.add_child(effect)
	effect.global_position = position
	var emitters: Array = []  # untyped: one_shot/restart/finished are on the particle classes
	_collect_emitters(effect, emitters)
	if emitters.is_empty():
		return effect
	var remaining := [emitters.size()]  # boxed so the lambda can change it
	for emitter in emitters:
		emitter.one_shot = true
		emitter.restart()
		emitter.finished.connect(func() -> void:
			remaining[0] -= 1
			if remaining[0] <= 0 and is_instance_valid(effect):
				effect.queue_free()
		, CONNECT_ONE_SHOT)
	return effect


static func _collect_emitters(node: Node, out: Array) -> void:
	if node is GPUParticles3D or node is CPUParticles3D:
		out.append(node)
	for child in node.get_children():
		_collect_emitters(child, out)
