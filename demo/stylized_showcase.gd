## Stylized effects with their inputs on screen: the point they are played at (dot), the
## direction they are given (arrow) and the texture files they are drawn with. Each effect
## plays three times, at three points and in three directions. Run with F6.
extends Node3D

const SHOTS := [
	{"at": Vector3(-2.6, 1.0, 0.0), "direction": Vector3(1, 0, 0)},
	{"at": Vector3(0.0, 0.7, 0.0), "direction": Vector3(1, 1.4, 0)},
	{"at": Vector3(2.6, 1.0, 0.0), "direction": Vector3(-1, 0, 0)},
]
const SIZES := {"slash_steel": 1.7, "slash_blood": 1.7, "slash_feather": 1.3, "parry": 1.0, "parry_light": 1.0,
		"ping_move": 2.4, "ping_attack": 2.4, "explosion": 0.8, "fire_impact": 1.0,
		"rune_circle": 1.2, "lightning_strike": 0.32, "portal": 0.7, "loot_beam": 0.8, "campfire": 1.3,
		"laser_muzzle": 3.0, "laser_hit": 3.0, "shell_impact": 2.4, "repair_beam": 2.0, "repair_aura": 1.6}
const AIMS := {
	StylizedVfx.Aim.UP: "direction = surface normal",
	StylizedVfx.Aim.FACE: "direction = where it faces",
	StylizedVfx.Aim.SWING: "direction = where the attack goes",
	StylizedVfx.Aim.SPRAY: "direction = where the sparks fly",
	StylizedVfx.Aim.POINT: "direction = where it points",
	StylizedVfx.Aim.NONE: "direction not used",
}

@export var seconds_per_effect := 2.4
@export var loop := true

var _index := -1
var _left := 0.0
var _playing: Array[Node3D] = []
var _queue := StylizedVfx.ids()

@onready var _name: Label = %Name
@onready var _info: Label = %Info
@onready var _thumbs: HBoxContainer = %Textures


func _ready() -> void:
	_queue.remove_at(_queue.find("laser_flight"))  # shown flying by the shoot() step
	_queue.append("shoot()")
	_queue.append("beam()")
	$Camera3D.look_at_from_position(Vector3(0, 1.7, 6.4), Vector3(0, 0.85, 0))
	for shot: Dictionary in SHOTS:
		_add_marker(shot["at"], shot["direction"])


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = seconds_per_effect
	_index += 1
	if _index >= _queue.size():
		if not loop:
			set_process(false)
			return
		_index = 0
	_show(_queue[_index])


func _show(id: String) -> void:
	for node in _playing:
		if is_instance_valid(node):
			node.queue_free()
	_playing.clear()
	_name.text = id
	if id == "shoot()":
		_info.text = "StylizedVfx.shoot(parent, from, to): muzzle, flight and hit"
		_show_textures("laser_flight")
		for shot: Dictionary in SHOTS:
			StylizedVfx.shoot(self, shot["at"], shot["at"] + shot["direction"].normalized() * 2.0, Callable(), 6.0, 3.0)
		return
	if id == "beam()":
		_info.text = "StylizedVfx.beam(parent, from, to): stretched between two points"
		_show_textures("repair_beam")
		for shot: Dictionary in SHOTS:
			_playing.append(StylizedVfx.beam(self, shot["at"], shot["at"] + shot["direction"].normalized() * 1.8, 2.0))
		return
	_info.text = AIMS[StylizedVfx.CATALOG[id]["aim"]]
	_show_textures(id)
	for shot: Dictionary in SHOTS:
		_playing.append(StylizedVfx.play(id, self, shot["at"], shot["direction"], SIZES.get(id, 1.0)))


func _show_textures(id: String) -> void:
	for child in _thumbs.get_children():
		child.queue_free()
	for path in StylizedVfx.textures(id):
		var box := VBoxContainer.new()
		var image := TextureRect.new()
		image.texture = load(path)
		image.custom_minimum_size = Vector2(110, 110)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var caption := Label.new()
		caption.text = path.get_file()
		caption.add_theme_font_size_override("font_size", 11)
		caption.custom_minimum_size.x = 110
		caption.clip_text = true
		box.add_child(image)
		box.add_child(caption)
		_thumbs.add_child(box)


func _add_marker(at: Vector3, direction: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.45, 0.35)
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	for part: Array in [[SphereMesh.new(), Vector3.ZERO], [CylinderMesh.new(), Vector3(0, 0.3, 0)], [CylinderMesh.new(), Vector3(0, 0.64, 0)]]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = part[0]
		mesh.position = part[1]
		mesh.material_override = material
		root.add_child(mesh)
	var dot: SphereMesh = root.get_child(0).mesh
	dot.radius = 0.045
	dot.height = 0.09
	var shaft: CylinderMesh = root.get_child(1).mesh
	shaft.top_radius = 0.01
	shaft.bottom_radius = 0.01
	shaft.height = 0.6
	var head: CylinderMesh = root.get_child(2).mesh
	head.top_radius = 0.0
	head.bottom_radius = 0.04
	head.height = 0.11
