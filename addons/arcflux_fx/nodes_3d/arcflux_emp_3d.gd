@tool
@icon("res://addons/arcflux_fx/icons/ring.svg")
class_name ArcfluxEMP3D
extends ArcfluxEffect3D
## Electromagnetic pulse: central flash, expanding ground ring with crackling arcs riding
## its edge, a fading dome and sparks skidding outward.

@export_range(0.1, 100.0, 0.1, "or_greater") var radius: float = 6.0
@export_range(0.05, 10.0, 0.01) var duration: float = 1.1
@export var one_shot: bool = true
@export_range(0.1, 20.0, 0.01, "or_greater") var interval: float = 2.2
@export var free_on_finish: bool = false

@export_group("Look")
@export var dome: bool = true
@export_range(0.0, 4.0, 0.01) var dome_glow: float = 0.45
@export_range(0, 32) var ring_arcs: int = 12
@export_range(0.005, 1.0, 0.001) var arc_width: float = 0.12
@export_range(0.0, 10.0, 0.01) var flash_size: float = 4.0
@export_range(0, 256) var sparks: int = 60

@export_tool_button("Pulse", "Play") var pulse_button: Callable = pulse

var _ground: MeshInstance3D
var _ground_mat: ShaderMaterial
var _dome: MeshInstance3D
var _dome_mat: ShaderMaterial
var _flash: MeshInstance3D
var _light: OmniLight3D
var _ribbon: MeshInstance3D
var _ribbon_mat: ShaderMaterial
var _set: ArcfluxArcSet = ArcfluxArcSet.new()
var _spark_sim: ArcfluxSparks
var _angles: PackedFloat32Array = PackedFloat32Array()
var _age: float = -1.0
var _looping: bool = false
var _repeat: float = 0.0
var _rejitter: float = 0.0


func _class_defaults() -> Dictionary:
	return {
		&"light_energy": 10.0,
		&"light_range": 10.0,
	}


func _build() -> void:
	_ground = make_ground_mark()
	_ground_mat = _ground.material_override as ShaderMaterial
	_ground_mat.set_shader_parameter("ring_width", 0.035)
	_dome = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.is_hemisphere = true
	sphere.radial_segments = 48
	sphere.rings = 16
	_dome.mesh = sphere
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome_mat = ShaderMaterial.new()
	_dome_mat.shader = preload("res://addons/arcflux_fx/shaders/arcflux_glass.gdshader")
	_dome_mat.set_shader_parameter("rim_power", 2.2)
	_dome_mat.set_shader_parameter("base_alpha", 0.0)
	_dome.material_override = _dome_mat
	_dome.visible = false
	add_child(_dome, false, Node.INTERNAL_MODE_BACK)
	_flash = make_flare(flash_size)
	_light = make_light()
	_ribbon = make_ribbon()
	_ribbon_mat = _ribbon.material_override as ShaderMaterial
	_spark_sim = ArcfluxSparks.new(make_ribbon(RIBBON_SHADER, true))
	(_spark_sim.mesh_instance.material_override as ShaderMaterial).set_shader_parameter("core_ratio", 0.35)
	_apply_palette()


func _apply_palette() -> void:
	super._apply_palette()
	if _dome_mat:
		_dome_mat.set_shader_parameter("glow_color", get_palette().glow_color)
		_dome_mat.set_shader_parameter("glow_energy", get_palette().glow_energy)


func play() -> void:
	_looping = not one_shot or Engine.is_editor_hint()
	_repeat = 0.0
	pulse()


func stop() -> void:
	_looping = false


## Triggers one pulse at this node.
func pulse() -> void:
	if not is_inside_tree():
		return
	_age = 0.0
	_rejitter = 0.0
	var s: float = world_scale()
	_ground.global_basis = Basis.IDENTITY.scaled(Vector3.ONE * radius * 2.2 * s)
	_ground.global_position = global_position + Vector3.UP * 0.02 * s
	_ground.visible = true
	_ground_mat.set_shader_parameter("seed", rng.randf() * 100.0)
	_spark_sim.floor_enabled = true
	_spark_sim.floor_y = global_position.y
	_spark_sim.gravity = 9.8 * s
	_spark_sim.drag = 1.2
	for i in sparks:
		var ang: float = rng.randf() * TAU
		var dir: Vector3 = Vector3(cos(ang), rng.randf_range(0.05, 0.5), sin(ang)).normalized()
		_spark_sim.add(global_position + Vector3.UP * 0.1 * s, dir * rng.randf_range(5.0, 12.0) * s, rng.randf_range(0.3, 0.9))
	set_process(true)


