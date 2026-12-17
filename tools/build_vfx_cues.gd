extends SceneTree
## A placement and cue sheet for one Shuriken prefab. No vendor code or resources are loaded.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or not args[1].is_valid_int():
		_fail("Expected: -- <manifest.json> <package_index> <prefab_guid>")
		return
	var index := args[1].to_int()
	var guid := args[2].to_lower()
	if guid.length() != 32 or not guid.is_valid_hex_number(false) or index < 0:
		_fail("Invalid package index or GUID")
		return
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not manifest is Dictionary or manifest.get("schema") != "vfx_refs_v1":
		_fail("Expected a vfx_refs_v1 manifest")
		return
	var packages: Array = manifest["packages"]
	if index >= packages.size():
		_fail("Unknown package index")
		return
	var source: Dictionary = packages[index]["assets"].get(guid, {})
	if source.get("emitters", []).is_empty():
		_fail("No serialized Shuriken systems here. Inspect nested prefabs or VFX Graph separately.")
		return
	var base := Node3D.new()
	base.name = "SourceCues"
	base.set_meta("prefab_guid", guid)
	base.set_meta("unresolved_guids", source.get("unresolved", []))
	var path := "res://build/vfx_%d_%s.tscn" % [index, guid]
	var error := _build(source, base, path)
	base.free()
	if error:
		_fail(error)
		return
	print("VFX_CUES_SAVED ", path)
	quit(0)


func _fail(message: String) -> void:
	printerr(message)
	quit(1)


func _build(source: Dictionary, base: Node3D, path: String) -> String:
	if FileAccess.file_exists(path):
		return "Output already exists; move it before rebuilding."
	var transforms: Dictionary = source["transforms"]
	var nodes := {"0": base}
	var todo := transforms.keys()
	# Parent-first with cycle/missing-parent detection. Never use source text as node paths.
	while not todo.is_empty():
		var pending := []
		for key in todo:
			var t: Dictionary = transforms[key]
			if not nodes.has(t["parent"]):
				pending.append(key)
				continue
			var p = t["position"]
			var q = t["rotation"]
			var s = t["scale"]
			if p == null or q == null or s == null:
				return "Incomplete transform: %s" % key
			var rotation := Quaternion(-q[0], -q[1], q[2], q[3])
			if rotation.length_squared() < 0.000001:
				return "Invalid quaternion: %s" % key
			var n := Node3D.new()
			n.name = "T%d" % nodes.size()
			nodes[t["parent"]].add_child(n)
			n.owner = base
			n.set_meta("source_label", t["name"])
			n.set_meta("transform_id", key)
			# Reflect Z: convert Unity +Z forward into Godot -Z forward exactly once.
			var axes := Basis(rotation.normalized()) * Basis.from_scale(Vector3(s[0], s[1], s[2]))
			n.transform = Transform3D(axes, Vector3(p[0], p[1], -p[2]))
			n.visible = t["active"] == true
			nodes[key] = n
		if pending.size() == todo.size():
			return "Cyclic or incomplete transform hierarchy; flatten variants at source."
		todo = pending

	var clip := Animation.new()
	var count := 0
	for layer in source["emitters"]:
		var parent = nodes.get(layer["transform"])
		if parent == null:
			return "No source transform for particle layer " + str(layer["component"])
		var anchor := Marker3D.new()
		anchor.name = "Cue%d" % count
		count += 1
		parent.add_child(anchor)
		anchor.owner = base
		anchor.set_meta("component_id", layer["component"])
		anchor.set_meta("review_modules", layer["modules"].keys())
		anchor.set_meta("renderer_spec", layer["renderer"])
		anchor.set_meta("constant_ranges", layer["constant_ranges"])
		anchor.visible = false
		# An enabled trail can use a renderer with render mode None.
		var delay: Array = layer["constant_ranges"].get("startDelay", [])
		var speed := float(layer["settings"].get("simulationSpeed", "1"))
		if layer["hierarchy_active"] != true or delay.size() != 2 or delay[0] != delay[1] \
			or delay[0] < 0.0 or not is_equal_approx(speed, 1.0):
			anchor.set_meta("timing", "manual")
			continue
		var track := clip.add_track(Animation.TYPE_VALUE)
		clip.track_set_path(track, NodePath(str(base.get_path_to(anchor)) + ":visible"))
		# Sample the previous key on every evaluation. Discrete events alone can leave
		# stale visibility when seeking backward across several simultaneous cues.
		clip.value_track_set_update_mode(track, Animation.UPDATE_CONTINUOUS)
		clip.track_set_interpolation_type(track, Animation.INTERPOLATION_NEAREST)
		if delay[0] > 0:
			clip.track_insert_key(track, 0.0, false)
		clip.track_insert_key(track, delay[0], true)
		clip.length = maxf(clip.length, delay[0] + 0.1)
		anchor.set_meta("timing", "start_delay_only")

	var player := AnimationPlayer.new()
	player.name = "CueSheet"
	base.add_child(player)
	player.owner = base
	var library := AnimationLibrary.new()
	library.add_animation("source_start", clip)
	player.add_animation_library("", library)
	var scene := PackedScene.new()
	if scene.pack(base) != OK:
		return "Could not pack scene"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build")) != OK:
		return "Cannot create the output directory"
	if ResourceSaver.save(scene, path) != OK:
		return "Could not save scene"
	print("%d markers, %d constant-delay cues. Placement only, not a visual port." % [
			count, clip.get_track_count()])
	return ""
