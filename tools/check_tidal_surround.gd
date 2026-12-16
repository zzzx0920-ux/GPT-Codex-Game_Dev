extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo: Control = load("res://demo/water_surround_comparison.tscn").instantiate()
	root.add_child(demo)
	var a: Node3D = demo._surrounds[0]
	var b: Node3D = demo._surrounds[1]
	assert(not a.enabled and b.enabled)
	assert(a.get_node("ContactStone").position.is_equal_approx(b.get_node("ContactStone").position))
	assert(demo._effects[0].surface_flow and demo._effects[1].surface_flow)
	assert(demo._effects[0].impact_layers and demo._effects[1].impact_layers)
	for t in [0.0, 0.5, b.contact_time]:
		a.sample(t)
		b.sample(t)
		assert(is_zero_approx(b._floor_material.get_shader_parameter("wet_age")))
		for drop: MeshInstance3D in b._spray:
			assert(not drop.visible)
	a.sample(b.contact_time + 0.16)
	b.sample(b.contact_time + 0.16)
	assert(is_zero_approx(a._floor_material.get_shader_parameter("wet_age")))
	assert(is_equal_approx(b._floor_material.get_shader_parameter("wet_age"),0.16))
	assert(is_equal_approx(b._stone_material.get_shader_parameter("wet_age"),0.16))
	var n: Vector3 = b.surface_normal.normalized()
	var tangent := n.cross(Vector3.UP).normalized()
	var live := 0
	for i in range(b._spray.size()):
		if b._spray[i].visible:
			var v: Vector3 = b._velocity(i,n,tangent)
			assert(v.dot(n) > 0.0 and absf(v.dot(tangent)) > v.dot(n))
			live += 1
		assert(not a._spray[i].visible)
	assert(live > 0)
	b.sample(2.8)
	for drop: MeshInstance3D in b._spray:
		assert(not drop.visible)
	for ring: MeshInstance3D in b._pools:
		assert(not ring.visible)
	b.sample(0.0)
	assert(is_zero_approx(b._floor_material.get_shader_parameter("wet_age")))
	# Single-stepping and camera inspection share one timeline.
	demo._time = 1.2
	_send_key(demo, KEY_RIGHT)
	assert(demo._paused and is_equal_approx(demo._time, 1.2 + 1.0 / 60.0))
	_send_key(demo, KEY_2)
	assert(demo._manual_view == 2 and is_equal_approx(demo._time, 1.2 + 1.0 / 60.0))
	_send_key(demo, KEY_LEFT)
	assert(is_equal_approx(demo._time, 1.2))
	_send_key(demo, KEY_SPACE)
	_send_key(demo, KEY_LEFT)
	assert(is_zero_approx(demo._time))
	assert(is_zero_approx(b._floor_material.get_shader_parameter("wet_age")))
	_send_key(demo, KEY_P)
	assert(not demo._paused)
	# The impact shortcut freezes a visible rebound in the current loop.
	demo._time = demo._cycle + 0.2
	_send_key(demo, KEY_I)
	assert(demo._paused)
	assert(is_equal_approx(b._floor_material.get_shader_parameter("wet_age"), 0.12))
	assert(demo._time > demo._cycle)
	var impact_demo: Control = load("res://demo/water_impact_comparison.tscn").instantiate()
	root.add_child(impact_demo)
	_send_key(impact_demo, KEY_I)
	assert(impact_demo._paused and is_equal_approx(impact_demo._time, 0.99))
	assert(not impact_demo._effects[0].impact_layers and impact_demo._effects[1].impact_layers)
	print("TIDAL_SURROUND_PASS shared scenery, dry before contact, wet floor and rock, deflected spray and reset")
	quit()

func _send_key(demo: Control, code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	demo._input(key)