func _ring_radius(k: float) -> float:
	return radius * (1.0 - pow(1.0 - k, 3.0))


func _tick(delta: float) -> void:
	var s: float = world_scale()
	if _spark_sim.count() > 0:
		_spark_sim.update(delta, s)
	if _age >= 0.0:
		_age += delta
		var k: float = clampf(_age / duration, 0.0, 1.0)
		var r: float = _ring_radius(k)
		var fade: float = 1.0 - smoothstep(0.45, 1.0, k)
		_ground_mat.set_shader_parameter("ring", fade * intensity)
		_ground_mat.set_shader_parameter("ring_radius", r / (radius * 1.1))
		_ground_mat.set_shader_parameter("ring_width", 0.02 + 0.05 * k)
		_ground_mat.set_shader_parameter("flash", exp(-_age * 9.0) * intensity)
		_ground_mat.set_shader_parameter("flash_size", 0.35)
		_ground_mat.set_shader_parameter("phase", _age * 2.0)
		_dome.visible = dome and fade > 0.0
		_dome.scale = Vector3(r, r * 0.55, r) + Vector3.ONE * 0.001
		_dome_mat.set_shader_parameter("intensity", dome_glow * fade * (1.0 - k) * intensity)
		var fm: ShaderMaterial = _flash.material_override as ShaderMaterial
		_flash.position = Vector3(0.0, 0.3, 0.0)
		fm.set_shader_parameter("intensity", exp(-_age * 10.0) * 1.8 * intensity)
		fm.set_shader_parameter("size", flash_size * (0.6 + k))
		_light.position = Vector3(0.0, 0.6, 0.0)
		drive_light(_light, exp(-_age * 5.0))
		_rejitter -= delta
		if _rejitter <= 0.0:
			_rejitter = 0.045
			_angles.resize(ring_arcs)
			for i in ring_arcs:
				_angles[i] = rng.randf() * TAU
		_set.shape.segment_length = maxf(radius * 0.02, 0.03)
		_set.shape.chaos = 0.4
		_set.shape.branches = 0.4
		_set.shape.branch_depth = 1
		_set.shape.end_width = 0.5
		_set.shape.plane_normal = Vector3.UP
		_set.rejitter_interval = 0.04
		_set.halo_width = 3.0
		while _set.arcs.size() < ring_arcs:
			_set.add(Vector3.ZERO, Vector3.RIGHT, arc_width, -1.0, Vector3.UP, rng)
		while _set.arcs.size() > ring_arcs:
			_set.arcs.pop_back()
		var local_up: Vector3 = (global_basis.inverse() * Vector3.UP).normalized()
		for i in _set.arcs.size():
			var a0: float = _angles[i]
			var span: float = clampf(1.4 / maxf(r, 0.1), 0.08, 0.9)
			var arc: ArcfluxArcSet.Arc = _set.arcs[i]
			var inv: Basis = global_basis.inverse()
			arc.a = inv * (Vector3(cos(a0), 0.0, sin(a0)) * r * s) + local_up * 0.05
			arc.b = inv * (Vector3(cos(a0 + span), 0.0, sin(a0 + span)) * r * s) + local_up * 0.05
			arc.up = local_up
			arc.width = arc_width * (1.0 + k)
		_ribbon.extra_cull_margin = _set.update(delta, rng, _ribbon.mesh as ArrayMesh)
		_ribbon_mat.set_shader_parameter("intensity", fade * intensity * 1.3)
		_ribbon_mat.set_shader_parameter("phase", _age * 30.0)
		if k >= 1.0:
			_age = -1.0
			_set.clear()
			(_ribbon.mesh as ArrayMesh).clear_surfaces()
			_ground.visible = false
			_dome.visible = false
			drive_light(_light, 0.0)
			fm.set_shader_parameter("intensity", 0.0)
			_finish()
	if _looping:
		_repeat += delta
		if _repeat >= interval:
			_repeat = 0.0
			pulse()
	elif _age < 0.0 and _spark_sim.count() == 0:
		if free_on_finish and not Engine.is_editor_hint():
			queue_free()
		else:
			set_process(false)
