extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo: Control = load("res://demo/water_surface_comparison.tscn").instantiate()
	root.add_child(demo)
	var a: Node3D = demo._effects[0]
	var b: Node3D = demo._effects[1]
	assert(not a._body_mat.get_shader_parameter("surface_flow"))
	assert(b._body_mat.get_shader_parameter("surface_flow"))
	assert(a.impact_layers and b.impact_layers)
	var packed: Texture2D = b._body_mat.get_shader_parameter("current_map")
	assert(packed.get_size() == Vector2(128, 64))
	for t in [0.0,0.22,0.48,0.72,0.94,1.2,1.7]:
		a.sample(t)
		b.sample(t)
		assert(a._body.visible == b._body.visible and a._wash.visible == b._wash.visible)
		assert(a._body_mat.get_shader_parameter("phase") == b._body_mat.get_shader_parameter("phase"))
		for i in range(a._drops.size()):
			assert(a._drops[i].visible == b._drops[i].visible)
			assert(a._drops[i].position.is_equal_approx(b._drops[i].position))
		var ia: Node3D = a._impact
		var ib: Node3D = b._impact
		assert(ia._floor.visible == ib._floor.visible)
		for j in range(ia._rings.size()):
			assert(ia._rings[j].visible == ib._rings[j].visible)
	print("TIDAL_SURFACE_PASS flow-only A/B, packed texture dimensions, geometry/particles/impact unchanged")
	quit()
