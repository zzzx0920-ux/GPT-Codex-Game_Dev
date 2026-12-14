## Twisted cone for thrust / drill effects, built in code with VFX UVs:
## UV.x runs along the length (0 = wide base behind, 1 = tip in front, +X),
## UV.y goes around the cone. A slash-style mask slid along UV.x makes the
## head shoot forward while the spiky tail wraps around in a spiral.
@tool
class_name ThrustConeMesh
extends ArrayMesh

@export var length := 1.8:
	set(v):
		length = v
		_rebuild()
@export var base_radius := 0.28:
	set(v):
		base_radius = v
		_rebuild()
@export var tip_radius := 0.02:
	set(v):
		tip_radius = v
		_rebuild()
@export var twist_degrees := 160.0:
	set(v):
		twist_degrees = v
		_rebuild()
@export_range(8, 64) var sides := 24:
	set(v):
		sides = v
		_rebuild()
@export_range(4, 64) var steps := 24:
	set(v):
		steps = v
		_rebuild()


func _init() -> void:
	_rebuild()


func _rebuild() -> void:
	clear_surfaces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps + 1:
		var u := float(i) / steps
		var r := lerpf(base_radius, tip_radius, pow(u, 0.8))
		var twist := deg_to_rad(twist_degrees) * u
		for j in sides + 1:
			var w := float(j) / sides
			var a := TAU * w + twist
			st.set_uv(Vector2(u, w))
			st.add_vertex(Vector3(u * length, cos(a) * r, sin(a) * r))
	for i in steps:
		for j in sides:
			var a := i * (sides + 1) + j
			var b := a + sides + 1
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(b + 1)
			st.add_index(b)
	st.generate_normals()
	st.commit(self)
