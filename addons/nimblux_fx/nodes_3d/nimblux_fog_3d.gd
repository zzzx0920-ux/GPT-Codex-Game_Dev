@tool
@icon("res://addons/nimblux_fx/icons/fog.svg")
class_name NimbluxFog3D
extends NimbluxEffect3D
## Ground fog that creeps along the floor, with light halos around nearby lights and an
## optional WorldEnvironment height fog. Geometry-based, so it looks the same on Forward+,
## Mobile and Compatibility.
## Lite: no fog banks and no shared wind. Full version:
## gennai.itch.io/weather-vfx-godot-4

const LAYER_SHADER: Shader = preload("res://addons/nimblux_fx/shaders/nimblux_fog_layer.gdshader")
const HALO_SHADER: Shader = preload("res://addons/nimblux_fx/shaders/nimblux_light_halo.gdshader")
const MAX_HALOS: int = 32

@export var color: Color = Color(0.78, 0.81, 0.86, 1.0)
@export_range(0.0, 4.0, 0.01) var emission: float = 0.2
@export var ground_height: float = 0.0
## Constant drift in metres per second.
@export var drift: Vector3 = Vector3(0.4, 0.0, 0.15)

@export_group("Ground Fog")
@export var ground_fog: bool = true:
	set(value):
		ground_fog = value
		_update_flags()
@export_range(1, 24, 1) var layer_count: int = 10:
	set(value):
		layer_count = value
		if _layer:
			set_layer_mesh(_layer, NimbluxMeshes.quads(layer_count))
## Height of the fog layer in metres.
@export_range(0.05, 20.0, 0.01) var thickness: float = 1.6
@export_range(0.0, 1.0, 0.01) var ground_density: float = 0.4
## Share of the ground that is covered.
@export_range(0.0, 1.0, 0.01) var coverage: float = 0.5
## Size of the fog patches in metres.
@export_range(0.5, 100.0, 0.1) var patch_size: float = 9.0
@export_range(5.0, 300.0, 0.1) var radius: float = 45.0
## Speed of the shape change, independent of drift.
@export_range(0.0, 1.0, 0.001) var churn: float = 0.05


@export_group("Light Halos")
## Soft glow around OmniLight3D and SpotLight3D nodes in the fog (street lamps, torches).
## The 32 lights nearest to the camera are used; lights are looked up once per second.
@export var light_halos: bool = true:
	set(value):
		light_halos = value
		_update_flags()
@export_range(0.0, 4.0, 0.01) var halo_strength: float = 0.5
## Halo radius as a share of the light's range.
@export_range(0.05, 2.0, 0.01) var halo_size: float = 0.3

@export_group("Environment Fog")
## Also drive the WorldEnvironment fog (height fog). Works on every renderer, but it
## overwrites the fog settings of the environment while this node is active.
@export var environment_fog: bool = false
## Leave empty to use the environment of the current World3D / camera.
@export var environment: WorldEnvironment
@export_range(0.0, 0.5, 0.0001) var environment_density: float = 0.035
## Fog fades out above ground_height + this value.
@export_range(0.0, 200.0, 0.1) var environment_height: float = 6.0
## Extra density near the ground. It grows with the distance below the fog top, so small
## values (0.05 - 0.3) are usually enough.
@export_range(0.0, 8.0, 0.01) var environment_height_density: float = 0.1

var _offset: Vector3 = Vector3.ZERO
var _layer: ShaderMaterial
var _env_touched: Environment
var _halos: ShaderMaterial
var _lights: Array[Light3D] = []
var _light_scan: float = 0.0
var _halo_pos: PackedVector4Array = PackedVector4Array()
var _halo_col: PackedVector4Array = PackedVector4Array()


func _class_defaults() -> Dictionary:
	return {&"area_size": Vector3(90.0, 3.0, 90.0), &"look_ahead": 0.1, &"fade_time": 3.0}


func _build() -> void:
	_layer = make_layer(LAYER_SHADER, NimbluxMeshes.quads(layer_count), -2)
	_halos = make_layer(HALO_SHADER, NimbluxMeshes.quads(MAX_HALOS), 3)
	_update_flags()


