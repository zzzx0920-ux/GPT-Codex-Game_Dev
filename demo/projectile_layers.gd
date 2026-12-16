extends Node3D

const FLIGHT := 0.82
const TRAIL := 1.5
const HIT_LIFE := 0.34
var clock := 0.0
var paused := false
var layers := [true, true, true]
var head: MeshInstance3D
var trail: MeshInstance3D
var hit: MeshInstance3D
var ribbon := ImmediateMesh.new()
var hud: Label

const NAMES := ["Water", "Fire", "Void"]
const CORES := [Color("#a9fff6"), Color("#fff3bb"), Color("#f1d9ff")]
const BODY := [Color("#16899b"), Color("#e84924"), Color("#32154e")]
const EDGE := [Color("#51dddf"), Color("#ff9b34"), Color("#be77ff")]
const EARLY_LIFE := [0.29, 0.21, 0.24]
var style := 0
var shell: MeshInstance3D
var cast: MeshInstance3D
var accents: Array[MeshInstance3D] = []
var fragments: Array[MeshInstance3D] = []

func _shape(radius: float, height: float, segments: int) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = height
	sphere.radial_segments = segments
	sphere.rings = 5
	return sphere

func _tint(instance: MeshInstance3D, color: Color) -> void:
	var mat := instance.material_override as StandardMaterial3D
	mat.albedo_color = color

func set_style(index: int) -> void:
	style = clampi(index, 0, NAMES.size() - 1)
	head.mesh = _shape(0.135, 0.27, 6 if style == 2 else 12)
	head.scale = [Vector3(1.9, 1.12, 0.85), Vector3(2.35, 0.70, 0.78), Vector3(0.88, 0.88, 0.88)][style]
	_tint(head, CORES[style] if style != 2 else BODY[style])
	_tint(shell, BODY[style] if style != 2 else EDGE[style])
	_tint(cast, EDGE[style])
	_tint(hit, EDGE[style])
	for i in range(fragments.size()):
		if style == 2:
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.12
			spike.height = 0.62
			spike.radial_segments = 4
			fragments[i].mesh = spike
		else:
			fragments[i].mesh = _shape(0.11 if style == 0 else 0.078, 0.22 if style == 0 else 0.156, 7 if style == 0 else 5)
		_tint(fragments[i], CORES[style] if i % 3 == 0 else EDGE[style])
		_tint(accents[i], CORES[style] if i % 2 == 0 else EDGE[style])

func _sample_detail(t: float, d: float) -> void:
	var live := t < FLIGHT
	var at := t - FLIGHT
	var p := clampf(at / HIT_LIFE, 0.0, 1.0)
	cast.visible = layers[0] and t < 0.15
	cast.scale = Vector3.ONE * (0.21 + t * 3.0)
	shell.visible = head.visible
	shell.position = head.position + Vector3(-0.14, 0, 0)
	shell.scale = [Vector3(1.65, 1.05, 0.95), Vector3(2.2, 0.99, 0.91), Vector3(0.95, 0.95, 0.95)][style]
	if style == 2:
		shell.position += Vector3(-0.08, 0, -0.04)
		shell.rotation = Vector3(t * 5.0, 0.0, t * 5.5)
	for i in range(accents.size()):
		var a := accents[i]
		var k := float(i)
		var delay := 0.05 + k * 0.075
		var phi := k * 2.39996 + t * (15.0 if style == 2 else 7.0)
		var lane := minf(d, delay + (0.28 if style != 2 else 0.0))
		a.visible = live and layers[1] and d > delay and (style != 2 or i < 7)
		var radius: float = [0.06 + delay * 0.29, 0.04 + delay * 0.16, 0.22 + delay * 0.20][style]
		a.position = head.position + Vector3(-lane, cos(phi) * radius + (delay * 0.43 if style == 1 else 0.0), sin(phi) * radius)
		a.scale = Vector3(1.7 if style == 0 else 1.05, 0.68, 0.68) * (1.0 - k * 0.045)
	hit.visible = layers[2] and at >= 0.0 and at < EARLY_LIFE[style]
	if style == 0:
		hit.rotation = Vector3(0.18, 0.24, 0.06)
		hit.scale = Vector3(0.70 + p * 1.9, 0.15, 0.40 + p * 1.9)
	elif style == 1:
		hit.rotation = Vector3(0, 0, 0)
		hit.scale = Vector3(0.51 + p * 2.35, 0.08, 0.60 + p * 2.35)
	else:
		hit.rotation = Vector3(PI * 0.5, 0.05, t * 1.8)
		hit.scale = Vector3.ONE * (0.52 + p * 1.15)
	for i in range(fragments.size()):
		var f := fragments[i]
		var k := float(i)
		var phi := k * TAU / float(fragments.size())
		var life := HIT_LIFE - 0.06 * float(i % 3)
		f.visible = layers[2] and at >= 0.0 and at < life
		var q := clampf(at / life, 0.0, 1.0)
		if style == 0:
			var spread := sin(phi) * 0.5
			f.position = hit.position + Vector3((-1.6 + spread) * q, (0.35 + 1.9 * sin(PI * q)) * (0.27 + 0.07 * k), cos(phi) * q * 1.15)
			f.rotation.z = -0.55 - 1.0 * q
			f.scale = Vector3(0.60, 1.75 - 0.60 * q, 0.60) * (1.0 - q * 0.80)
		elif style == 1:
			f.position = hit.position + Vector3(cos(phi) * q * 1.20, 0.13 + q * (0.45 + 0.13 * k), sin(phi) * q * 0.75)
			f.rotation.z = cos(phi) * 0.62
			f.scale = Vector3(0.73, 1.52, 0.73) * (1.65 - q * 1.45)
		else:
			var axis := Vector3(cos(phi), sin(phi), 0.0)
			f.position = hit.position + axis * (0.14 + q * 0.98)
			f.rotation.z = phi - PI * 0.5 + q * 0.35
			f.scale = Vector3(1.0 - q * 0.85, 0.55 + sin(q * PI) * 0.9, 1.0 - q * 0.85)

