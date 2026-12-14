## Arc band mesh for slash effects, built in code so its UVs are laid out for VFX:
## UV.x runs along the arc (0 = tail end, 1 = head end), UV.y across the band
## (0 = inner edge, 1 = outer blade edge). The band dips slightly toward the inner
## edge and rises along the arc, so it reads as a 3D swing rather than a flat ring.
@tool
class_name SlashArcMesh
extends ArrayMesh

@export var inner_radius := 0.45:
	set(v):
		inner_radius = v
		_rebuild()
@export var outer_radius := 1.0:
	set(v):
		outer_radius = v
		_rebuild()
@export_range(30.0, 340.0) var arc_degrees := 200.0:
	set(v):
		arc_degrees = v
		_rebuild()
@export var rise := 0.18:
	set(v):
		rise = v
		_rebuild()
@export var dip := 0.08:
	set(v):
		dip = v
		_rebuild()
@export_range(8, 128) var segments := 64:
	set(v):
		segments = v
		_rebuild()
@export_range(1, 8) var rings := 4:
	set(v):
		rings = v
		_rebuild()


func _init() -> void:
	_rebuild()


func _rebuild() -> void:
	clear_surfaces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var start := deg_to_rad(-arc_degrees * 0.5)
	var span := deg_to_rad(arc_degrees)
	for i in segments + 1:
		var u := float(i) / segments
		var a := start + span * u
		for j in rings + 1:
			var w := float(j) / rings
			var r := lerpf(inner_radius, outer_radius, w)
			var y := rise * u - dip * (1.0 - w)
			st.set_uv(Vector2(u, w))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(cos(a) * r, y, sin(a) * r))
	for i in segments:
		for j in rings:
			var a := i * (rings + 1) + j
			var b := a + rings + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(b + 1)
	st.generate_normals()
	st.commit(self)
