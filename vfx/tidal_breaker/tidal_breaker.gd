extends Node3D
## A continuous 3D breaker with a timed curl, a ripped white lip and shallow runout.
signal finished
const DURATION := 1.58
const PROFILE := preload("res://vfx/tidal_breaker/wave_profile_mask.png")
const CURRENT := preload("res://vfx/tidal_breaker/wave_current_mask.png")
const FOAM := preload("res://vfx/tidal_breaker/wave_foam_mask.png")
const BODY := preload("res://vfx/tidal_breaker/tidal_surface.gdshader")
const IMPACT := preload("res://vfx/tidal_breaker/tidal_impact.gd")
const WASH := preload("res://vfx/tidal_breaker/tidal_wash.gdshader")

@export var autoplay := true
@export var auto_free := true
@export var impact_layers := true
@export var surface_flow := true
var _impact: Node3D
var _body: MeshInstance3D
var _foot: MeshInstance3D
var _foot_mat: ShaderMaterial
var _wash: MeshInstance3D
var _body_mat: ShaderMaterial
var _wash_mat: ShaderMaterial
var _drops: Array[MeshInstance3D] = []
var _time := 0.0

func _ready() -> void:
	_body_mat = ShaderMaterial.new()
	_body_mat.shader = BODY
	_body_mat.set_shader_parameter("profiles", PROFILE)
	_body_mat.set_shader_parameter("foam_map", FOAM)
	_body_mat.set_shader_parameter("current_map", CURRENT)
	_body_mat.set_shader_parameter("surface_flow", surface_flow)
	_body = _new_mesh(_grid(), _body_mat)
	# The shader deforms the input grid well beyond its CPU AABB.
	_body.custom_aabb = AABB(Vector3(-2.6, -0.1, -1.6), Vector3(5.3, 2.2, 3.2))
	_wash_mat = ShaderMaterial.new()
	_wash_mat.shader = WASH
	_wash_mat.set_shader_parameter("detail_map", FOAM)
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.65, 2.32)
	_wash = _new_mesh(plane, _wash_mat)
	_wash.position = Vector3(0.82, 0.033, 0)
	_foot_mat = _wash_mat.duplicate() as ShaderMaterial
	_foot_mat.set_shader_parameter("base_only",true)
	_foot = _new_mesh(plane, _foot_mat)
	_foot.position = Vector3(-0.13, 0.025, 0)
	_foot.scale = Vector3(0.86, 1.0, 0.65)

	var droplet := SphereMesh.new()
	droplet.radius = 0.5
	droplet.height = 1.0
	droplet.radial_segments = 10
	droplet.rings = 5
	var winter := _paint(Color("#d8faff"))
	var blue := _paint(Color("#319ed3"))
	for i in range(34):
		_drops.append(_new_mesh(droplet, winter if i % 5 != 1 else blue))
	if impact_layers:
		_impact = Node3D.new()
		_impact.name = "ImpactLayers"
		_impact.set_script(IMPACT)
		add_child(_impact)
		_bind_drop_contacts()
	sample(0.0)
	set_process(autoplay)

func _process(dt: float) -> void:
	sample(_time + dt)
	if _time >= DURATION:
		set_process(false)
		finished.emit()
		if auto_free:
			queue_free()

