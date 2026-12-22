## A trail drawn by a real weapon: it follows the blade through whatever the animation does,
## so nothing has to be aimed. Put it on the weapon once, then call swing() with each attack.
##
##   var trail := WeaponTrail.on_bone(skeleton, "handslot.r", Vector3(0, 0.2, 0), Vector3(0, 1.3, 0))
##   animation_player.play("slash")
##   trail.swing(0.6)
##
## Looks: "feather" is XSXB-Slash's textured trail, "crescent" EDGEFLUX's bright edge.
class_name WeaponTrail
extends Node3D

const LOOKS := ["feather", "crescent"]
const SPARKS := "res://addons/maneki_vfx/examples/follow/blade_sparks_3d.vfx.json"

## Seconds a crescent stays behind the blade.
const CRESCENT_LIFE := 0.22

var hilt: Marker3D
var tip: Marker3D
var _trail: Node3D
var _swing := 0


## `hilt_at` and `tip_at` are the two ends of the blade in the space of `weapon`.
static func attach(weapon: Node3D, hilt_at: Vector3, tip_at: Vector3, look := "feather") -> WeaponTrail:
	if look not in LOOKS:
		push_error("WeaponTrail: unknown look \"%s\". Known: %s" % [look, ", ".join(LOOKS)])
		return null
	var trail := WeaponTrail.new()
	trail.hilt = Marker3D.new()
	trail.hilt.position = hilt_at
	trail.tip = Marker3D.new()
	trail.tip.position = tip_at
	trail.add_child(trail.hilt)
	trail.add_child(trail.tip)
	weapon.add_child(trail)
	trail.look_like(look)
	return trail


## For a weapon that is part of a skinned character: follows the bone that holds it.
static func on_bone(skeleton: Skeleton3D, bone: String, hilt_at: Vector3, tip_at: Vector3, look := "feather") -> WeaponTrail:
	var slot := BoneAttachment3D.new()
	slot.bone_name = bone
	skeleton.add_child(slot)
	slot.on_skeleton_update()  # a skeleton that stands still would not place it
	return attach(slot, hilt_at, tip_at, look)


func look_like(look: String) -> void:
	if _trail:
		_trail.queue_free()
	if look == "crescent":
		var crescent := EdgefluxWeaponTrail3D.new()
		crescent.base_node = hilt
		crescent.tip_node = tip
		crescent.lifetime = CRESCENT_LIFE
		crescent.emitting = false
		_trail = crescent
	else:
		var feather: Node3D = load("res://vfx/stylized/feather_slash.tscn").instantiate()
		feather = feather.get_node("Trail")
		var scene := feather.get_parent()
		scene.remove_child(feather)
		scene.free()
		feather.owner = null
		feather.hilt = hilt
		feather.tip = tip
		feather.width_scale = 0.75 * hilt.position.distance_to(tip.position)
		_trail = feather
	add_child(_trail)


## Draws for `seconds`: the part of the animation in which the weapon cuts. With `sparks`,
## sparks fly off the blade as well.
func swing(seconds := 0.4, sparks := false) -> void:
	_swing += 1
	var mine := _swing
	_trail.emitting = true
	if sparks:
		throw_sparks()
	await get_tree().create_timer(seconds).timeout
	if mine == _swing:  # a later swing keeps it on
		_trail.emitting = false


## Sparks off the blade for a sixth of a second.
func throw_sparks() -> void:
	var fx := StylizedVfx.play_file(SPARKS, get_tree().current_scene if get_tree().current_scene else get_tree().root, global_position)
	fx.bind_anchor("blade_base", hilt, Vector3.ZERO)
	fx.bind_anchor("blade_tip", tip, Vector3.ZERO)
