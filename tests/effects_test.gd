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
	await _check_warnings(stage)
	await _check_helpers(stage)
	await _check_attacks(stage)
	await _check_character(stage)
	_check(stage.get_child_count() == 0, "nothing is left behind (%d nodes)" % stage.get_child_count())
	print("RESULT effects_test checks=%d failed=%d" % [_checks, _failed])
	quit(1 if _failed else 0)


func _check_stylized(stage: Node3D, from: Vector3, to: Vector3) -> void:
	for id in StylizedVfx.ids():
		var files := StylizedVfx.textures(id)
		_check(files.is_empty() == StylizedVfx.CATALOG[id].has("generated"), id + " comes with textures, or says it has none")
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
			StylizedVfx.Aim.SLASH:
				_check((-fx.global_basis.z).is_equal_approx(Vector3.RIGHT), id + " slashes along direction")
			StylizedVfx.Aim.AHEAD:
				_check(fx.global_basis.x.is_equal_approx(Vector3.RIGHT), id + " goes along direction")
			StylizedVfx.Aim.SPRAY, StylizedVfx.Aim.FORWARD:
				_check((-fx.global_basis.z).is_equal_approx(Vector3.RIGHT), id + " sprays along direction")
			StylizedVfx.Aim.POINT:
				_check(fx.aim.is_equal_approx(Vector3.RIGHT), id + " points along direction")
		await _wait(4.2)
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
	for kind: String in StylizedVfx.BOLTS:
		var hits: Array[Vector3] = []
		StylizedVfx.shoot(stage, from, to, func(p: Vector3) -> void: hits.append(p), 18.0, 1.0, kind)
		await _wait(3.0)
		_check(hits == [to], "shoot() %s reports one hit at the target" % kind)
	var link := StylizedVfx.beam(stage, from, to)
	await _wait(1.0)
	link.set_ends(from, to * 2.0)
	await _wait(1.0)
	_check(is_instance_valid(link), "beam() stays until stopped")
	link.stop()
	await _wait(1.0)
	_check(not is_instance_valid(link), "beam() frees itself after stop()")


func _check_warnings(stage: Node3D) -> void:
	for shape in GroundWarning.SHAPES:
		var landed := [0]
		var warning := GroundWarning.warn(stage, shape, Vector3(1, 0, 0), Vector3(1, 0.5, 0), 3.0, 0.5, func() -> void: landed[0] += 1)
		_check((-warning.global_basis.z).is_equal_approx(Vector3.RIGHT), shape + " warning points along direction, flat on the ground")
		await _wait(0.4)
		_check(landed[0] == 0, shape + " warning waits")
		await _wait(0.3)
		_check(landed[0] == 1, shape + " warning reports the hit once")
		await _wait(1.0)
		_check(not is_instance_valid(warning), shape + " warning frees itself")
	var ground := MeshInstance3D.new()
	stage.add_child(ground)
	GroundWarning.use_floor(ground)
	var on_floor := GroundWarning.warn(stage, "circle", Vector3.ZERO)
	_check(ground.material_overlay == GroundWarning.SURFACE, "use_floor() draws warnings on the floor")
	_check(on_floor.find_children("*", "MeshInstance3D", true, false).is_empty(), "a warning brings no plane of its own then")
	on_floor.free()
	ground.free()


func _check_helpers(stage: Node3D) -> void:
	var shield := StylizedVfx.play("shield", stage, Vector3.ZERO)
	await _wait(0.2)
	StylizedVfx.hit_shield(shield, Vector3(0.5, 0, 0))
	await _wait(0.2)
	_check(shield.get_child(0)._animate.has(true), "hit_shield() starts a ripple")
	shield.free()
	var first := StylizedVfx.play("claw", stage, Vector3.ZERO)
	var second := StylizedVfx.play("claw", stage, Vector3.ZERO)
	StylizedVfx.tint(first, Color.RED)
	var reds: Array = [first, second].map(func(fx: Node) -> Variant:
		return (fx.find_children("*", "GeometryInstance3D", true, false)[0].material_override as ShaderMaterial).get_shader_parameter("secondary_color"))
	_check(reds[0] == Color.RED and reds[1] != Color.RED, "tint() recolours one effect, not its copies")
	var claw: ShaderMaterial = first.find_child("Claw1", true, false).material_override
	var before: float = claw.get_shader_parameter("claw_factor")
	await _wait(0.1)
	_check(claw.get_shader_parameter("claw_factor") != before, "a tinted effect keeps animating")
	first.free()
	second.free()
	var body := MeshInstance3D.new()
	body.mesh = BoxMesh.new()
	stage.add_child(body)
	var burn := StylizedVfx.dissolve(body)
	await _wait(4.0)
	_check(burn != null and burn.get_state() == CineluxDissolve3D.State.DISSOLVED, "dissolve() burns a mesh away")
	body.free()


