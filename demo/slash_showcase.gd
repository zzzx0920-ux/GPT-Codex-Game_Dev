## Slash showcase: the slash stays attached to the stand-in character and is replayed
## (not re-created) every swing, alternating forward and reverse like a combo,
## the way Chop Chop drives its slash from the character. The camera slowly orbits.
extends Node3D

@export var swing_interval: float = 0.9
@export var orbit_speed: float = 0.25

@onready var _slash: VfxSequence = $Slash
@onready var _camera: Camera3D = $Camera3D

var _timer := 0.0
var _angle := 0.6
var _reverse := false


func _process(delta: float) -> void:
	_angle += orbit_speed * delta
	_camera.look_at_from_position(Vector3(sin(_angle) * 3.4, 2.1, cos(_angle) * 3.4), Vector3(0.4, 0.8, 0))
	_timer += delta
	if _timer >= swing_interval:
		_timer = 0.0
		# Reverse swing: the published slash has a switch for it.
		_slash.get_node("Arc").flip = _reverse
		_reverse = not _reverse
		_slash.play()
