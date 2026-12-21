extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://demo/projectile_layers.tscn").instantiate()
	root.add_child(demo)
	demo.paused = true
	for time in [0.2, 0.5]:
		demo.sample(time)
		var d: float = demo.distance_at(time)
		assert(is_equal_approx(d - demo.tail_start(d), demo.TRAIL))
		assert(demo.head.visible and demo.trail.visible and not demo.hit.visible)
		assert(demo.ribbon.get_surface_count() == 2)
		var trail_bounds: AABB = demo.ribbon.get_aabb()
		assert(trail_bounds.size.y > 0.20 and trail_bounds.size.z > 0.20)
		assert(demo.orbit_camera.projection == Camera3D.PROJECTION_PERSPECTIVE)
	demo.sample(demo.FLIGHT)
	assert(not demo.head.visible and not demo.trail.visible and demo.hit.visible)
	assert(demo.head.position.is_equal_approx(demo.hit.position))
	demo.sample(demo.FLIGHT + demo.HIT_LIFE + 0.01)
	assert(not demo.hit.visible)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_I
	demo._input(key)
	assert(demo.paused and demo.hit.visible)
	key.keycode = KEY_3
	demo._input(key)
	assert(not demo.hit.visible)
	key.keycode = KEY_SPACE
	demo._input(key)
	assert(is_zero_approx(demo.clock) and demo.ribbon.get_surface_count() == 0)
	demo.layers = [true, true, true]
	assert(demo.fragments.size() == 10 and demo.accents.size() == 10)
	for material in [demo.trail_atlas, demo.contact_atlas]:
		var mask: Texture2D = material.get_shader_parameter("mask_atlas")
		assert(mask.get_width() == 256 and mask.get_height() == 256)
		var image: Image = mask.get_image()
		assert(image.get_pixel(159, 175).a > 0.0)
		var r0: Color = image.get_pixel(31, 47)
		var r1: Color = image.get_pixel(159, 47)
		assert(not r0.is_equal_approx(r1))
	key.keycode = KEY_T
	demo._input(key)
	assert(not demo.trail_atlas.get_shader_parameter("texture_enabled"))
	demo._input(key)
	assert(demo.contact_atlas.get_shader_parameter("texture_enabled"))
	for index in range(3):
		key.keycode = KEY_4 + index
		demo._input(key)
		assert(demo.style == index)
		assert(demo.trail_atlas.get_shader_parameter("element_index") == index)
		demo.sample(0.35)
		assert(is_equal_approx(demo.trail_atlas.get_shader_parameter("playback_seconds"), 0.35))
		assert(demo.head.visible and demo.shell.visible and demo.accents[0].visible)
		assert(demo.void_aura.visible == (index == 2))
		assert(not demo.water_sheet.visible and not demo.void_echo.visible)
		var width: AABB = demo.ribbon.get_aabb()
		assert(width.size.y > 0.20 and width.size.z > 0.20)
		assert(not demo.hit.visible and not demo.fragments[0].visible)
		demo.sample(demo.FLIGHT + 0.08)
		assert(not demo.shell.visible and not demo.accents[0].visible)
		assert(demo.fragments[0].visible and demo.hit.visible)
		assert(demo.pulse.visible == (index == 1))
		assert(demo.contact_glow.light_energy > 0.0)
		assert(demo.water_sheet.visible == (index == 0))
		assert(demo.void_echo.visible == (index == 2))
		assert(not demo.void_aura.visible)
		demo.sample(demo.FLIGHT + 0.035)
		assert(demo.water_glint.visible == (index == 0))
		assert(not demo.water_sheet.visible)
		assert(demo.void_dark_flare.visible == (index == 2))
		demo.sample(demo.FLIGHT + 0.125)
		assert(not demo.water_glint.visible)
		assert(demo.water_sheet.visible == (index == 0))
		assert(demo.void_lens.visible == (index == 2))
		if index == 2:
			key.keycode = KEY_D
			demo.clock = demo.FLIGHT + 0.125
			demo._input(key)
			assert(not demo.void_lens.visible)
			demo._input(key)
			assert(demo.void_lens.visible)
		assert(demo.contact_atlas.get_shader_parameter("impact_age") > 0.0)
		assert((demo.fragments[0].mesh is CylinderMesh) == (index == 2))
		key.keycode = KEY_I
		demo._input(key)
		key.keycode = KEY_3
		demo._input(key)
		assert(not demo.fragments[0].visible)
		demo._input(key)
		demo.sample(demo.FLIGHT + demo.HIT_LIFE + 0.01)
		assert(not demo.fragments[0].visible and not demo.hit.visible and not demo.pulse.visible)
		assert(is_zero_approx(demo.contact_glow.light_energy))
		assert(not demo.water_sheet.visible and not demo.void_echo.visible)
		assert(not demo.water_glint.visible and not demo.void_dark_flare.visible and not demo.void_lens.visible)
	_check_ice(demo, key)
	print("PROJECTILE_LAYERS_PASS")
	quit()

