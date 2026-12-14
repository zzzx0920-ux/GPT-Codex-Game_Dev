extends Node3D
## Impact-only overlays. Deterministic and scrub-safe: no GPU emission history.
const IMPACT_AT := 0.80
const MATERIAL := preload("res://vfx/tidal_breaker/tidal_impact.gdshader")
const MAP := preload("res://vfx/tidal_breaker/wave_foam_mask.png")
var _sheets: Array[MeshInstance3D] = []
var _sheet_mats: Array[ShaderMaterial] = []
var _rings: Array[MeshInstance3D] = []
var _ring_mats: Array[ShaderMaterial] = []
var _points: Array[Vector3] = []
var _bursts: Array[float] = []
var _floor: MeshInstance3D
var _floor_mat: ShaderMaterial

func _ready() -> void:
	var splash := _mesh_grid()
	for i in range(2):
		var mat := _material(0, -0.94 if i==0 else 0.66, 0.83 if i==0 else 0.62)
		mat.render_priority = 1
		var sheet := _mesh(splash,mat,"ContactSheet%d" % i)
		sheet.custom_aabb = AABB(Vector3(-1,-.1,-1),Vector3(3,2,2))
		sheet.position = Vector3(1.35 if i==0 else 1.43, .038, -.13 if i==0 else .18)
		_sheets.append(sheet)
		_sheet_mats.append(mat)
	_floor_mat = _material(1,0.0,1.0)
	var foam := PlaneMesh.new()
	foam.size = Vector2(3.25, 2.18)
	_floor = _mesh(foam,_floor_mat,"FoamFootprint")
	_floor.position = Vector3(1.02, .040, 0.0)
	var stamp := PlaneMesh.new()
	stamp.size = Vector2(.48,.32)
	for j in range(6):
		var mat := _material(2,j*.23,.45 + float(j%3)*.10)
		_ring_mats.append(mat)
		_rings.append(_mesh(stamp,mat,"DropReturn%d" % j))
	sample(0.0)

func bind_contacts(points: Array[Vector3], timestamps: Array[float]) -> void:
	_points = points
	_bursts = timestamps
	for i in range(mini(points.size(),_rings.size())):
		_rings[i].position = points[i] + Vector3(0, .043 + float(i)*.0008, 0)

func sample(t: float) -> void:
	if not is_instance_valid(_floor):
		return
	for i in range(_sheets.size()):
		var x := (t - IMPACT_AT - float(i)*.027)/.36
		_sheets[i].visible = x > 0.0 and x < 1.0
		_sheet_mats[i].set_shader_parameter("progress",clampf(x,0,1))
	var wash := (t - IMPACT_AT)/.82
	_floor.visible = wash > 0.0 and wash < 1.0
	_floor_mat.set_shader_parameter("progress",clampf(wash,0,1))
	for i in range(_rings.size()):
		var q := (t - _bursts[i])/.31 if i < _bursts.size() else -1.0
		_rings[i].visible = q > 0.0 and q < 1.0
		_ring_mats[i].set_shader_parameter("progress",clampf(q,0,1))

func _mesh(shape: Mesh, mat: Material, label: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = shape
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = mat
	add_child(node)
	return node

func _material(role: int, spin: float, intensity: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MATERIAL
	mat.set_shader_parameter("breakup_map",MAP)
	mat.set_shader_parameter("layer_role",role)
	mat.set_shader_parameter("turn",spin)
	mat.set_shader_parameter("strength",intensity)
	return mat

func _mesh_grid() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(13):
		for z in range(28):
			for p: Vector2i in [Vector2i(x,z), Vector2i(x,z+1), Vector2i(x+1,z),
				Vector2i(x+1,z), Vector2i(x,z+1), Vector2i(x+1,z+1)]:
				var uv := Vector2(p.x/13.0,p.y/28.0)
				st.set_uv(uv)
				st.add_vertex(Vector3(uv.x,.015,uv.y))
	st.index()
	return st.commit()