func _ready() -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.2, 8), Vector3(0, 0.95, 0))
	camera.make_current()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.34
	sphere.radial_segments = 8
	sphere.rings = 4
	head = _mesh(sphere, Color("#a4fff0"))
	head.scale.x = 1.7
	trail = _mesh(ribbon, Color.WHITE)
	var mat: StandardMaterial3D = trail.material_override
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var torus := TorusMesh.new()
	torus.inner_radius = 0.40
	torus.outer_radius = 0.47
	hit = _mesh(torus, Color("#ffd184"))
	hit.position = Vector3(3.0, 1.0, 0.0)
	hit.rotation.x = PI / 2.0
	shell = _mesh(_shape(0.21, 0.42, 10), BODY[0])
	var sigil := TorusMesh.new()
	sigil.inner_radius = 0.29
	sigil.outer_radius = 0.32
	cast = _mesh(sigil, EDGE[0])
	cast.position = Vector3(-3.03, 1.0, 0.0)
	cast.rotation = Vector3(PI * 0.43, 0.20, 0.15)
	for i in range(10):
		accents.append(_mesh(_shape(0.047, 0.094, 6), EDGE[0]))
		fragments.append(_mesh(_shape(0.10, 0.20, 6), EDGE[0]))
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(12.0, 0.12, 6.0)
	var ground := _mesh(ground_mesh, Color("#131d2c"))
	ground.position.y = -0.07
	var target := _mesh(BoxMesh.new(), Color("#454d65"))
	target.position = hit.position + Vector3(0.18, 0, -0.35)
	target.scale = Vector3(0.26, 1.0, 0.3)
	var field := CanvasLayer.new()
	add_child(field)
	hud = Label.new()
	field.add_child(hud)
	hud.position = Vector2(16, 16)
	set_style(0)
	sample(0.0)

func _mesh(mesh: Mesh, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	instance.mesh = mesh
	instance.material_override = mat
	add_child(instance)
	return instance

func distance_at(t: float) -> float:
	var u := clampf(t / FLIGHT, 0.0, 1.0)
	return 6.0 * (1.0 - pow(1.0 - u, 1.7))

func tail_start(d: float) -> float:
	return maxf(0.0, d - TRAIL)

func sample(t: float) -> void:
	var d := distance_at(t)
	head.position = Vector3(-3.0 + d, 1.0, 0.0)
	head.visible = layers[0] and t < FLIGHT
	trail.visible = layers[1] and t < FLIGHT and d > 0.001
	hit.visible = layers[2] and t >= FLIGHT and t < FLIGHT + HIT_LIFE
	hit.scale = Vector3.ONE * lerpf(0.20, 1.65, clampf((t - FLIGHT) / HIT_LIFE, 0.0, 1.0))
	ribbon.clear_surfaces()
	if trail.visible:
		_strip(d, Vector3.UP)
		_strip(d, Vector3.BACK)
	_sample_detail(t, d)
	hud.text = "%s | %.2f s%s\n1 Head [%s]  2 Trail [%s]  3 Hit [%s]\n4 Water | 5 Fire | 6 Void\nSpace replay | P pause | I inspect contact" % [
		NAMES[style], t, " PAUSED" if paused else "", "on" if layers[0] else "off",
		"on" if layers[1] else "off", "on" if layers[2] else "off"]

func _strip(d: float, axis: Vector3) -> void:
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(15):
		var u := float(i) / 14.0
		var s := lerpf(tail_start(d), d, u)
		for side: float in [-1.0, 1.0]:
			var distance_uv := (d - s) / TRAIL
			# Stripe accents are procedural and keyed to traveled distance.
			var stripe := 0.76 + 0.24 * cos((d / TRAIL - distance_uv) * TAU * 3.0)
			var ripple := sin(s * (9.0 if style == 1 else 5.0) + clock * 11.0)
			var width: float = [0.13 + 0.045 * ripple, 0.16 + 0.07 * ripple, 0.12 + 0.055 * ripple][style]
			var wave: float = [0.09, 0.16, 0.06][style] * ripple * (1.0 - u)
			var color: Color = EDGE[style].lerp(CORES[style], pow(u, 3.0) * 0.47)
			color.a = u * stripe * (0.80 if style != 2 else 0.64)
			ribbon.surface_set_color(color)
			ribbon.surface_set_uv(Vector2(distance_uv, side * 0.5 + 0.5))
			ribbon.surface_add_vertex(Vector3(s - 3.0, 1.0 + wave, 0.0) + axis * u * side * width)
	ribbon.surface_end()

func _process(dt: float) -> void:
	if not paused:
		clock = fposmod(clock + dt, 1.65)
		sample(clock)

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			var index := key.keycode - KEY_1
			layers[index] = not layers[index]
		KEY_4, KEY_5, KEY_6:
			set_style(key.keycode - KEY_4)
		KEY_P:
			paused = not paused
		KEY_I:
			paused = true
			clock = FLIGHT + 0.09
		KEY_SPACE:
			clock = 0.0
		_:
			return
	sample(clock)
