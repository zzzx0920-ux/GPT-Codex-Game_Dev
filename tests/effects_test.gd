## Headless check of the effect scenes and the ElementVfx API.
##   godot --headless --path . --fixed-fps 60 --script res://tests/effects_test.gd
extends SceneTree

var _checks := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("ERROR: FAIL " + what)


func _scenes(dir: String, out: PackedStringArray) -> PackedStringArray:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scenes(dir.path_join(d), out)
	return out


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var from := Vector3(0, 1, 0)
	var to := Vector3(4, 1, 0)

	for path in _scenes("res://vfx", []):
		var scene: PackedScene = load(path)
		_check(scene != null and scene.can_instantiate(), path + " loads")

	# Every one-shot frees itself.
	for path in _scenes("res://vfx", []):
		if "/handmade/" in path or "/stylized/" in path or "/fire/" in path and not "/elements/" in path:
			continue
		var node := VfxSpawner.spawn(load(path), stage, from)
		_check(node.global_position.is_equal_approx(from), path + " is placed")
		await _wait(5.0)
		_check(not is_instance_valid(node), path + " frees itself")

	for element: ElementVfx.Element in ElementVfx.Element.values():
		var n := ElementVfx.NAMES[element]
		for speed: float in [0.0, 10.0]:
			var hits: Array[Vector3] = []
			var times: Array[float] = []
			var start := Engine.get_physics_frames()
			var shot := ElementVfx.launch(element, stage, from, to, speed)
			shot.arrived.connect(func(p: Vector3) -> void:
				hits.append(p)
				times.append((Engine.get_physics_frames() - start) / 60.0))
			await _wait(1.2)
			_check(hits.size() == 1 and hits[0] == to, "%s launch arrives once at the target (speed %s): %s" % [n, speed, hits])
			if speed > 0.0 and element != ElementVfx.Element.LIGHTNING and not times.is_empty():
				_check(absf(times[0] - 0.4) < 0.15, "%s speed 10 m/s covers 4 m in 0.4 s, took %.2f" % [n, times[0]])
			await _wait(6.0)
			_check(not is_instance_valid(shot), n + " projectile frees itself")
		if element != ElementVfx.Element.LIGHTNING:
			var carrier := Node3D.new()
			stage.add_child(carrier)
			var flight := ElementVfx.attach_flight(element, carrier)
			_check(flight != null and flight.get_parent() == carrier, n + " attach_flight")
			carrier.free()
	await _check_stylized(stage, from, to)
	_check(stage.get_child_count() == 0, "nothing is left behind (%d nodes)" % stage.get_child_count())
	print("RESULT effects_test checks=%d failed=%d" % [_checks, _failed])
	quit(1 if _failed else 0)


func _check_stylized(stage: Node3D, from: Vector3, to: Vector3) -> void:
	for id in StylizedVfx.ids():
		var files := StylizedVfx.textures(id)
		_check(not files.is_empty(), id + " comes with textures")
		for file in files:
			_check(load(file) is Texture2D, file + " loads")
		var fx := StylizedVfx.play(id, stage, from, Vector3.RIGHT, 1.5)
		_check(fx != null and fx.global_position.is_equal_approx(from), id + " is played at the position")
		if fx == null:
			continue
		match StylizedVfx.CATALOG[id]["aim"]:
			StylizedVfx.Aim.UP:
				_check(fx.global_basis.y.is_equal_approx(Vector3.RIGHT), id + " stands along direction")
			StylizedVfx.Aim.FACE:
				_check(fx.global_basis.z.is_equal_approx(Vector3.RIGHT), id + " faces direction")
			StylizedVfx.Aim.SWING:
				_check((-fx.global_basis.z).is_equal_approx(Vector3.RIGHT), id + " swings along direction")
			StylizedVfx.Aim.SPRAY:
				_check((-fx.global_basis.z).is_equal_approx(Vector3.RIGHT), id + " sprays along direction")
			StylizedVfx.Aim.POINT:
				_check(fx.aim.is_equal_approx(Vector3.RIGHT), id + " points along direction")
		await _wait(4.0)
		if StylizedVfx.is_looping(id):
			_check(is_instance_valid(fx), id + " keeps looping")
			fx.free()
		else:
			_check(not is_instance_valid(fx), id + " frees itself")
	# Emberset reads its size once, on entering the tree, and applies it to its layers.
	var small := StylizedVfx.play("loot_beam", stage, from, Vector3.UP, 0.5)
	var large := StylizedVfx.play("loot_beam", stage, from, Vector3.UP, 2.0)
	var beam := NodePath("LootBeamRare/Beam")
	var ratio: Vector3 = large.get_node(beam).scale / small.get_node(beam).scale
	_check(ratio.is_equal_approx(Vector3.ONE * 4.0), "size scales Emberset effects")
	small.free()
	large.free()
	var hits: Array[Vector3] = []
	StylizedVfx.shoot(stage, from, to, func(p: Vector3) -> void: hits.append(p))
	await _wait(3.0)
	_check(hits == [to], "shoot() reports one hit at the target")
	var link := StylizedVfx.beam(stage, from, to)
	await _wait(1.0)
	link.set_ends(from, to * 2.0)
	await _wait(1.0)
	_check(is_instance_valid(link), "beam() stays until stopped")
	link.stop()
	await _wait(1.0)
	_check(not is_instance_valid(link), "beam() frees itself after stop()")
