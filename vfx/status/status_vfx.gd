## A lasting condition on a character: the body takes the colour of the status, and the aura
## of it rises. Give it the node above the character's meshes. Free the returned node, or
## call stop(), to end it early.
##
##   StatusVfx.apply(enemy, "poison", 4.0)
##   StatusVfx.apply(enemy, "frost", 2.0, 1.2)   # size: 1 fits a character 1.8 m tall
##
## Looks: Binbun's Status FX body overlay (CC0) and maneki-vfx's body aura (MIT).
class_name StatusVfx
extends Node3D

const OVERLAY := preload("res://addons/binbun_vfx_vol2/StatusFX/effects/overlay/shatter_overlay.tres")

## aura: a StylizedVfx effect. light, deep: the overlay's rim and body. amount: how much of
## the body it covers.
const STATUSES := {
	"poison": {"aura": "aura_poison", "light": Color(0.75, 1.0, 0.35), "deep": Color(0.12, 0.5, 0.08), "amount": 0.75},
	"burn": {"aura": "aura_burn", "light": Color(1.0, 0.75, 0.25), "deep": Color(0.9, 0.2, 0.04), "amount": 0.8},
	"frost": {"aura": "aura_frost", "light": Color(0.85, 0.97, 1.0), "deep": Color(0.25, 0.6, 0.95), "amount": 1.0},
	"curse": {"aura": "aura_curse", "light": Color(0.85, 0.5, 1.0), "deep": Color(0.25, 0.06, 0.5), "amount": 0.85},
}
const FADE := 0.25

var status := ""
var _material: ShaderMaterial
var _meshes: Array[MeshInstance3D] = []


static func apply(body: Node3D, name: String, seconds := 3.0, size := 1.0) -> StatusVfx:
	if not STATUSES.has(name):
		push_error("StatusVfx: unknown status \"%s\". Known: %s" % [name, ", ".join(STATUSES.keys())])
		return null
	var entry: Dictionary = STATUSES[name]
	var fx := StatusVfx.new()
	fx.status = name
	fx.name = "Status" + name.to_pascal_case()
	body.add_child(fx)
	StylizedVfx.play(entry["aura"], fx, fx.global_position, Vector3.ZERO, size)
	fx._cover(body, entry)
	if seconds > 0.0:
		fx.create_tween().tween_callback(fx.stop).set_delay(seconds)
	return fx


func stop() -> void:
	var fade := create_tween()
	fade.tween_method(_set_amount, _material.get_shader_parameter("effect_amount"), 0.0, FADE)
	fade.tween_callback(queue_free)


func _cover(body: Node3D, entry: Dictionary) -> void:
	_material = OVERLAY.duplicate()
	_material.set_shader_parameter("primary_color", entry["light"])
	_material.set_shader_parameter("secondary_color", entry["deep"])
	var meshes := body.find_children("*", "MeshInstance3D", true, false)
	if body is MeshInstance3D:
		meshes.append(body)
	for mesh: MeshInstance3D in meshes:
		if not is_ancestor_of(mesh):
			mesh.material_overlay = _material
			_meshes.append(mesh)
	_set_amount(0.0)
	create_tween().tween_method(_set_amount, 0.0, entry["amount"], FADE)


func _set_amount(amount: float) -> void:
	_material.set_shader_parameter("effect_amount", amount)


func _exit_tree() -> void:
	for mesh in _meshes:
		if is_instance_valid(mesh) and mesh.material_overlay == _material:
			mesh.material_overlay = null
