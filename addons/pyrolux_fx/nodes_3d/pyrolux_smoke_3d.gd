@tool
@icon("res://addons/pyrolux_fx/icons/smoke.svg")
class_name PyroluxSmoke3D
extends PyroluxEffect3D
## Continuous smoke column: chimneys, burning wrecks, steam vents, smouldering ground.
## The shading is faked from the puff shape, so it looks the same on every renderer.

const PUFF: Shader = preload("res://addons/pyrolux_fx/shaders/pyrolux_puff.gdshader")

## Smoke colour (alpha = density). Overrides the palette's smoke colour.
@export var color: Color = _default(&"color", Color(0.22, 0.2, 0.19, 0.85))
## Number of puffs alive at once.
@export_range(1, 600, 1) var puffs: int = _default(&"puffs", 40):
	set(value):
		puffs = value
		_rebuild_queued = true
## Radius of the source in metres.
@export_range(0.0, 20.0, 0.01, "or_greater") var source_radius: float = _default(&"source_radius", 0.3)
## Height the column reaches before it fades, in metres.
@export_range(0.1, 100.0, 0.01, "or_greater") var height: float = _default(&"height", 6.0)
## Seconds one puff lives.
@export_range(0.2, 30.0, 0.01) var lifetime: float = _default(&"lifetime", 5.0)
## Size of a puff at the source and at the top, in metres.
@export var puff_size: Vector2 = _default(&"puff_size", Vector2(0.6, 2.6))
## Sideways spread of the column.
@export_range(0.0, 2.0, 0.01) var spread: float = _default(&"spread", 0.18)
## Swirl strength.
@export_range(0.0, 4.0, 0.01) var turbulence: float = _default(&"turbulence", 0.35)
@export_range(0.0, 1.0, 0.01) var opacity: float = _default(&"opacity", 0.75)
## Orange light from a fire under the smoke. 0 = none.
@export_range(0.0, 2.0, 0.01) var fire_glow: float = _default(&"fire_glow", 0.0)
## Contrast of the fake lighting (0 = flat).
@export_range(0.0, 1.0, 0.01) var lighting: float = _default(&"lighting", 0.55)
## How strongly the wind bends the column.
@export_range(0.0, 2.0, 0.01) var wind_follow: float = _default(&"wind_follow", 1.0)


func _class_defaults() -> Dictionary:
	return {&"light_enabled": false, &"fade_time": 2.0}


func _extent() -> Vector3:
	var w: float = source_radius + puff_size.y + height * spread + wind.length() * lifetime
	return Vector3(w, height + puff_size.y, w)


func _build() -> void:
	make_layer(PUFF, PyroluxMeshes.quads(count_for(puffs)), 0)


func _tick(_delta: float) -> void:
	for m in _layer_materials:
		m.set_shader_parameter("kind", 1)
		m.set_shader_parameter("shape", 1)
		m.set_shader_parameter("shape_size", Vector3(source_radius, 0.0, source_radius))
		m.set_shader_parameter("spawn_offset", Vector3(0.0, puff_size.x * 0.3, 0.0))
		m.set_shader_parameter("lifetime", lifetime)
		m.set_shader_parameter("lifetime_var", 0.25)
		m.set_shader_parameter("velocity", Vector3(0.0, height / lifetime * 0.85, 0.0))
		m.set_shader_parameter("spread", spread)
		m.set_shader_parameter("speed_var", 0.25)
		m.set_shader_parameter("drag", 0.15)
		m.set_shader_parameter("buoyancy", height * 0.05 / lifetime)
		m.set_shader_parameter("turbulence", turbulence * (0.3 + puff_size.y * 0.2))
		m.set_shader_parameter("turb_freq", 0.5)
		m.set_shader_parameter("size_start", puff_size.x)
		m.set_shader_parameter("size_end", puff_size.y)
		m.set_shader_parameter("size_curve", 0.7)
		m.set_shader_parameter("size_var", 0.3)
		m.set_shader_parameter("smoke_opacity", opacity)
		m.set_shader_parameter("fade_in", 0.15)
		m.set_shader_parameter("fade_out", 0.55)
		m.set_shader_parameter("erosion", 0.6)
		m.set_shader_parameter("noise_scale", 1.2)
		m.set_shader_parameter("noise_speed", 0.22)
		m.set_shader_parameter("glow_under", fire_glow)
		m.set_shader_parameter("smoke_light", lighting)
		m.set_shader_parameter("spin", 0.25)
		m.set_shader_parameter("wind_follow", wind_follow)
		m.set_shader_parameter("inherit", 1.0)
	set_light_level(0.0)


func _push_common() -> void:
	super._push_common()
	for m in _layer_materials:
		m.set_shader_parameter("col_smoke", color)
