## MOBA-style delayed area blast: a ground telegraph fills up for `windup` seconds,
## then the impact plays and the effect frees itself. The warning is GroundWarning's circle,
## the impact an ARCFLUX pulse, both finished MIT effects.
## The telegraph ring and the pulse ring both end exactly at `radius`, so what the
## player sees matches the hit area.
##
##   var blast := GROUND_BLAST.instantiate()
##   blast.radius = 1.5
##   blast.team_color = Color(0.25, 0.55, 1.0)   # ally blue; default is enemy red
##   add_child(blast)
##
## VfxSpawner.spawn() also works: it calls play() and waits for `finished`.
class_name GroundBlast
extends Node3D

signal finished

@export var radius: float = 1.0
@export var windup: float = 0.8
@export var team_color := Color(1.0, 0.28, 0.2)
@export var autoplay := true

@onready var _pulse: ArcfluxEMP3D = $Pulse

var _playing := false


func _ready() -> void:
	# An own copy, so blasts with different team colours can coexist.
	var palette: ArcfluxPalette = _pulse.palette.duplicate()
	palette.glow_color = team_color
	palette.core_color = team_color.lerp(Color.WHITE, 0.75)
	palette.light_color = team_color
	palette.spark_color = team_color.lerp(Color.WHITE, 0.4)
	_pulse.palette = palette
	# Scaling the node scales widths, sparks and flash together with the ring.
	_pulse.scale = Vector3.ONE * radius / _pulse.radius
	if autoplay:
		play()


func play() -> void:
	if _playing:
		return
	_playing = true
	GroundWarning.warn(self, "circle", global_position, Vector3.ZERO, radius, windup, _pulse.pulse, team_color)
	var tween := create_tween()
	tween.tween_interval(windup)
	tween.tween_interval(1.0)
	tween.tween_callback(func() -> void:
		finished.emit()
		queue_free())
