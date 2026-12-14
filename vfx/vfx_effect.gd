## Root of a timeline-driven effect: an AnimationPlayer named "AnimationPlayer" holds
## an animation (default "play") that restarts each layer at its own time and keys
## lights, scale or shader values. This is how shipped games sequence their effects:
## one timeline per effect instead of timers scattered in code.
##
## One-shot: free itself when the animation ends (auto_free). Pooled or attached to a
## character: set auto_free off and call play() again whenever the move happens.
class_name VfxEffect
extends Node3D

signal finished

@export var autoplay := true
@export var auto_free := true
@export var animation := &"play"
@export_range(0.1, 4.0, 0.05) var time_scale := 1.0

@onready var _player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_player.animation_finished.connect(_on_finished)
	if autoplay:
		play.call_deferred()


func play() -> void:
	_player.speed_scale = time_scale
	_player.stop()
	_player.play(animation)


func _on_finished(_name: StringName) -> void:
	finished.emit()
	if auto_free and not Engine.is_editor_hint():
		queue_free()
