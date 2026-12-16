extends Node3D
## Deterministic one-shot wave. With autoplay disabled, sample(t) scrubs the entire effect.
signal finished
const DURATION := 1.52
const WATER := preload("res://vfx/tidal_roll/tidal_roll.gdshader")
@export var autoplay := true
@export var auto_free := true
var _wave: MeshInstance3D
var _waves: Array[MeshInstance3D] = []
var _ripples: Array[MeshInstance3D] = []
var _ripple_materials: Array[StandardMaterial3D] = []
var _drops: Array[MeshInstance3D] = []
var _seconds := 0.0
var _surface := ShaderMaterial.new()
const PROFILE := [
	Vector2(-0.98, 0.01), Vector2(-0.73, 0.09), Vector2(-0.47, 0.32),
	Vector2(-0.29, 0.64), Vector2(-0.07, 0.89), Vector2(0.24, 1.01),
	Vector2(0.51, 0.93), Vector2(0.68, 0.75), Vector2(0.65, 0.59),
	Vector2(0.55, 0.51)
]

func _ready() -> void:
	_surface.shader = WATER
	for i in range(3):
		var item := _part(_curl(), _surface)
		_waves.append(item)
	_wave = _waves[0]
	var torus := TorusMesh.new()
	torus.inner_radius = 0.87
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 7
	for i in range(2):
		var paint := _paint(Color(0.6, 0.98, 1.0, 0.9))
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ripple_materials.append(paint)
		_ripples.append(_part(torus, paint))
	var bead := SphereMesh.new()
	bead.radius = 0.5
	bead.height = 1.0
	bead.radial_segments = 8
	bead.rings = 4
	var foam := _paint(Color(0.74, 1.0, 0.98))
	var water := _paint(Color(0.14, 0.74, 0.96))
	for i in range(18):
		_drops.append(_part(bead, foam if i % 3 == 0 else water))
	sample(0.0)
	set_process(autoplay)

func _process(delta: float) -> void:
	_seconds += delta
	sample(_seconds)
	if _seconds >= DURATION:
		set_process(false)
		finished.emit()
		if auto_free:
			queue_free()

func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func _curl() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(32):
		for z in range(24):
			for p: Vector2i in [Vector2i(x,z), Vector2i(x,z+1), Vector2i(x+1,z),
					Vector2i(x+1,z), Vector2i(x,z+1), Vector2i(x+1,z+1)]:
				var u := p.x / 32.0
				var v := p.y / 24.0
				var along := u * float(PROFILE.size() - 1)
				var l := mini(int(along), PROFILE.size() - 2)
				var f := along - l
				var q: Vector2 = PROFILE[l].cubic_interpolate(PROFILE[l+1], PROFILE[maxi(0,l-1)], PROFILE[mini(PROFILE.size()-1,l+2)], f)
				var side := v * 2.0 - 1.0
				var taper := pow(maxf(0.0, 1.0 - pow(absf(side), 2.7)), 0.61)
				var curl := 1.0 + 0.10 * sin(v * 16.0 + u * 2.4)
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(q.x - side * side * 0.24, q.y * taper * curl, side * (0.88 - u * 0.10)))
	st.generate_normals()
	return st.commit()

func sample(t: float) -> void:
	if not is_instance_valid(_wave):
		return
	var center := lerpf(-1.16, 1.28, smoothstep(0.08, 0.91, t))
	_surface.set_shader_parameter("phase", t)
	for i in range(_waves.size()):
		var w := _waves[i]
		var ti := t - float(i) * 0.10
		var rise := smoothstep(0.02, 0.38, ti)
		var fall := 1.0 - smoothstep(0.61, 0.92, ti)
		w.visible = ti > 0.02 and ti < 0.92
		w.position = Vector3(center - i * 0.26, 0.028 + i * 0.008, 0.10 * sin(i * 2.0))
		w.rotation.z = -0.36 * smoothstep(0.53, 0.87, ti)
		w.scale = Vector3(0.76 + rise * 0.19, maxf(0.01, rise * fall * (1.05 - 0.25 * i)), 1.0 - 0.14 * i)
	for i in range(2):
		var age := t - (0.76 + i * 0.13)
		var f := clampf(age / 0.57, 0.0, 1.0)
		var ring := _ripples[i]
		ring.visible = age > 0.0 and f < 1.0
		ring.position = Vector3(1.19, 0.031 + i * 0.006, 0)
		var s := 0.18 + 1.16 * (1.0 - pow(1.0 - f, 1.7))
		ring.scale = Vector3(s, 0.27, s * 0.64)
		_ripple_materials[i].albedo_color.a = (1.0 - f) * (0.72 - i * 0.23)
	for i in range(_drops.size()):
		var piece := _drops[i]
		var d := t - 0.64 - (i % 5) * 0.026
		var life := 0.50 + (i % 6) * 0.035
		var side := sin(float(i) * 2.40)
		var lift := 0.85 + fmod(i * 0.63, 1.3)
		piece.visible = d > 0.0 and d < life
		if piece.visible:
			var y := 0.19 + d * (lift + 0.48) * (1.0 - d / life)
			piece.position = Vector3(0.48 + d * (0.71 + fmod(i * 0.37, 1.8)), y, side * (0.22 + d * 1.4))
			var s := (0.047 + 0.014 * (i % 4)) * (1.0 - smoothstep(0.24, life, d))
			piece.scale = Vector3(maxf(s, 0.001), maxf(s * 1.51, 0.001), maxf(s, 0.001))
