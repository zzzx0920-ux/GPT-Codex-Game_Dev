## Afterimages of an animated character, for dashes and dodges, and a blink from one place to
## another.
##
##   BodyEcho.dash(player_body, 0.3)                       # while it dashes
##   await BodyEcho.blink(player, player_body, target)     # burn away, come back at target
##
## `body` is the node above the character's meshes. The echoes are copies of the meshes in
## the pose of that moment, drawn with Binbun's Status FX overlay (CC0); the blink is
## CINELUX's dissolve (MIT) in its void palette.
class_name BodyEcho
extends RefCounted

const LOOK := preload("res://addons/binbun_vfx_vol2/StatusFX/effects/overlay/shatter_overlay.tres")
const VOID := preload("res://addons/cinelux_fx/palettes/void_corruption.tres")
const EVERY := 0.08
const FADE := 0.26
const STRENGTH := 0.4


## Leaves an echo every EVERY seconds for `seconds`.
static func dash(body: Node3D, seconds := 0.3, color := Color(0.3, 0.7, 1.0)) -> void:
	var left := maxi(roundi(seconds / EVERY), 1)
	var tween := body.create_tween().set_loops(left)
	tween.tween_callback(func() -> void: leave(body, color))
	tween.tween_interval(EVERY)


## One echo of the pose `body` has now.
static func leave(body: Node3D, color := Color(0.3, 0.7, 1.0)) -> Node3D:
	var material: ShaderMaterial = LOOK.duplicate()
	material.set_shader_parameter("primary_color", color.lerp(Color.WHITE, 0.55))
	material.set_shader_parameter("secondary_color", color)
	material.set_shader_parameter("effect_amount", STRENGTH)
	var echo := Node3D.new()
	echo.name = "Echo"
	echo.top_level = true
	body.get_parent().add_child(echo)
	var headless := DisplayServer.get_name() == "headless"  # no skeleton to read there
	for mesh in _meshes(body):
		var copy := MeshInstance3D.new()
		copy.mesh = mesh.bake_mesh_from_current_skeleton_pose() if mesh.skin and not headless else mesh.mesh
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		echo.add_child(copy)
		copy.global_transform = mesh.global_transform
	var fade := echo.create_tween()
	fade.tween_method(func(amount: float) -> void: material.set_shader_parameter("effect_amount", amount), STRENGTH, 0.0, FADE)
	fade.tween_callback(echo.queue_free)
	return echo


## Dissolves `body`, moves `mover` (the character) to `to` and brings it back. `out` and
## `back` are the seconds of the two halves.
static func blink(mover: Node3D, body: Node3D, to: Vector3, out := 0.3, back := 0.3) -> void:
	var burns: Array[CineluxDissolve3D] = []
	for mesh in _meshes(body):
		var burn := CineluxDissolve3D.new()
		burn.palette = VOID
		burn.dissolve_time = out
		burn.spread_speed = 2.4 / out
		burn.flakes = 24
		burn.remains_mound = false
		burn.light_enabled = burns.is_empty()
		mesh.add_child(burn)
		burn.dissolve(body.global_position)
		burns.append(burn)
	await body.get_tree().create_timer(out).timeout
	if not is_instance_valid(mover):
		return
	mover.global_position = to
	for burn in burns:
		burn.restore(back)
	await mover.get_tree().create_timer(back).timeout
	for burn in burns:
		if is_instance_valid(burn):
			burn.reset()
			burn.queue_free()


static func _meshes(body: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if body is MeshInstance3D:
		out.append(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree() and mesh.mesh:
			out.append(mesh)
	return out
