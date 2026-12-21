## A painted beam between two points (AnvilFX's repair beam, stretched as its author
## intends). Made by StylizedVfx.beam(). Move the ends with set_ends(); stop() lets go.
class_name StylizedBeam
extends Node3D

const FOLDER := "res://effects/anvilfx-starter/repair-beam/repair-beam-"
const DRAWN := 0.88  # share of the cell's width the beam fills, measured on the sheets

var from: Vector3
var to: Vector3
var width := 1.0

var _strip: AnvilFXEffect3D
var _stopping := false


func _ready() -> void:
	process_priority = 100  # after whatever moves the ends and the camera
	_show("start", false)
	_strip.finished.connect(_show.bind("beam", true), CONNECT_ONE_SHOT)


func set_ends(new_from: Vector3, new_to: Vector3) -> void:
	from = new_from
	to = new_to


## Plays the release and frees the beam.
func stop() -> void:
	if _stopping:
		return
	_stopping = true
	_show("stop", false)
	_strip.finished.connect(queue_free, CONNECT_ONE_SHOT)


func _show(sheet: String, loop: bool) -> void:
	if _stopping and sheet != "stop":
		return
	if _strip:
		_strip.queue_free()
	_strip = AnvilFX.spawn3d(FOLDER + sheet + ".tscn", from,
			{"parent": self, "holdout": 0.0, "loop": loop, "billboard": 0})  # turned by _process, which can also stretch it
	_process(0.0)


func _process(_delta: float) -> void:
	var along := to - from
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(_strip) or along.length() < 0.01 or camera == null:
		return
	var middle := (from + to) * 0.5
	var up := (camera.global_position - middle).cross(along).normalized()
	if up == Vector3.ZERO:
		return
	var stretch := along.length() / (_strip.bounds().size.x * DRAWN)
	_strip.global_transform = Transform3D(Basis(along.normalized() * stretch, up * width, along.normalized().cross(up)), middle)
