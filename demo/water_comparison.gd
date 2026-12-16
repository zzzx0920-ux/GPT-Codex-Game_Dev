extends Control
## Synchronized A/B. Each side has the same camera, light and floor.
const BASE := preload("res://vfx/tidal_roll/tidal_roll.tscn")
const REBUILD := preload("res://vfx/tidal_breaker/tidal_breaker.tscn")
const SURROUND := preload("res://vfx/tidal_breaker/tidal_surround.gd")
const CYCLE := 2.31
const PRE := 0.19
const FRAME_STEP := 1.0 / 60.0

var _cameras: Array[Camera3D] = []
var _effects: Array[Node3D] = []
var _status: Label
var _surrounds: Array[Node3D] = []
var _compare_surround := false
var _cycle := CYCLE
var _time := 0.0
var _manual_view := 0
var _capture := false
var _compare_impact := false
var _compare_surface := false
var _paused := false

func _ready() -> void:
	_capture = OS.get_cmdline_user_args().has("--capture")
	_compare_impact = scene_file_path.ends_with("water_impact_comparison.tscn")
	_compare_surface = scene_file_path.ends_with("water_surface_comparison.tscn")
	_compare_surround = scene_file_path.ends_with("water_surround_comparison.tscn")
	_cycle = 3.03 if _compare_surround else CYCLE
	var layout := HBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation",2)
	if _compare_surround:
		_panel(layout,REBUILD,"A   WAVE ONLY",true,true,false)
		_panel(layout,REBUILD,"B   WAVE + SURROUND",true,true,true)
	elif _compare_surface:
		_panel(layout,REBUILD,"A   BEFORE / FIXED FOAM",true,false)
		_panel(layout,REBUILD,"B   FLOWING CREST",true,true)
	elif _compare_impact:
		_panel(layout,REBUILD,"A   TIDAL BREAKER",false)
		_panel(layout,REBUILD,"B   IMPACT LAYERS",true)
	else:
		_panel(layout,BASE,"A   ORIGINAL",false)
		_panel(layout,REBUILD,"B   TIDAL BREAKER",false)
	_status = _label(self, Vector2(25,18), 20, Color("#d7e5f7"))
	_status.text = "WATER STUDY"
	if not _capture:
		var tip := _label(self,Vector2(24,0),16,Color("#a0b5d1"))
		tip.set_anchor(SIDE_TOP,1.0)
		tip.offset_top = -32
		tip.text = "1 SIDE   /   2 THREE-QUARTER   /   A AUTO   /   SPACE REPLAY   /   P PAUSE   /   ← → STEP   /   I IMPACT"
	_update()

func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_1:
			_manual_view = 1
			if not _paused:
				_time = 0.0
		KEY_2:
			_manual_view = 2
			if not _paused:
				_time = 0.0
		KEY_A:
			_manual_view = 0
			if not _paused:
				_time = 0.0
		KEY_SPACE:
			_time = floorf(_time/_cycle)*_cycle
		KEY_I:
			_paused = true
			var marker := 0.80
			if _compare_surround:
				marker = float(_surrounds[1].get("contact_time")) + 0.12
			_time = floorf(_time / _cycle) * _cycle + PRE + marker
		KEY_P:
			_paused = not _paused
		KEY_LEFT, KEY_RIGHT:
			_paused = true
			var start := floorf(_time / _cycle) * _cycle
			var local_time := _time - start
			var delta := FRAME_STEP if k.keycode == KEY_RIGHT else -FRAME_STEP
			_time = start + clampf(local_time + delta, 0.0, _cycle - 0.001)
		_:
			return
	_update()

func _process(dt: float) -> void:
	if not _paused:
		_time += dt
	_update()

func _update() -> void:
	var quarter := (_manual_view == 2) or (_manual_view == 0 and ((int(_time/_cycle) % 2 == 1) != _compare_surround))
	for camera in _cameras:
		var p := Vector3(2.38,1.58,5.4) if quarter else Vector3(0.0,0.99,6.30)
		if _compare_surround and quarter:
			p = Vector3(2.52,2.45,5.15)
		camera.look_at_from_position(p,Vector3(.15,.59,0))
	var beat := maxf(0.0,fposmod(_time,_cycle)-PRE)
	for effect in _effects:
		effect.call("sample",beat)
	for around in _surrounds:
		around.call("sample",beat)
	var moment := "SWELL" if beat < .30 else ("CURL" if beat < .63 else ("IMPACT" if beat < 1.00 else "RUNOUT"))
	_status.text = "WATER STUDY   /   %s   /   %s   /   %.3f s%s" % ["3/4 VIEW" if quarter else "SIDE VIEW", moment, beat, "  PAUSED" if _paused else ""]

func _panel(layout: HBoxContainer, scene: PackedScene, title: String, with_impact: bool, with_flow := false, with_surround := false) -> void:
	var frame := SubViewportContainer.new()
	layout.add_child(frame)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.stretch = true
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	frame.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#162538")
	vp.add_child(env)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 5.37
	vp.add_child(camera)
	camera.make_current()
	_cameras.append(camera)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220,220)
	floor_mesh.mesh = plane
	var slate := StandardMaterial3D.new()
	slate.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slate.albedo_color = Color("#142031")
	floor_mesh.material_override = slate
	if _compare_surround:
		floor_mesh.free()
		var surround := Node3D.new()
		surround.set_script(SURROUND)
		surround.set("enabled",with_surround)
		vp.add_child(surround)
		_surrounds.append(surround)
	else:
		vp.add_child(floor_mesh)

	var mark := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(4.95,0.004,0.013)
	mark.mesh = bar
	var blue := StandardMaterial3D.new()
	blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blue.albedo_color = Color("#334862")
	mark.material_override = blue
	if _compare_surround:
		mark.free()
	else:
		vp.add_child(mark)
		mark.position = Vector3(0.06,0.006,1.11)

	var effect := scene.instantiate() as Node3D
	effect.set("autoplay",false)
	effect.set("auto_free",false)
	if scene == REBUILD:
		effect.set("impact_layers",with_impact)
		effect.set("surface_flow",with_flow)
	vp.add_child(effect)
	_effects.append(effect)
	_label(frame,Vector2(24,61),28,Color("#fff1dc")).text = title

func _label(parent: Node, at: Vector2, px: int, colour: Color) -> Label:
	var n := Label.new()
	parent.add_child(n)
	n.position = at
	n.add_theme_font_size_override("font_size",px)
	n.add_theme_color_override("font_color",colour)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n
