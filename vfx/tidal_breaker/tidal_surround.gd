extends Node3D
## Authored foreground contact. Supply the obstacle face position, normal and
## contact time; this node moves water accents, not rigid bodies or gameplay.
const WET := preload("res://vfx/tidal_breaker/tidal_surround.gdshader")
const SPRAY := 22
@export var enabled := true
@export var contact_position := Vector3(1.47, 0.18, 0.49)
@export var surface_normal := Vector3(-0.87, 0.0, -0.48)
@export var contact_time := 0.81

var _floor_material: ShaderMaterial
var _stone_material: ShaderMaterial
var _spray: Array[MeshInstance3D] = []
var _pools: Array[MeshInstance3D] = []
var _pool_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	_floor_material = _wet_material(0,Color("#26384b"),Color("#34475a"))
	var slab := PlaneMesh.new()
	slab.size = Vector2(220,220)
	_node(slab,_floor_material,"StoneFloor")
	_stone_material = _wet_material(1,Color("#263a4b"),Color("#708191"))
	var rock := CylinderMesh.new()
	rock.top_radius = .39
	rock.bottom_radius = .49
	rock.height = .65
	rock.radial_segments = 6
	rock.rings = 1
	var stone := _node(rock,_stone_material,"ContactStone")
	stone.position = contact_position+Vector3(.36,.16,.10)
	stone.scale = Vector3(.96,1.10,.80)
	stone.rotation = Vector3(.08,.44,-.17)

	var marker := CylinderMesh.new()
	marker.top_radius = .24
	marker.bottom_radius = .36
	marker.height = .31
	marker.radial_segments = 5
	marker.rings = 1
	var rear := _node(marker,_wet_material(1,Color("#263746"),Color("#556779")),"RearStone")
	rear.position = Vector3(2.10,.16,-.56)
	rear.rotation.y = -.34

	var drops := SphereMesh.new()
	drops.radius = .5
	drops.height = 1.0
	drops.radial_segments = 8
	drops.rings = 4
	var edge := _paint(Color("#c9f2fc"))
	var blue := _paint(Color("#61b8dc"))
	for i in range(SPRAY):
		_spray.append(_node(drops, edge if i%4!=1 else blue, "ContactSpray%d" % i))
	var ring := TorusMesh.new()
	ring.inner_radius = .25
	ring.outer_radius = .27
	ring.rings = 30
	ring.ring_segments = 4
	for i in range(4):
		var m := _paint(Color("#91d4e8"))
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pools.append(_node(ring,m,"ContactReturn%d" % i))
		_pool_mats.append(m)
	sample(0.0)

func sample(t: float) -> void:
	if _floor_material == null:
		return
	var a := t-contact_time
	var wet := maxf(0.0,a) if enabled else 0.0
	_floor_material.set_shader_parameter("wet_age",wet)
	_stone_material.set_shader_parameter("wet_age",wet)
	var n := Vector3(surface_normal.x,0.0,surface_normal.z).normalized()
	if n.length_squared() < .01:
		n = Vector3.LEFT
	var tangent := n.cross(Vector3.UP).normalized()
	for i in range(_spray.size()):
		var d := a-_offset(i)
		var y := _height(d,i)
		var live := enabled and d>0.0 and y>.025 and d<.60
		var part := _spray[i]
		part.visible=live
		if live:
			part.position = _position(d,i,n,tangent)
			var vel := _velocity(i,n,tangent)+Vector3.UP*(_lift(i)-10.4*d)
			part.basis=Basis.looking_at(vel.normalized(),Vector3.UP)
			var w := (.032+.010*float(i%5))*(1.0-smoothstep(.27,.54,d))
			part.scale=Vector3(maxf(.002,w),maxf(.002,w),maxf(.002,w*(1.6+vel.length()*.43)))

	for j in range(_pools.size()):
		var i := [2,8,13,17][j] as int
		var v := _lift(i)
		var touchdown := (v + sqrt(v*v+20.8*(contact_position.y+float(i%4)*.036-.025)))/10.4
		var r := a-_offset(i)-touchdown
		var m := _pools[j]
		m.visible=enabled and r>=0.0 and r<.26
		if m.visible:
			var s := smoothstep(0.0,.26,r)
			var p := _position(touchdown,i,n,tangent)
			m.position=Vector3(p.x,.030,p.z)
			m.scale = Vector3(.22+s*.57,.25,.18+s*.50)
			_pool_mats[j].albedo_color.a=(1.0-s)*.70

func _offset(i: int) -> float:
	return float((i*5)%9)*.012

func _lift(i: int) -> float:
	return 1.24+float((i*7)%13)*.101

func _velocity(i: int,n: Vector3,b: Vector3) -> Vector3:
	var bias := 1.0 if i%5<3 else -1.0
	return b*bias*(.86+float((i*11)%13)*.09)+n*(.24+float(i%6)*.13)

func _height(d: float,i: int) -> float:
	return contact_position.y+float(i%4)*.036+_lift(i)*d-5.2*d*d

func _position(d: float,i: int,n: Vector3,b: Vector3) -> Vector3:
	var p := contact_position + b*(float((i*3)%11)-5.0)*.026 + _velocity(i,n,b)*d
	p.y=_height(d,i)
	return p

func _node(mesh: Mesh,mat: Material,label: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name=label
	m.mesh=mesh
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _wet_material(kind: int,a: Color,b: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader=WET
	m.set_shader_parameter("layer_kind",kind)
	m.set_shader_parameter("contact",contact_position)
	m.set_shader_parameter("dry_a",a)
	m.set_shader_parameter("dry_b",b)
	return m

func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=c
	return m
