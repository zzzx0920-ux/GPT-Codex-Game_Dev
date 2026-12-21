class_name ArcfluxArcSet
extends RefCounted
## A set of short-lived or persistent arcs between pairs of points.
## Paths are stored in a normalised frame (unit length along +X) so an arc keeps its
## shape while its endpoints move; the shape is re-randomised on a timer.


class Arc:
	extends RefCounted
	var a: Vector3
	var b: Vector3
	## Direction the arc bows toward (perpendicular part is used).
	var up: Vector3 = Vector3.UP
	var life: float = -1.0
	var max_life: float = -1.0
	var width: float = 0.1
	var brightness: float = 1.0
	var flicker: float = 1.0
	var timer: float = 0.0
	## Both endpoints move by this velocity every update, so short arcs crawl.
	var drift: Vector3 = Vector3.ZERO
	var strands: Array[ArcfluxPath.Strand] = []


var shape: ArcfluxPath.Shape = ArcfluxPath.Shape.new()
var arcs: Array[Arc] = []
## Seconds between re-randomising each arc's path.
var rejitter_interval: float = 0.05
## Random brightness variation per re-randomise (0 = steady).
var flicker_amount: float = 0.45
var halo_width: float = 4.0
var _builder: ArcfluxRibbon = ArcfluxRibbon.new()


## Adds an arc. life < 0 keeps it until removed.
func add(a: Vector3, b: Vector3, width: float, life: float, up: Vector3, rng: RandomNumberGenerator) -> Arc:
	var arc: Arc = Arc.new()
	arc.a = a
	arc.b = b
	arc.width = width
	arc.life = life
	arc.max_life = life
	arc.up = up
	arc.timer = rng.randf() * rejitter_interval
	_regen(arc, rng)
	arcs.append(arc)
	return arc


func clear() -> void:
	arcs.clear()


func _regen(arc: Arc, rng: RandomNumberGenerator) -> void:
	var length: float = maxf(arc.a.distance_to(arc.b), 0.001)
	var raw: Array[ArcfluxPath.Strand] = ArcfluxPath.build(Vector3.ZERO, Vector3(length, 0.0, 0.0), shape, rng)
	var inv: float = 1.0 / length
	for st in raw:
		for i in st.points.size():
			st.points[i] = st.points[i] * inv
	arc.strands = raw
	arc.flicker = 1.0 - flicker_amount * rng.randf()


## Advances timers, drops expired arcs and rebuilds the mesh.
func update(delta: float, rng: RandomNumberGenerator, mesh: ArrayMesh) -> float:
	var i: int = 0
	while i < arcs.size():
		var arc: Arc = arcs[i]
		if arc.max_life > 0.0:
			arc.life -= delta
			if arc.life <= 0.0:
				arcs.remove_at(i)
				continue
		if arc.drift != Vector3.ZERO:
			arc.a += arc.drift * delta
			arc.b += arc.drift * delta
		arc.timer -= delta
		if arc.timer <= 0.0:
			arc.timer += rejitter_interval * rng.randf_range(0.7, 1.3)
			if arc.timer <= 0.0:
				arc.timer = rejitter_interval
			_regen(arc, rng)
		i += 1
	return rebuild(mesh)


## Returns the widest ribbon so callers can set a cull margin.
func rebuild(mesh: ArrayMesh) -> float:
	_builder.clear()
	for arc in arcs:
		var d: Vector3 = arc.b - arc.a
		var length: float = d.length()
		if length < 1e-5:
			continue
		var x: Vector3 = d / length
		var y: Vector3 = arc.up - x * arc.up.dot(x)
		if y.length_squared() < 1e-6:
			y = (Vector3.UP if absf(x.y) < 0.95 else Vector3.RIGHT)
			y = (y - x * y.dot(x))
		y = y.normalized()
		var z: Vector3 = x.cross(y)
		var basis: Basis = Basis(x * length, y * length, z * length)
		var env: float = 1.0
		if arc.max_life > 0.0:
			var t: float = 1.0 - arc.life / arc.max_life
			env = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.55, 1.0, t))
		var bright: float = arc.brightness * arc.flicker * env
		for st in arc.strands:
			var pts: PackedVector3Array = PackedVector3Array()
			pts.resize(st.points.size())
			for k in st.points.size():
				pts[k] = arc.a + basis * st.points[k]
			_builder.add_polyline(pts, st.widths, st.reveal, arc.width, st.level, st.brightness * bright)
			if halo_width > 0.0 and st.level == 0:
				# Heavily smoothed and decimated so the wide strip never folds over itself.
				var n: int = pts.size()
				var soft: PackedVector3Array = ArcfluxPath.smoothed(pts, maxi(2, floori(n / 4.0)), maxi(1, floori(n / 6.0)))
				_builder.add_polyline(soft, PackedFloat32Array(), PackedFloat32Array(), arc.width * halo_width, 0, bright, 1.0, PackedFloat32Array(), arc.width * halo_width * 0.6)
	_builder.commit(mesh)
	return _builder.max_width
