## Finished ground warnings (Dezimos' constructive telegraphs, MIT) from one call:
##
##   GroundWarning.warn(self, "cone", global_position, -global_basis.z, 6.0, 1.2, _hit)
##   GroundWarning.warn(self, "circle", target.global_position, Vector3.ZERO, 3.0)
##
## The shape fills for `seconds`, then `on_hit` is called and it fades and frees itself.
## `size` is the reach in metres. Shapes: circle, ring, cone, line, cross.
##
## Each warning brings its own flat plane, so it works on level ground without setup. For
## slopes and stairs call GroundWarning.use_floor(terrain) once: the warnings are then drawn
## on that surface instead.
class_name GroundWarning
extends Node3D

const ENEMY := Color(1.0, 0.175, 0.1)
const ALLY := Color(0.2, 0.9, 0.1)
const STYLE := preload("res://addons/constructive_telegraphs/resources/demo_family_enemy_harmful.tres")
const SURFACE := preload("res://addons/constructive_telegraphs/resources/con_telegraph_next_pass.tres")
const SHAPES: Array[String] = ["circle", "ring", "cone", "line", "cross"]
const LIFT := 0.03

static var _manager: ConTelegraphManager
static var _floors := 0
static var _families := {}


static func warn(parent: Node, shape: String, position: Vector3, direction := Vector3.ZERO, size := 3.0,
		seconds := 1.0, on_hit := Callable(), color := ENEMY) -> GroundWarning:
	if shape not in SHAPES:
		push_error("GroundWarning: unknown shape \"%s\". Known: %s" % [shape, ", ".join(SHAPES)])
		return null
	if not is_instance_valid(_manager):
		_manager = ConTelegraphManager.new()
		parent.get_tree().root.add_child.call_deferred(_manager)
	var warning := GroundWarning.new()
	parent.add_child(warning)
	warning.global_position = position
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() > 0.001:
		warning.global_basis = Basis.looking_at(flat.normalized())
	warning._build(shape, size, seconds, on_hit, color)
	return warning


## Draw warnings on `surface` and every mesh below it, following its shape.
static func use_floor(surface: Node) -> void:
	var meshes := surface.find_children("*", "MeshInstance3D", true, false)
	if surface is MeshInstance3D:
		meshes.append(surface)
	for mesh: MeshInstance3D in meshes:
		if mesh.material_overlay == SURFACE:
			continue
		mesh.material_overlay = SURFACE
		_floors += 1
		mesh.tree_exiting.connect(func() -> void:
			mesh.material_overlay = null
			_floors -= 1, CONNECT_ONE_SHOT)


func _build(shape: String, size: float, seconds: float, on_hit: Callable, color: Color) -> void:
	var telegraph := ConTelegraphInstance3D.new()
	telegraph.family = _family(color)
	telegraph.fill_duration = seconds
	telegraph.has_pattern_noise = true
	telegraph.has_effect_flicker = true
	match shape:
		"circle":
			_area(telegraph, ConTelegraphArea3D.ShapePrimitive.CYLINDER, size)
		"ring":
			_area(telegraph, ConTelegraphArea3D.ShapePrimitive.CYLINDER, size).min_radius = size * 0.5
		"cone":
			_area(telegraph, ConTelegraphArea3D.ShapePrimitive.CYLINDER, size).angle = 60.0
		"line":
			_box(telegraph, size * 0.12, size * 0.5, -size * 0.5, ConTelegraphArea3D.FillMode.FORWARD)
		"cross":
			_box(telegraph, size * 0.12, size, 0.0, ConTelegraphArea3D.FillMode.IN_TO_OUT)
			_box(telegraph, size * 0.12, size, 0.0, ConTelegraphArea3D.FillMode.IN_TO_OUT).rotation.y = PI / 2.0
	add_child(telegraph)
	if _floors == 0:
		var plane := MeshInstance3D.new()
		plane.mesh = PlaneMesh.new()
		plane.mesh.size = Vector2.ONE * size * 2.2
		plane.position.y = LIFT
		plane.material_override = SURFACE
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plane)
	if on_hit.is_valid():
		telegraph.fill_completed.connect(on_hit, CONNECT_ONE_SHOT)
	telegraph.fade_out_completed.connect(queue_free, CONNECT_ONE_SHOT)
	telegraph.in_progress = true


## One set of colours per team colour; the drawing tells them apart by name.
static func _family(color: Color) -> ConTelegraphFamily:
	if not _families.has(color):
		var family: ConTelegraphFamily = STYLE.duplicate()
		family.internal_name = StringName(color.to_html())
		family.outline_group = family.internal_name
		for property: StringName in [&"base_color", &"base_outline_color", &"fill_color", &"fill_highlight_color"]:
			family.set(property, Color(color, family.get(property).a))
		_families[color] = family
	return _families[color]


func _area(telegraph: Node, primitive: ConTelegraphArea3D.ShapePrimitive, radius: float) -> ConTelegraphArea3D:
	var area := ConTelegraphArea3D.new()
	area.shape_primitive = primitive
	area.radius = radius
	area.extents = Vector3(radius, 4.0, radius)
	telegraph.add_child(area)
	return area


func _box(telegraph: Node, half_width: float, half_length: float, ahead: float, fill: ConTelegraphArea3D.FillMode) -> ConTelegraphArea3D:
	var area := _area(telegraph, ConTelegraphArea3D.ShapePrimitive.BOX, 1.0)
	area.extents = Vector3(half_width, 4.0, half_length)
	area.position.z = ahead
	area.fill_mode = fill
	return area
