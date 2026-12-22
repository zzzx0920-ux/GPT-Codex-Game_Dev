## A KayKit character (CC0) with a health bar for demo/battle.tscn. Faces -Z like other
## Godot nodes; the model itself is drawn facing +Z.
class_name BattleFighter
extends Node3D

const BAR := """shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled;
uniform float left = 1.0;
uniform vec3 color : source_color = vec3(1.0, 0.3, 0.2);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 edge = step(vec2(0.02, 0.18), UV) * step(UV, vec2(0.98, 0.82));
	ALBEDO = mix(vec3(0.02), mix(vec3(0.12), color, step((UV.x - 0.02) / 0.96, left)), edge.x * edge.y);
}
"""

var health := 100
var player: AnimationPlayer
var _bar: ShaderMaterial
var _idle := "Idle"


static func create(model: String, idle: String, hidden: Array[String], color: Color) -> BattleFighter:
	var fighter := BattleFighter.new()
	fighter._idle = idle
	var body: Node3D = load(model).instantiate()
	body.name = "Body"
	body.rotation.y = PI
	fighter.add_child(body)
	for part in hidden:
		(body.find_child(part, true, false) as Node3D).hide()
	fighter.player = body.find_child("AnimationPlayer", true, false)
	var quad := MeshInstance3D.new()
	quad.name = "Bar"
	quad.mesh = QuadMesh.new()
	quad.mesh.size = Vector2(1.1, 0.12)
	quad.position.y = 2.75
	fighter._bar = ShaderMaterial.new()
	fighter._bar.shader = Shader.new()
	fighter._bar.shader.code = BAR
	fighter._bar.render_priority = 5
	fighter._bar.set_shader_parameter("color", color)
	quad.material_override = fighter._bar
	fighter.add_child(quad)
	return fighter


## Puts a weapon model in the right hand.
func hold(weapon: String) -> void:
	var slot := BoneAttachment3D.new()
	find_child("Skeleton3D", true, false).add_child(slot)
	slot.bone_name = "handslot.r"
	slot.add_child(load(weapon).instantiate())


func act(animation: String, speed := 1.0, then_idle := true) -> void:
	player.stop(true)
	player.play(animation, 0.08, speed)
	if then_idle:
		player.queue(_idle)


func idle() -> void:
	player.play(_idle, 0.2)
	player.get_animation(_idle).loop_mode = Animation.LOOP_LINEAR


func face(point: Vector3) -> void:
	var flat := Vector3(point.x, global_position.y, point.z)
	if flat.distance_to(global_position) > 0.01:
		look_at(flat)


func take_hit(damage: int, direction: Vector3, power := 1.0) -> void:
	health = maxi(health - damage, 0)
	create_tween().tween_method(func(value: float) -> void: _bar.set_shader_parameter("left", value),
			_bar.get_shader_parameter("left") if _bar.get_shader_parameter("left") != null else 1.0, health / 100.0, 0.15)
	HitReaction.play(self, direction, damage, power)
	if health == 0:
		die(direction)
	else:
		act("Hit_B" if power > 1.2 else "Hit_A")


## Falls, burns to ash from the side that was hit, and leaves.
func die(direction: Vector3) -> void:
	act("Death_A", 1.0, false)
	$Bar.hide()
	await get_tree().create_timer(0.5).timeout
	var lit := false
	for mesh: MeshInstance3D in $Body.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree():
			var burn := StylizedVfx.dissolve(mesh, global_position + Vector3.UP * 0.4 - direction * 0.8)
			burn.flakes = 30  # the character has ten parts: share the flakes, light it once
			burn.light_enabled = not lit
			lit = true
	await get_tree().create_timer(0.8).timeout
	remove_from_group("enemy")  # the camera lets go of it
	await get_tree().create_timer(2.2).timeout
	queue_free()
