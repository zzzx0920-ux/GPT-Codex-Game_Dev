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

const TOON := preload("res://vfx/shared/shaders/vfx_toon_mesh.gdshader")
var orbit_camera: Camera3D
var contact_glow: OmniLight3D
var pulse: MeshInstance3D
var target_core: MeshInstance3D
var lobes: Array[MeshInstance3D] = []
const ATLAS_SHADER := preload("res://vfx/shared/shaders/vfx_projectile_atlas.gdshader")
const FLIGHT_MASK := preload("res://vfx/shared/textures/projectile_flight_mask.png")
const CONTACT_MASK := preload("res://vfx/shared/textures/projectile_contact_mask.png")
var atlas_enabled := true
var trail_atlas: ShaderMaterial
var contact_atlas: ShaderMaterial
const SPLASH_SHADER := preload("res://vfx/shared/shaders/vfx_projectile_water_splash.gdshader")
const SPLASH_MASK := preload("res://vfx/shared/textures/projectile_water_splash_mask.png")
var water_sheet: MeshInstance3D
var splash_material: ShaderMaterial
var void_echo: MeshInstance3D
var void_aura: MeshInstance3D
const IMPACT_FLARE := preload("res://vfx/shared/shaders/vfx_projectile_impact_flare.gdshader")
const VOID_LENS := preload("res://vfx/shared/shaders/vfx_projectile_void_refraction.gdshader")
const WATER_FLASH_TIME := 0.105
const WATER_SHEET_DELAY := 0.065
const VOID_LENS_TIME := 0.25
var water_glint: MeshInstance3D
var void_dark_flare: MeshInstance3D
var void_lens: MeshInstance3D
var distortion_enabled := true

const ICE := 3
const TRAIL_SCALES := [1.0, 1.0, 1.65, 1.42]
const ICE_SURFACE := preload("res://vfx/shared/shaders/vfx_projectile_ice.gdshader")
const ICE_BREAK := 0.10
const CAMERA_HOME := 0.36
var camera_yaw := CAMERA_HOME
var ice_core: ShaderMaterial
var ice_halo: MeshInstance3D
var ice_flash: MeshInstance3D
var ice_mist: MeshInstance3D

