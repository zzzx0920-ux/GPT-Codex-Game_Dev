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
	var target := _mesh(BoxMesh.new(), Color("#454d65"))
	target.position = hit.position + Vector3(0.18, 0, -0.35)
	target.scale = Vector3(0.26, 1.0, 0.3)
	var field := CanvasLayer.new()
	add_child(field)
	hud = Label.new()
	field.add_child(hud)
	hud.position = Vector2(16, 16)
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
	hud.text = "PROJECTILE LAYERS | %.2f s%s\n1 Head [%s]  2 Ribbon [%s]  3 Hit [%s]\nSpace replay | P pause | I inspect contact" % [
		t, " PAUSED" if paused else "", "on" if layers[0] else "off",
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
			ribbon.surface_set_color(Color(0.16, 0.92, 0.72, u * stripe * 0.72))
			ribbon.surface_set_uv(Vector2(distance_uv, side * 0.5 + 0.5))
			ribbon.surface_add_vertex(Vector3(s - 3.0, 1.0, 0.0) + axis * u * side * 0.13)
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