func sample(seconds: float) -> void:
	_time = seconds
	if not is_instance_valid(_body):
		return
	if is_instance_valid(_impact):
		_impact.call("sample", seconds)
	_body.visible = seconds > 0.0 and seconds < 1.02
	_body_mat.set_shader_parameter("phase", seconds)
	var runoff := (seconds - 0.73) / 0.82
	_wash.visible = runoff > 0 and runoff < 1.0
	_wash_mat.set_shader_parameter("wash", runoff)
	var foot_age := seconds / 1.11
	_foot.visible = foot_age > 0 and foot_age < 1
	_foot.position.x = lerpf(-0.90,0.43,smoothstep(.10,.95,seconds))
	_foot_mat.set_shader_parameter("wash", foot_age)

	for i in range(_drops.size()):
		var drop := _drops[i]
		var arc := _trajectory(i)
		var age := seconds - arc[0]
		var life := arc[1]
		var start_y := arc[2]
		var dx := arc[3]
		var dy := arc[4]
		var dz := arc[5]
		var span := arc[6]
		var early := i < 12
		var y := start_y + dy * age - (3.9 if early else 4.7) * age * age
		drop.visible = age > 0 and age < life and y > 0.025
		if not drop.visible:
			continue
		var start_x := 0.35 if early else 1.15
		drop.position = Vector3(start_x + dx * age, y, span * 0.69 + dz * age)
		drop.rotation.z = -atan2(dx, dy - (7.8 if early else 9.4) * age)
		var l := age/life
		var thickness := (0.028 + float(i % 7) * 0.008) * (1.0-smoothstep(0.57,1.0,l))
		var elongation := (1.2+1.5*smoothstep(0.02,0.19,l))*(1.0 - .3*smoothstep(.42,.94,l))
		drop.scale = Vector3(thickness, thickness*elongation, thickness)

func _trajectory(i: int) -> Array[float]:
	var early := i < 12
	var born := (0.425 if early else 0.685) + float((i * 11) % 13) * (0.009 if early else 0.012)
	var life := (0.43 if early else 0.44) + float((i * 5) % 9) * 0.023
	var v := float((i * 17) % 31) / 30.0
	var span := v * 2.0 - 1.0
	var start_y := (1.05 if early else 0.13) * (1.0-0.6*absf(span*span*span))
	var dx := (0.65 if early else 1.48) + float((i * 23) % 19) * 0.064
	var dy := (0.84 if early else 1.85) + float((i * 13) % 17) * 0.087
	var dz := span * (0.47 if early else 1.32)
	return [born,life,start_y,dx,dy,dz,span]

func _bind_drop_contacts() -> void:
	var hits: Array[Vector3] = []
	var hits_at: Array[float] = []
	var previous := Vector3(0,0,8)
	for i in range(12,_drops.size()):
		var a := _trajectory(i)
		var root := (a[4] + sqrt(a[4]*a[4]+18.8*(a[2]-.025)))/9.4
		if root >= a[1]:
			continue
		var p := Vector3(1.15 + a[3]*root, 0, a[6]*.69 + a[5]*root)
		if p.distance_to(previous) < .23:
			continue
		hits.append(p)
		hits_at.append(a[0]+root)
		previous = p
		if hits.size() >= 6:
			break
	_impact.call("bind_contacts",hits,hits_at)

func _new_mesh(shape: Mesh, paint: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.material_override = paint
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _paint(color: Color) -> StandardMaterial3D:
	var p := StandardMaterial3D.new()
	p.albedo_color = color
	p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return p

func _grid() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(80):
		for z in range(46):
			for p: Vector2i in [Vector2i(x,z),Vector2i(x,z+1),Vector2i(x+1,z),
					Vector2i(x+1,z),Vector2i(x,z+1),Vector2i(x+1,z+1)]:
				var u := p.x / 80.0
				var v := p.y / 46.0
				st.set_color(Color.WHITE)
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(u, 0.0, v))
	# Connected body skirts add depth at the back; both stop short of the curl.
	for outer: float in [0.075, 0.925]:
		for ix in range(52):
			for iz in range(5):
				for p: Vector2i in [Vector2i(ix,iz), Vector2i(ix,iz+1), Vector2i(ix+1,iz),
						Vector2i(ix+1,iz), Vector2i(ix,iz+1), Vector2i(ix+1,iz+1)]:
					var u := p.x / 80.0
					st.set_uv(Vector2(u,outer))
					st.set_color(Color(p.y / 5.0, 0.0, 0.0))
					st.add_vertex(Vector3(u,p.y/5.0,outer))
	st.index()
	return st.commit()
