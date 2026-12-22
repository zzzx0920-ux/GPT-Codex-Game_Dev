## Plays finished third-party effects together as one: each child is an instance of a
## published preset (addons/), started after its own delay. This script only decides
## when things start and when the group is freed; the look belongs to the presets.
##
## Same contract as VfxEffect: autoplay + auto_free for one-shots, or switch both off,
## attach it to a character and call play() every time the move happens.
class_name VfxSequence
extends Node3D

signal finished

@export var autoplay := true
@export var auto_free := true
## Seconds until `finished` (and freeing, with auto_free).
@export_range(0.1, 20.0, 0.05, "or_greater") var duration := 1.5
## Start time of each child in tree order. Missing entries start at 0.
@export var delays := PackedFloat32Array()
## Looping presets (smoke) are told to stop after this many seconds.
@export_range(0.05, 20.0, 0.05, "or_greater") var loop_time := 0.4

var _timeline: Tween


func _ready() -> void:
	if autoplay:
		play.call_deferred()  # the spawner sets the position after add_child()


func play() -> void:
	if _timeline:
		_timeline.kill()
	_timeline = create_tween().set_parallel()
	for i in get_child_count():
		var child := get_child(i)
		var at: float = delays[i] if i < delays.size() else 0.0
		if at <= 0.0:
			_start(child)
		else:
			_timeline.tween_callback(_start.bind(child)).set_delay(at)
	_timeline.tween_callback(_on_finished).set_delay(duration)


func _start(child: Node) -> void:
	if child is UndaluxProjectile3D:
		child.fire(-child.global_basis.z)  # short max_range: only the splash is seen
	elif child is TerraluxFissure3D:
		child.rip_along(child.global_basis.z)  # a bare trigger() ignores the node's yaw
	elif child.has_method(&"is_one_shot") and not child.is_one_shot():
		child.play()
		create_tween().tween_callback(child.stop).set_delay(loop_time)
	elif child.has_method(&"trigger"):
		child.trigger()
	else:
		child.play()
		if child is VFXEffect and child.has_method(&"stop"):
			create_tween().tween_callback(child.stop).set_delay(loop_time)


func _on_finished() -> void:
	finished.emit()
	if auto_free:
		queue_free()
