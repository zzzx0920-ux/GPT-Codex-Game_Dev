## Combo showcase: one character plays a 5-hit combo. Slash, rising slash and thrust
## stay attached to the character and are replayed; the ground slam is spawned at the
## impact point and frees itself, and the game code shakes the camera on impact.
extends Node3D

const SLAM := preload("res://vfx/slam/slam.tscn")
const MOVES := [
	{"name": "1  Slash", "time": 0.0},
	{"name": "2  Reverse slash", "time": 0.55},
	{"name": "3  Rising slash", "time": 1.1},
	{"name": "4  Thrust", "time": 1.85},
	{"name": "5  Ground slam", "time": 2.7},
]
const LOOP := 4.4

@onready var _slash: VfxSequence = $Character/Slash
@onready var _rising: VfxSequence = $Character/SlashRising
@onready var _thrust: VfxEffect = $Character/Thrust
@onready var _camera: Camera3D = $Camera3D
@onready var _label: Label3D = $MoveName

var _t := 0.0
var _next := 0
var _shake := 0.0
var _cam_base := Vector3(1.9, 2.0, 3.4)


func _ready() -> void:
	_camera.look_at_from_position(_cam_base, Vector3(0.7, 0.7, 0))


func _process(delta: float) -> void:
	_t += delta
	if _next < MOVES.size() and _t >= MOVES[_next]["time"]:
		_play(_next)
		_next += 1
	if _t >= LOOP:
		_t = 0.0
		_next = 0
	# Camera shake, decaying.
	_shake = maxf(_shake - delta * 3.0, 0.0)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.08 * _shake * _shake
	_camera.look_at_from_position(_cam_base + jitter, Vector3(0.7, 0.7, 0) + jitter * 0.5)


func _play(i: int) -> void:
	_label.text = MOVES[i]["name"]
	match i:
		0:
			_slash.get_node("Arc").flip = false
			_slash.play()
		1:
			_slash.get_node("Arc").flip = true
			_slash.play()
		2:
			_rising.play()
		3:
			_thrust.play()
		4:
			VfxSpawner.spawn(SLAM, self, Vector3(1.0, 0.0, 0.0))
			_shake = 1.0