func _check_ice(demo, key: InputEventKey) -> void:
	key.keycode = KEY_7
	demo._input(key)
	key.keycode = KEY_F
	demo._input(key)
	assert(demo.paused and is_equal_approx(demo.clock, 0.32))
	assert(demo.style == demo.ICE and demo.head.visible and demo.ice_halo.visible)
	assert(not demo.shell.visible and not demo.void_aura.visible)
	for lobe in demo.lobes:
		assert(not lobe.visible)
	assert(demo.head.material_override.shader == demo.ICE_SURFACE)
	assert(demo.trail.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert(demo.ribbon.get_surface_count() == 2)
	var bounds: AABB = demo.ribbon.get_aabb()
	assert(bounds.size.y > 0.20 and bounds.size.z > 0.20)
	var eye: Vector3 = demo.orbit_camera.position
	var origin: Vector3 = demo.head.position
	key.keycode = KEY_RIGHT
	demo._input(key)
	assert(not demo.orbit_camera.position.is_equal_approx(eye))
	assert(demo.head.position.is_equal_approx(origin))
	assert(is_equal_approx(demo.ice_core.get_shader_parameter("playback_seconds"), 0.32))
	key.keycode = KEY_LEFT
	demo._input(key)
	assert(demo.orbit_camera.position.is_equal_approx(eye))
	demo._input(key)
	key.keycode = KEY_R
	demo._input(key)
	assert(demo.orbit_camera.position.is_equal_approx(eye))
	key.keycode = KEY_T
	demo._input(key)
	assert(not demo.ice_core.get_shader_parameter("texture_enabled"))
	demo._input(key)
	key.keycode = KEY_1
	demo._input(key)
	assert(not demo.ice_halo.visible and demo.trail.visible)
	demo._input(key)
	key.keycode = KEY_2
	demo._input(key)
	assert(not demo.trail.visible and not demo.accents[0].visible and demo.ice_halo.visible)
	demo._input(key)
	key.keycode = KEY_J
	demo._input(key)
	assert(not demo.head.visible and not demo.trail.visible and not demo.ice_halo.visible)
	assert(demo.ice_flash.visible and not demo.ice_mist.visible)
	assert(not demo.fragments[0].visible)
	key.keycode = KEY_I
	demo._input(key)
	assert(not demo.ice_flash.visible and demo.ice_mist.visible)
	var front := false
	var back := false
	for shard in demo.fragments:
		assert(shard.visible and shard.mesh is CylinderMesh)
		front = front or shard.position.z > 0.1
		back = back or shard.position.z < -0.1
	assert(front and back)
	key.keycode = KEY_3
	demo._input(key)
	assert(not demo.hit.visible and not demo.ice_mist.visible and not demo.fragments[0].visible)
	demo._input(key)
	demo.sample(demo.FLIGHT + demo.HIT_LIFE + 0.01)
	assert(not demo.hit.visible and not demo.ice_mist.visible and not demo.fragments[0].visible)
	key.keycode = KEY_4
	demo._input(key)
	key.keycode = KEY_F
	demo._input(key)
	assert(demo.shell.visible and not demo.ice_halo.visible and not demo.ice_mist.visible)
	assert(demo.head.material_override.shader == demo.TOON)
	assert(demo.trail.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
