extends SceneTree
## Run: godot --headless --rendering-method gl_compatibility --script tools/check_tidal_impact.gd
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo: Control = load("res://demo/water_impact_comparison.tscn").instantiate()
	root.add_child(demo)
	var old: Node3D = demo._effects[0]
	var new: Node3D = demo._effects[1]
	assert(old.find_child("ImpactLayers",false,false) == null)
	var layer: Node3D = new.find_child("ImpactLayers",false,false)
	assert(layer != null)
	assert(layer._points.size() >= 3 and layer._points.size() == layer._bursts.size())
	for t in [0.10,0.40,0.60,0.79]:
		old.sample(t)
		new.sample(t)
		assert(new._body.visible == old._body.visible)
		assert(new._body_mat.get_shader_parameter("phase") == old._body_mat.get_shader_parameter("phase"))
		for i in range(old._drops.size()):
			assert(new._drops[i].position.is_equal_approx(old._drops[i].position))
		assert(not layer._floor.visible and not layer._sheets[0].visible and not layer._sheets[1].visible)
	new.sample(0.94)
	assert(layer._floor.visible and layer._sheets[0].visible and layer._sheets[1].visible)
	for k in range(layer._points.size()):
		var start: float = layer._bursts[k]
		new.sample(start - .001)
		assert(not layer._rings[k].visible)
		new.sample(start + .04)
		assert(layer._rings[k].visible)
		new.sample(start + .32)
		assert(not layer._rings[k].visible)
	new.sample(1.70)
	assert(not layer._floor.visible and not layer._sheets[0].visible and not layer._sheets[1].visible)
	new.sample(0.0)
	for ring: MeshInstance3D in layer._rings:
		assert(not ring.visible)
	print("TIDAL_IMPACT_PASS parity, two splash sheets, six seeded contact arcs and cleanup")
	quit()
