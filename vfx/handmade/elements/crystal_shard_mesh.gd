## Faceted ice crystal for VFX, built in code: a hexagonal prism with pointed ends,
## flat-shaded (split normals) so toon bands read as cut facets. Points along +Y,
## so particles with Align Y fly tip-first. UV.y runs base (0) -> tip (1).
@tool
class_name CrystalShardMesh
extends ArrayMesh

@export var length := 1.0:
	set(v):
		length = v
		_rebuild()
@export var radius := 0.16:
	set(v):
		radius = v
		_rebuild()
@export_range(3, 8) var sides := 6:
	set(v):
		sides = v
		_rebuild()
@export_range(0.05, 0.6) var tip_fraction := 0.3:
	set(v):
		tip_fraction = v
		_rebuild()
@export var twist_seed := 0:
	set(v):
		twist_seed = v
		_rebuild()


func _init() -> void:
	_rebuild()


func _rebuild() -> void:
	clear_surfaces()
	var rng := RandomNumberGenerator.new()
	rng.seed = twist_seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := -length * 0.5
	var y_low := y0 + length * 0.12
	var y_high := y0 + length * (1.0 - tip_fraction)
	var y1 := y0 + length
	var ring_lo: Array[Vector3] = []
	var ring_hi: Array[Vector3] = []
	for i in sides:
		var a := TAU * i / sides
		var r := radius * rng.randf_range(0.85, 1.1)
		ring_lo.append(Vector3(cos(a) * r, y_low, sin(a) * r))
		ring_hi.append(Vector3(cos(a) * r * 0.92, y_high, sin(a) * r * 0.92))
	var base := Vector3(0, y0, 0)
	var tip := Vector3(rng.randf_range(-0.03, 0.03), y1, rng.randf_range(-0.03, 0.03))
	for i in sides:
		var j := (i + 1) % sides
		_tri(st, base, ring_lo[j], ring_lo[i], 0.0, 0.12)
		_quad(st, ring_lo[i], ring_lo[j], ring_hi[j], ring_hi[i], 0.12, 1.0 - tip_fraction)
		_tri(st, ring_hi[i], ring_hi[j], tip, 1.0 - tip_fraction, 1.0)
	st.commit(self)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, v0: float, v1: float) -> void:
	# Outward facet normal (the side triangles wind counter-clockwise seen from outside).
	var n := (c - a).cross(b - a).normalized()
	for p in [a, b, c]:
		st.set_normal(n)
		st.set_uv(Vector2(atan2(p.z, p.x) / TAU + 0.5, remap(p.y, -length * 0.5, length * 0.5, 0.0, 1.0)))
		st.add_vertex(p)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, v0: float, v1: float) -> void:
	_tri(st, a, b, c, v0, v1)
	_tri(st, a, c, d, v0, v1)