func _check_attacks(stage: Node3D) -> void:
	for attack in AttackVfx.names():
		var hits: Array = []
		var started := AttackVfx.strike(attack, stage, Vector3.ZERO, Vector3(3, 0, 0),
				func(point: Vector3, direction: Vector3) -> void: hits.append([point, direction]))
		_check(started, attack + " attack plays")
		await _wait(1.0)
		_check(hits.size() == 1 and hits[0][0].is_equal_approx(Vector3(3, 1, 0)) and hits[0][1].is_equal_approx(Vector3.RIGHT),
				attack + " attack reports one hit on the enemy, with its direction")
	var enemy := MeshInstance3D.new()
	enemy.mesh = BoxMesh.new()
	stage.add_child(enemy)
	HitReaction.play(enemy, Vector3.RIGHT, 10)
	_check(enemy.material_overlay != null, "a hit flashes the enemy")
	_check(Engine.time_scale < 1.0, "a hit stops the game for a moment")
	var until := Time.get_ticks_msec() + 3000
	while Engine.time_scale < 1.0 and Time.get_ticks_msec() < until:
		await process_frame
	_check(is_equal_approx(Engine.time_scale, 1.0), "the game speed comes back")
	await _wait(0.5)
	_check(enemy.material_overlay == null, "the flash ends")
	_check(is_equal_approx(enemy.position.x, HitReaction.PUSH), "a hit pushes the enemy back")
	enemy.free()
	await _wait(4.5)  # the longest attack effect


## The effects that work on an animated character: weapon trail, status, echoes, blink.
func _check_character(stage: Node3D) -> void:
	var points := PackedVector3Array([Vector3(0, 1, 0), Vector3(2, 1, 0), Vector3(4, 1, 1)])
	var hops: Array[int] = []
	var chain := StylizedVfx.chain(stage, points, func(hop: int) -> void: hops.append(hop))
	await _wait(2.0)
	_check(hops == [1, 2], "chain() reports each enemy once, in order: %s" % [hops])
	_check(not is_instance_valid(chain), "chain() frees itself")

	var knight: Node3D = load("res://addons/kaykit/knight.scn").instantiate()
	stage.add_child(knight)
	var skeleton: Skeleton3D = knight.find_child("Skeleton3D", true, false)
	for look in WeaponTrail.LOOKS:
		var trail := WeaponTrail.on_bone(skeleton, "handslot.r", Vector3(0, 0.25, 0), Vector3(0, 1.3, 0), look)
		await process_frame
		var hand := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("handslot.r"))
		_check(trail.tip.global_position.distance_to(hand * Vector3(0, 1.3, 0)) < 0.01, look + " trail follows the bone")
		trail.swing(0.2, true)
		_check(trail._trail.emitting, look + " trail draws during a swing")
		await _wait(0.4)
		_check(not trail._trail.emitting, look + " trail stops after the swing")
		trail.get_parent().free()
	await _wait(1.5)  # the sparks

	var mesh: MeshInstance3D = knight.find_child("Knight_Body", true, false)
	for status: String in StatusVfx.STATUSES:
		var fx := StatusVfx.apply(knight, status, 0.5)
		_check(mesh.material_overlay != null, status + " covers the body")
		await _wait(1.2)
		_check(not is_instance_valid(fx) and mesh.material_overlay == null, status + " ends by itself and leaves the body as it was")

	var before := stage.get_child_count()
	var echo := BodyEcho.leave(knight)
	_check(echo.get_child_count() > 3 and echo.get_child(0).mesh != null, "an echo copies the character")
	BodyEcho.dash(knight, 0.24)
	await _wait(1.5)
	_check(stage.get_child_count() == before, "the echoes fade and are gone")
	await BodyEcho.blink(knight, knight, Vector3(5, 0, 0), 0.2, 0.2)
	await process_frame
	_check(knight.global_position.is_equal_approx(Vector3(5, 0, 0)), "blink() moves the character")
	_check(mesh.mesh != null and mesh.get_child_count() == 0, "blink() leaves the character whole")
	knight.free()
