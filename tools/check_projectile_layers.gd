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
	for index in range(3):
		key.keycode = KEY_4 + index
		demo._input(key)
		assert(demo.style == index)
		demo.sample(0.35)
		assert(demo.head.visible and demo.shell.visible and demo.accents[0].visible)
		assert(not demo.hit.visible and not demo.fragments[0].visible)
		demo.sample(demo.FLIGHT + 0.08)
		assert(not demo.shell.visible and not demo.accents[0].visible)
		assert(demo.fragments[0].visible and demo.hit.visible and demo.pulse.visible)
		assert(demo.contact_glow.light_energy > 0.0)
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
	print("PROJECTILE_LAYERS_PASS")
	quit()