func _update_flags() -> void:
	if not _layer:
		return
	set_layer_enabled(_layer, ground_fog)
	set_layer_enabled(_halos, light_halos)


func _exit_tree() -> void:
	if _env_touched and not Engine.is_editor_hint():
		_env_touched.fog_enabled = false
	_env_touched = null


func _layer_bounds() -> AABB:
	var ws: float = world_scale()
	var r: float = maxf(radius, area_size.x * 0.5) * ws
	var h: float = maxf(thickness, area_size.y) * ws
	return AABB(Vector3(_center.x - r, ground_height - 1.0, _center.z - r), Vector3(r * 2.0, h + 2.0, r * 2.0))


func _tick(delta: float) -> void:
	var ws: float = world_scale()
	var a: float = effective_amount()
	_offset += drift * ws * delta
	if _offset.length_squared() > 1.0e8:
		_offset = Vector3.ZERO

	_layer.set_shader_parameter("radius", radius * ws)
	_layer.set_shader_parameter("layer_count", layer_count)
	_layer.set_shader_parameter("base_height", ground_height)
	_layer.set_shader_parameter("thickness", thickness * ws)
	_layer.set_shader_parameter("density", ground_density * a)
	_layer.set_shader_parameter("coverage", coverage)
	_layer.set_shader_parameter("noise_scale", patch_size * ws)
	_layer.set_shader_parameter("offset", _offset)
	_layer.set_shader_parameter("evolve", churn)
	_layer.set_shader_parameter("color", color)
	_layer.set_shader_parameter("emission", emission)
	_layer.set_shader_parameter("soft_distance", 0.8 * ws)

	if light_halos:
		_update_halos(delta, a)

	if environment_fog and not Engine.is_editor_hint():
		var env: Environment = _find_environment()
		if env:
			_env_touched = env
			env.fog_enabled = a > 0.001
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = color
			env.fog_density = environment_density * a
			env.fog_height = ground_height + environment_height * ws
			env.fog_height_density = environment_height_density


func _find_environment() -> Environment:
	if environment and environment.environment:
		return environment.environment
	var cam: Camera3D = get_camera()
	if cam and cam.environment:
		return cam.environment
	var w: World3D = get_world_3d()
	if w and w.environment:
		return w.environment
	return null


func _update_halos(delta: float, a: float) -> void:
	_light_scan -= delta
	if _light_scan <= 0.0 and is_inside_tree():
		_light_scan = 1.0
		_lights.clear()
		for n in get_tree().root.find_children("*", "Light3D", true, false):
			if n is OmniLight3D or n is SpotLight3D:
				_lights.append(n as Light3D)
	var cam: Camera3D = get_camera()
	var origin: Vector3 = cam.global_position if cam else _center
	var lit: Array[Light3D] = []
	for l in _lights:
		if is_instance_valid(l) and l.is_visible_in_tree() and l.light_energy > 0.01:
			lit.append(l)
	if lit.size() > MAX_HALOS:
		lit.sort_custom(func(x: Light3D, y: Light3D) -> bool: return x.global_position.distance_squared_to(origin) < y.global_position.distance_squared_to(origin))
		lit.resize(MAX_HALOS)
	_halo_pos.resize(MAX_HALOS)
	_halo_col.resize(MAX_HALOS)
	for i in lit.size():
		var l: Light3D = lit[i]
		var r: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		var c: Color = l.light_color
		_halo_pos[i] = Vector4(l.global_position.x, l.global_position.y, l.global_position.z, r * halo_size)
		_halo_col[i] = Vector4(c.r, c.g, c.b, minf(l.light_energy, 4.0) * 0.5)
	_halos.set_shader_parameter("light_count", lit.size())
	_halos.set_shader_parameter("light_pos", _halo_pos)
	_halos.set_shader_parameter("light_color", _halo_col)
	_halos.set_shader_parameter("strength", halo_strength * a * clampf(ground_density * 2.0, 0.2, 1.5))
	_halos.set_shader_parameter("near_fade", 0.5 * world_scale())