func _ice_material(focus: float, strength: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ICE_SURFACE
	mat.set_shader_parameter("flight_atlas", FLIGHT_MASK)
	mat.set_shader_parameter("focus", focus)
	mat.set_shader_parameter("strength", strength)
	mat.render_priority = 1
	return mat

func _make_ice_layers() -> void:
	ice_core = _ice_material(1.32, 0.97)
	var soft := _shape(0.5, 1.0, 40)
	soft.rings = 24
	ice_halo = _mesh(soft, Color.WHITE)
	ice_flash = _mesh(soft, Color.WHITE)
	ice_mist = _mesh(soft, Color.WHITE)
	for layer in [ice_halo, ice_flash, ice_mist]:
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.hide()
	ice_halo.material_override = _ice_material(1.7, 0.29)
	ice_flash.material_override = _ice_material(0.66, 1.5)
	ice_mist.material_override = _ice_material(1.15, 0.28)

func _sample_ice(t: float, at: float) -> void:
	var contact: bool = style == ICE and layers[2] and at >= 0.0 and at < HIT_LIFE
	ice_halo.visible = style == ICE and head.visible
	ice_flash.visible = contact and at < ICE_BREAK
	ice_mist.visible = contact and at >= ICE_BREAK
	if style != ICE:
		return
	for mat in [ice_core, ice_halo.material_override, ice_flash.material_override, ice_mist.material_override]:
		mat.set_shader_parameter("playback_seconds", t)
		mat.set_shader_parameter("texture_enabled", atlas_enabled)
	ice_halo.position = head.position
	ice_halo.scale = Vector3(1.49, 1.02, 1.02) * (1.0 + 0.045 * sin(t * 21.0))
	ice_halo.rotation.x = -t * 2.8
	if ice_flash.visible:
		var age := at / ICE_BREAK
		ice_flash.position = hit.position + Vector3.LEFT * 0.12
		ice_flash.scale = Vector3(1.20, 1.53, 1.38) * (0.55 + 0.62 * smoothstep(0.0, 0.46, age))
		ice_flash.material_override.set_shader_parameter("strength", 1.30 - 0.95 * smoothstep(0.35, 1.0, age))
	if ice_mist.visible:
		var age := (at - ICE_BREAK) / (HIT_LIFE - ICE_BREAK)
		ice_mist.position = hit.position + Vector3(-0.11 - age * 0.38, 0.15 * age, 0.0)
		ice_mist.scale = Vector3(1.4, 1.9, 2.4) * (0.70 + age)
		ice_mist.material_override.set_shader_parameter("strength", 0.60 * (1.0 - smoothstep(0.03, 1.0, age)))

func _ice_shard(f: MeshInstance3D, at: float, k: float, phi: float) -> void:
	f.visible = layers[2] and at >= ICE_BREAK and at < HIT_LIFE
	if not f.visible:
		return
	var u := (at - ICE_BREAK) / (HIT_LIFE - ICE_BREAK)
	var axis := Vector3(-0.48 + 0.32 * cos(k * 2.4), sin(phi), cos(phi)).normalized()
	var side := axis.cross(Vector3.FORWARD).normalized()
	var travel := 0.22 + (0.82 + 0.38 * sin(k * 3.6)) * (1.0 - pow(1.0 - u, 2.4))
	f.position = hit.position + axis * travel + Vector3.DOWN * (u * u * 0.53)
	f.basis = Basis(side, axis, side.cross(axis)).orthonormalized()
	f.rotate_object_local(Vector3.UP, 1.75 * u)
	f.scale = Vector3(0.61, 0.75 + 0.38 * sin(k * 2.4), 0.78) * (1.0 - smoothstep(0.34, 1.0, u))

func _camera_card(shader: Shader, priority: int, dark: bool = false) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var card := _mesh(quad, Color.WHITE)
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = priority
	if dark:
		mat.set_shader_parameter("dark_void", true)
	card.material_override = mat
	card.hide()
	return card

func _aim_contact_card(card: MeshInstance3D, anchor: Vector3, radius: float, front: float) -> void:
	var camera := orbit_camera.global_position
	card.look_at_from_position(anchor + (camera - anchor).normalized() * front, camera)
	card.scale = Vector3(radius, radius, 1.0)

func _sample_contact_post(at: float) -> void:
	var live_hit: bool = layers[2] and at >= 0.0
	water_glint.visible = style == 0 and live_hit and at < WATER_FLASH_TIME
	if water_glint.visible:
		var age := at / WATER_FLASH_TIME
		_aim_contact_card(water_glint, hit.position, lerpf(0.78, 1.95, smoothstep(0.0, 0.40, age)), 0.62)
		var flash_mat := water_glint.material_override as ShaderMaterial
		flash_mat.set_shader_parameter("strength", (1.0 - smoothstep(0.15, 1.0, age)) * (0.81 + 0.19 * smoothstep(0.0, 0.13, age)))
		flash_mat.set_shader_parameter("age", age)
	void_dark_flare.visible = style == 2 and live_hit and at >= 0.018 and at < 0.205
	if void_dark_flare.visible:
		var dark_age := (at - 0.018) / 0.187
		_aim_contact_card(void_dark_flare, hit.position + Vector3(-0.10, 0.02, 0.0), lerpf(0.58, 1.82, smoothstep(0.0, 0.70, dark_age)), 0.54)
		var dark_mat := void_dark_flare.material_override as ShaderMaterial
		dark_mat.set_shader_parameter("strength", smoothstep(0.0, 0.18, dark_age) * (1.0 - smoothstep(0.55, 1.0, dark_age)))
		dark_mat.set_shader_parameter("age", dark_age)
	void_lens.visible = style == 2 and live_hit and distortion_enabled and at >= 0.032 and at < VOID_LENS_TIME
	if void_lens.visible:
		var lens_age := (at - 0.032) / (VOID_LENS_TIME - 0.032)
		_aim_contact_card(void_lens, hit.position + Vector3(0.09, 0.0, 0.0), lerpf(1.35, 2.95, smoothstep(0.0, 1.0, lens_age)), 0.78)
		var mat := void_lens.material_override as ShaderMaterial
		mat.set_shader_parameter("age", lens_age)
		mat.set_shader_parameter("strength", smoothstep(0.0, 0.19, lens_age) * (1.0 - smoothstep(0.44, 1.0, lens_age)))

func _make_extra_layers() -> void:
	_make_ice_layers()
	water_glint = _camera_card(IMPACT_FLARE, 4)
	void_dark_flare = _camera_card(IMPACT_FLARE, 3, true)
	void_lens = _camera_card(VOID_LENS, -5)
	var card := QuadMesh.new()
	card.size = Vector2(2.65, 2.50)
	water_sheet = _mesh(card, Color.WHITE)
	splash_material = ShaderMaterial.new()
	splash_material.shader = SPLASH_SHADER
	splash_material.set_shader_parameter("water_splash", SPLASH_MASK)
	water_sheet.material_override = splash_material
	water_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_sheet.rotation = Vector3(-0.21, 0.37, 0.21)
	var eye := TorusMesh.new()
	eye.inner_radius = 0.49
	eye.outer_radius = 0.53
	void_echo = _mesh(eye, EDGE[2])
	_toon(void_echo, Color("#8655bd"), Color("#e7c1ff"), Color("#402268"))
	void_echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := TorusMesh.new()
	rim.inner_radius = 0.189
	rim.outer_radius = 0.214
	void_aura = _mesh(rim, EDGE[2])
	void_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_toon(void_aura, Color("#a251ed"), Color("#e2b4ff"), Color("#3e1d65"))

func _sample_extra_layers(t: float, at: float) -> void:
	water_sheet.visible = style == 0 and layers[2] and at >= WATER_SHEET_DELAY and at < HIT_LIFE
	var splash_elapsed := maxf(0.0, at - WATER_SHEET_DELAY)
	var h := clampf(splash_elapsed / (HIT_LIFE - WATER_SHEET_DELAY), 0.0, 1.0)
	var open := smoothstep(0.0, 0.115, splash_elapsed)
	var settle := smoothstep(0.50, 1.0, h)
	_sample_contact_post(at)
	_sample_ice(t, at)
	water_sheet.scale = Vector3(0.22 + 0.91 * open, 0.14 + 0.89 * open - 0.23 * settle, 1.0)
	water_sheet.position = hit.position + Vector3(-0.45 - 0.23 * h, 0.15 + 0.59 * open - 0.16 * settle, 0.39)
	splash_material.set_shader_parameter("age", h)
	splash_material.set_shader_parameter("show_mask", atlas_enabled)
	void_aura.visible = style == 2 and head.visible
	void_aura.position = head.position + Vector3(-0.095, 0.0, 0.0)
	void_aura.rotation = Vector3(t * 7.4, 0.16 + t * 2.4, PI * 0.5 + cos(t * 8.0) * 0.38)
	void_echo.visible = style == 2 and layers[2] and at >= 0.045 and at < HIT_LIFE
	var void_u := clampf(at / HIT_LIFE, 0.0, 1.0)
	void_echo.position = hit.position + Vector3(-0.28 - 0.25 * void_u, 0.045, 0.09)
	void_echo.scale = Vector3.ONE * (0.40 + 1.17 * void_u)
	void_echo.rotation = Vector3(PI * 0.41 + void_u * 0.45, 0.45 + t * 0.21, -0.22 - void_u * 0.38)

func _void_vertex(t: float, d: float, u: float, axis: Vector3, normal: Vector3, side: float) -> void:
	var s := lerpf(tail_start(d), d, u)
	var drift := sin(s * 5.5 - t * 13.5) * (1.0 - u) * 0.18
	var center := Vector3(s - 3.0, 1.0 + drift, drift * 0.56)
	var width := 0.041 + 0.35 * pow(u, 0.43)
	ribbon.surface_set_uv(Vector2((d - s) / (TRAIL * TRAIL_SCALES[style]), 0.5 + side * 0.5))
	ribbon.surface_set_normal(normal)
	ribbon.surface_set_color(Color(1, 1, 1, pow(u, 0.40) * 0.98))
	ribbon.surface_add_vertex(center + axis * width * side)

func _void_ribbon(d: float, t: float, axis: Vector3) -> void:
	var normal := Vector3.RIGHT.cross(axis).normalized()
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(22):
		var a := float(i) / 22.0
		var b := float(i + 1) / 22.0
		_void_triangles(t, d, a, b, axis, normal, 1.0)
		_void_triangles(t, d, a, b, axis, -normal, -1.0)
	ribbon.surface_end()

func _void_triangles(t: float, d: float, a: float, b: float, axis: Vector3, normal: Vector3, flip: float) -> void:
	_void_vertex(t, d, a, axis, normal, -flip)
	_void_vertex(t, d, b, axis, normal, -flip)
	_void_vertex(t, d, b, axis, normal, flip)
	_void_vertex(t, d, a, axis, normal, -flip)
	_void_vertex(t, d, b, axis, normal, flip)
	_void_vertex(t, d, a, axis, normal, flip)

func _new_atlas(mask: Texture2D, is_contact: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ATLAS_SHADER
	mat.set_shader_parameter("mask_atlas", mask)
	mat.set_shader_parameter("contact_layer", is_contact)
	return mat

func _configure_atlases() -> void:
	for mat in [trail_atlas, contact_atlas]:
		mat.set_shader_parameter("element_index", style)
		mat.set_shader_parameter("cold", BODY[style].darkened(0.23))
		mat.set_shader_parameter("tint", EDGE[style])
		mat.set_shader_parameter("hot", CORES[style])
	trail_atlas.set_shader_parameter("uv_cycles", [2.0, 1.65, 1.55, 1.25][style])
	trail_atlas.set_shader_parameter("phase_speed", [1.55, 2.25, 1.58, 1.75][style])

func _sample_atlases(t: float) -> void:
	trail_atlas.set_shader_parameter("playback_seconds", t)
	trail_atlas.set_shader_parameter("texture_enabled", atlas_enabled)
	contact_atlas.set_shader_parameter("impact_age", clampf((t - FLIGHT) / HIT_LIFE, 0.0, 1.0))
	contact_atlas.set_shader_parameter("texture_enabled", atlas_enabled)

func preview_angle(yaw: float) -> void:
	camera_yaw = yaw
	var arm := Vector3(0.0, 4.2, 9.2).rotated(Vector3.UP, yaw)
	orbit_camera.look_at_from_position(arm, Vector3(0.05, 0.88, 0.0))

func _toon(instance: MeshInstance3D, mid: Color, light: Color, dark: Color) -> void:
	var mat := instance.material_override as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = TOON
		mat.set_shader_parameter("use_particle_life", false)
		mat.set_shader_parameter("tint_with_particle_color", false)
		mat.set_shader_parameter("rim_threshold", 0.81)
		instance.material_override = mat
	mat.set_shader_parameter("color_mid", mid)
	mat.set_shader_parameter("color_light", light)
	mat.set_shader_parameter("color_dark", dark)
	mat.set_shader_parameter("rim_color", light.lerp(Color.WHITE, 0.27))

func _stage_box(extents: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = extents
	var box := _mesh(shape, color)
	box.position = at
	var mat := box.material_override as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.roughness = 0.90
	return box

func _make_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#151a25")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b4c8ee")
	env.ambient_light_energy = 0.54
	var world_light := WorldEnvironment.new()
	world_light.environment = env
	add_child(world_light)
	var key := DirectionalLight3D.new()
	key.light_color = Color("#fff1df")
	key.light_energy = 0.87
	key.rotation_degrees = Vector3(-53.0, -30.0, 0.0)
	key.shadow_enabled = true
	add_child(key)
	_stage_box(Vector3(12.0, 0.16, 6.6), Vector3(0, -0.09, 0), Color("#303949"))
	_stage_box(Vector3(9.5, 0.035, 2.45), Vector3(0, 0.004, 0), Color("#232d3e"))
	for i in range(7):
		_stage_box(Vector3(0.34, 0.008, 0.026), Vector3(-3.0 + float(i), 0.035, 0.83), Color("#526177"))
	var base := CylinderMesh.new()
	base.top_radius = 0.45
	base.bottom_radius = 0.58
	base.height = 0.26
	base.radial_segments = 8
	var pedestal := _mesh(base, Color("#4d5b71"))
	pedestal.position = Vector3(3.23, 0.13, 0)
	(pedestal.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.28
	pillar.bottom_radius = 0.34
	pillar.height = 1.10
	pillar.radial_segments = 6
	target_core = _mesh(pillar, Color("#516179"))
	target_core.position = Vector3(3.28, 0.78, 0)
	(target_core.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL

func _tube_vertex(shift: float, d: float, u: float, angle: float, lumen: bool) -> void:
	var s := lerpf(tail_start(d), d, u)
	var ripple := sin(s * (9.0 if style == 1 else 5.0) + shift * 12.0)
	var taper := (0.011 + pow(u, 0.72) * (0.245 if style == 1 else 0.215)) * (1.0 + ripple * 0.12)
	if lumen:
		taper *= 0.62
	var curled := sin(u * TAU + shift * 9.0) * (1.0 - u)
	var center := Vector3(s - 3.0, 1.0 + curled * (0.21 if style == 1 else 0.16), curled * (0.25 if style == 2 else -0.20))
	if style == ICE:
		# Split two tapered volumes, not crossed planes. Rejoin at the head.
		var twist := 6.5 * u - shift * 8.0 + (PI if lumen else 0.0)
		var width := 0.09 * (1.0 - u) + 0.09 * sin(PI * u)
		center = Vector3(s - 3.0, 1.0 + width * cos(twist), width * sin(twist))
		taper = (0.003 + 0.147 * pow(u, 0.83)) * (0.70 if lumen else 1.0)
	var normal := Vector3(0.0, cos(angle), sin(angle))
	var bright_side := clampf(normal.dot(Vector3(0.0, 0.82, 0.57)), -1.0, 1.0)
	var stripe := 0.78 + 0.22 * cos((s / TRAIL) * TAU * 2.2 + angle * 2.0 - shift * 15.0)
	var tint: Color = BODY[style].darkened(0.34).lerp(EDGE[style], smoothstep(-0.55, 0.74, bright_side))
	if lumen:
		tint = EDGE[style].lerp(CORES[style], stripe * 0.71)
	else:
		tint = tint.lerp(CORES[style], maxf(bright_side, 0.0) * 0.28 * stripe)
	tint.a = pow(u, 0.61) * stripe * (0.38 if lumen else 0.73)
	if style == ICE:
		tint.a = pow(u, 0.30) * (0.85 if lumen else 1.0)
	ribbon.surface_set_color(tint)
	ribbon.surface_set_normal(normal)
	ribbon.surface_set_uv(Vector2((d - s) / (TRAIL * TRAIL_SCALES[style]), angle / TAU))
	ribbon.surface_add_vertex(center + normal * taper)

func _volume(d: float, t: float, lumen: bool) -> void:
	const SEGMENTS := 14
	const SIDES := 10
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(SEGMENTS):
		var u0 := float(i) / SEGMENTS
		var u1 := float(i + 1) / SEGMENTS
		for j in range(SIDES):
			var a0 := TAU * float(j) / SIDES
			var a1 := TAU * float(j + 1) / SIDES
			_tube_vertex(t, d, u0, a0, lumen)
			_tube_vertex(t, d, u1, a0, lumen)
			_tube_vertex(t, d, u1, a1, lumen)
			_tube_vertex(t, d, u0, a0, lumen)
			_tube_vertex(t, d, u1, a1, lumen)
			_tube_vertex(t, d, u0, a1, lumen)
	ribbon.surface_end()

const NAMES := ["Water", "Fire", "Void", "Ice"]
const CORES := [Color("#a9fff6"), Color("#fff3bb"), Color("#f1d9ff"), Color("#eaffff")]
const BODY := [Color("#16899b"), Color("#e84924"), Color("#32154e"), Color("#3368d4")]
const EDGE := [Color("#51dddf"), Color("#ff9b34"), Color("#be77ff"), Color("#7bdcff")]
const EARLY_LIFE := [0.29, 0.21, 0.24, 0.29]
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
	shell.rotation = Vector3.ZERO
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if style == ICE else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for part in [trail, hit, head, cast]:
		part.cast_shadow = shadow
	for spark in accents:
		spark.cast_shadow = shadow
	if style == ICE:
		var soft := _shape(0.5, 1.0, 56)
		soft.rings = 32
		head.mesh = soft
		head.scale = Vector3(0.85, 0.55, 0.55)
		head.material_override = ice_core
	else:
		head.mesh = _shape(0.19, 0.38, 6 if style == 2 else 12)
		head.scale = [Vector3(1.9, 1.12, 0.85), Vector3(2.35, 0.70, 0.78), Vector3(0.88, 0.88, 0.88)][style]
		if head.material_override == ice_core:
			head.material_override = null
		_toon(head, EDGE[style], CORES[style], BODY[style].darkened(0.44))
	if style == 2:
		_toon(head, Color("#2b173c"), Color("#6a389a"), Color("#110b20"))
		_toon(shell, Color("#241431"), Color("#502573"), Color("#10091a"))
	else:
		_toon(shell, BODY[style], EDGE[style], BODY[style].darkened(0.50))
	_configure_atlases()
	contact_glow.light_color = EDGE[style]
	for i in range(lobes.size()):
		_toon(lobes[i], EDGE[style] if i == 0 else BODY[style], CORES[style] if i == 0 else EDGE[style], BODY[style].darkened(0.43))
	_tint(cast, EDGE[style])
	for i in range(fragments.size()):
		fragments[i].basis = Basis.IDENTITY
		if style == 2 or style == ICE:
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.12
			spike.height = 0.62
			spike.radial_segments = 5 if style == ICE else 4
			fragments[i].mesh = spike
		else:
			fragments[i].mesh = _shape(0.11 if style == 0 else 0.078, 0.22 if style == 0 else 0.156, 7 if style == 0 else 5)
		_toon(fragments[i], EDGE[style], CORES[style], BODY[style])
		_toon(accents[i], EDGE[style], CORES[style], BODY[style])

func _sample_detail(t: float, d: float) -> void:
	var live := t < FLIGHT
	var at := t - FLIGHT
	var p := clampf(at / HIT_LIFE, 0.0, 1.0)
	cast.visible = layers[0] and t < 0.15
	cast.scale = Vector3.ONE * (0.21 + t * 3.0)
	shell.visible = head.visible and style != ICE
	shell.position = head.position + Vector3(-0.14, 0, 0)
	shell.scale = [Vector3(1.65, 1.05, 0.95), Vector3(2.2, 0.99, 0.91), Vector3(0.95, 0.95, 0.95), Vector3.ONE][style] * 1.22
	head.rotation.x = t * (3.1 if style == 0 else 5.0)
	for i in range(lobes.size()):
		var lobe := lobes[i]
		var k := float(i)
		var a := k * 2.39996 + t * 5.1
		lobe.visible = head.visible and (style == 1 or (style == 0 and i < 2))
		lobe.position = head.position + Vector3(-0.28 - 0.10 * k, cos(a) * 0.18 + (0.07 if style == 1 else 0.0), sin(a) * 0.19)
		lobe.rotation.z = cos(a) * (0.60 if style == 1 else 0.32)
		lobe.scale = Vector3(1.3 + 0.24 * k, 0.88 - 0.09 * k, 0.93 - 0.10 * k)
	pulse.visible = style == 1 and layers[2] and at >= 0.0 and at < 0.13
	pulse.scale = Vector3.ONE * (0.15 + sin(clampf(at / 0.13, 0.0, 1.0) * PI) * 1.5)
	contact_glow.light_energy = maxf(0.0, 1.7 * (1.0 - at / 0.20)) if layers[2] and at >= 0.0 and at < 0.20 else 0.0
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
		var radius: float = [0.06 + delay * 0.29, 0.04 + delay * 0.16, 0.22 + delay * 0.20, 0.14 + delay * 0.25][style]
		a.position = head.position + Vector3(-lane, cos(phi) * radius + (delay * 0.43 if style == 1 else 0.0), sin(phi) * radius)
		a.scale = Vector3(1.7 if style == 0 else 1.05, 0.68, 0.68) * (1.0 - k * 0.045)
		if style == ICE:
			a.scale = Vector3(1.18, 0.37, 0.37) * (0.65 + 0.35 * cos(t * 26.0 + k * 1.8))
	hit.visible = layers[2] and at >= 0.0 and at < EARLY_LIFE[style]
	if style == 0:
		hit.rotation = Vector3(0.18, 0.24, 0.06)
		hit.scale = Vector3(0.70 + p * 1.9, 0.15, 0.40 + p * 1.9)
	elif style == 1:
		hit.rotation = Vector3(0, 0, 0)
		hit.scale = Vector3(0.51 + p * 2.35, 0.08, 0.60 + p * 2.35)
	elif style == ICE:
		hit.rotation = Vector3(0.0, 0.20, PI * 0.5)
		hit.scale = Vector3.ONE * (0.48 + 2.25 * smoothstep(0.0, 0.78, p))
	else:
		hit.rotation = Vector3(PI * 0.5, 0.05, t * 1.8)
		hit.scale = Vector3.ONE * (0.52 + p * 1.15)
	for i in range(fragments.size()):
		var f := fragments[i]
		var k := float(i)
		var phi := k * TAU / float(fragments.size())
		if style == ICE:
			_ice_shard(f, at, k, phi)
			continue
		var life := HIT_LIFE - 0.04 * float(i % 3)
		f.visible = layers[2] and at >= 0.0 and at < life
		var q := clampf(at / life, 0.0, 1.0)
		if style == 0:
			var spread := sin(phi) * 0.5
			f.position = hit.position + Vector3((-1.6 + spread) * q, (0.35 + 1.9 * sin(PI * q)) * (0.27 + 0.07 * k), cos(phi) * q * 1.85)
			f.rotation.z = -0.55 - 1.0 * q
			f.visible = f.visible and at >= WATER_SHEET_DELAY and i < 7
			f.scale = Vector3(0.56, 1.18 - 0.45 * q, 0.56) * (1.0 - q * 0.65)
		elif style == 1:
			f.position = hit.position + Vector3(cos(phi) * q * 1.20, 0.13 + q * (0.45 + 0.13 * k), sin(phi) * q * 1.42)
			f.rotation.z = cos(phi) * 0.62
			f.scale = Vector3(0.73, 1.52, 0.73) * (1.65 - q * 1.45)
		else:
			var axis := Vector3(cos(phi), sin(phi), sin(phi * 2.0 + k * 0.62) * 0.85).normalized()
			f.position = hit.position + axis * (0.14 + q * 0.98)
			var side := axis.cross(Vector3.FORWARD).normalized()
			f.basis = Basis(side, axis, side.cross(axis)).orthonormalized()
			f.rotate_object_local(Vector3.UP, q * 0.8)
			f.visible = f.visible and i < 7
			f.scale = Vector3(0.64 - q * 0.51, 0.38 + sin(q * PI) * 0.60, 0.64 - q * 0.51)

func _ready() -> void:
	_make_stage()
	orbit_camera = Camera3D.new()
	orbit_camera.fov = 36.0
	add_child(orbit_camera)
	preview_angle(CAMERA_HOME)
	orbit_camera.make_current()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.34
	sphere.radial_segments = 8
	sphere.rings = 4
	head = _mesh(sphere, Color("#a4fff0"))
	head.scale.x = 1.7
	trail = _mesh(ribbon, Color.WHITE)
	trail_atlas = _new_atlas(FLIGHT_MASK, false)
	trail.material_override = trail_atlas
	var torus := TorusMesh.new()
	torus.inner_radius = 0.40
	torus.outer_radius = 0.47
	hit = _mesh(torus, Color("#ffd184"))
	hit.position = Vector3(3.0, 1.0, 0.0)
	pulse = _mesh(_shape(0.31, 0.62, 8), CORES[0])
	pulse.position = hit.position
	contact_atlas = _new_atlas(CONTACT_MASK, true)
	hit.material_override = contact_atlas
	pulse.material_override = contact_atlas
	_make_extra_layers()
	contact_glow = OmniLight3D.new()
	contact_glow.position = hit.position
	contact_glow.omni_range = 3.2
	add_child(contact_glow)
	hit.rotation.x = PI / 2.0
	shell = _mesh(_shape(0.21, 0.42, 10), BODY[0])
	for i in range(4):
		lobes.append(_mesh(_shape(0.16, 0.32, 9), EDGE[0]))
	var sigil := TorusMesh.new()
	sigil.inner_radius = 0.29
	sigil.outer_radius = 0.32
	cast = _mesh(sigil, EDGE[0])
	cast.position = Vector3(-3.03, 1.0, 0.0)
	cast.rotation = Vector3(PI * 0.43, 0.20, 0.15)
	for i in range(10):
		accents.append(_mesh(_shape(0.047, 0.094, 6), EDGE[0]))
		fragments.append(_mesh(_shape(0.10, 0.20, 6), EDGE[0]))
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
	return maxf(0.0, d - TRAIL * TRAIL_SCALES[style])

func sample(t: float) -> void:
	var d := distance_at(t)
	head.position = Vector3(-3.0 + d, 1.0, 0.0)
	head.visible = layers[0] and t < FLIGHT
	trail.visible = layers[1] and t < FLIGHT and d > 0.001
	hit.visible = layers[2] and t >= FLIGHT and t < FLIGHT + HIT_LIFE
	hit.scale = Vector3.ONE * lerpf(0.20, 1.65, clampf((t - FLIGHT) / HIT_LIFE, 0.0, 1.0))
	ribbon.clear_surfaces()
	if trail.visible:
		if style == 2:
			_void_ribbon(d, t, Vector3.UP)
			_void_ribbon(d, t, Vector3.BACK)
		else:
			_volume(d, t, false)
			_volume(d, t, true)
	_sample_detail(t, d)
	_sample_extra_layers(t, t - FLIGHT)
	_sample_atlases(t)
	hud.text = "%s | %.2f s%s\n1 Head [%s]  2 Trail [%s]  3 Hit [%s]\n4 Water | 5 Fire | 6 Void | 7 Ice | T Masks [%s]\nF flight | Left/Right orbit | R reset view\nJ first hit | I late hit | D refraction | P pause | Space replay" % [
		NAMES[style], t, " PAUSED" if paused else "", "on" if layers[0] else "off",
		"on" if layers[1] else "off", "on" if layers[2] else "off", "on" if atlas_enabled else "off"]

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
		KEY_4, KEY_5, KEY_6, KEY_7:
			set_style(key.keycode - KEY_4)
		KEY_T:
			atlas_enabled = not atlas_enabled
		KEY_P:
			paused = not paused
		KEY_D:
			distortion_enabled = not distortion_enabled
		KEY_F:
			paused = true
			clock = 0.32
		KEY_LEFT, KEY_RIGHT:
			preview_angle(camera_yaw + deg_to_rad(15.0 if key.keycode == KEY_RIGHT else -15.0))
		KEY_R:
			preview_angle(CAMERA_HOME)
		KEY_J:
			paused = true
			clock = FLIGHT + 0.035
		KEY_I:
			paused = true
			clock = FLIGHT + 0.125
		KEY_SPACE:
			clock = 0.0
		_:
			return
	sample(clock)
