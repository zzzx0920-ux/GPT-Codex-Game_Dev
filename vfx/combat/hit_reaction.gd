## What an enemy does when it is hit: flashes white, is pushed back, shows the damage, and
## the game stops for a few frames while the camera shakes.
##
##   HitReaction.play(enemy, direction, 25)
##   HitReaction.play(boss, direction, 80, 2.0)   # power: push, stop and shake
##
## `body` is the node that is moved; every mesh below it flashes.
class_name HitReaction
extends RefCounted

const FLASH_TIME := 0.05
const PUSH := 0.35
const PUSH_TIME := 0.18
const STOP_TIME := 0.05
const STOP_SPEED := 0.05
const SHAKE := 0.05

static var _white: StandardMaterial3D
static var _stops := 0


static func play(body: Node3D, direction: Vector3, damage := 0, power := 1.0) -> void:
	flash(body)
	push(body, direction, PUSH * power)
	if damage > 0:
		number(body.get_parent(), body.global_position + Vector3.UP * 2.3, damage, power)
	stop(body.get_tree(), STOP_TIME * power)
	shake(body.get_viewport().get_camera_3d(), SHAKE * power)


static func flash(body: Node3D) -> void:
	if _white == null:
		_white = StandardMaterial3D.new()
		_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# Forward+ and Mobile blend in linear light, where the same alpha looks much whiter.
		_white.albedo_color = Color(1, 1, 1, 0.3 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0.1)
	var meshes := body.find_children("*", "MeshInstance3D", true, false)
	if body is MeshInstance3D:
		meshes.append(body)
	for mesh: MeshInstance3D in meshes:
		if mesh.material_overlay == null:
			mesh.material_overlay = _white
	body.create_tween().tween_callback(func() -> void:
		for mesh: MeshInstance3D in meshes:
			if is_instance_valid(mesh) and mesh.material_overlay == _white:
				mesh.material_overlay = null).set_delay(FLASH_TIME)


static func push(body: Node3D, direction: Vector3, distance: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z).normalized() * distance
	body.create_tween().tween_property(body, "global_position", flat, PUSH_TIME).as_relative() \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


static func number(parent: Node, position: Vector3, damage: int, power := 1.0) -> void:
	var label := Label3D.new()
	label.text = str(damage)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.font_size = 96
	label.outline_size = 28
	label.pixel_size = 0.004 * (0.8 + 0.35 * power)
	label.modulate = Color(1.0, 0.95, 0.75) if power < 1.5 else Color(1.0, 0.62, 0.15)
	parent.add_child(label)
	label.global_position = position + Vector3(randf_range(-0.25, 0.25), 0.0, 0.0)
	label.scale = Vector3.ONE * 1.6
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.12).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", 0.6, 0.7).as_relative().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.2)
	tween.tween_callback(label.queue_free)


## Hit stop: slows the whole game for `seconds` of real time.
static func stop(tree: SceneTree, seconds: float) -> void:
	_stops += 1
	Engine.time_scale = STOP_SPEED
	tree.create_timer(seconds, true, false, true).timeout.connect(func() -> void:
		_stops -= 1
		if _stops == 0:
			Engine.time_scale = 1.0)


static func shake(camera: Camera3D, strength: float) -> void:
	if camera == null:
		return
	var tween := camera.create_tween()
	for i in 5:
		var left := strength * (1.0 - i / 5.0)
		tween.tween_property(camera, "h_offset", randf_range(-left, left), 0.03)
		tween.parallel().tween_property(camera, "v_offset", randf_range(-left, left), 0.03)
	tween.tween_property(camera, "h_offset", 0.0, 0.04)
	tween.parallel().tween_property(camera, "v_offset", 0.0, 0.04)
