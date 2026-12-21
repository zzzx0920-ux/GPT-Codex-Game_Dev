## MOBA-style delayed area blast: a ground telegraph fills up for `windup` seconds,
## then the impact plays (ARCFLUX pulse, a finished MIT effect) and the effect frees itself.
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

@onready var _telegraph: MeshInstance3D = $Telegraph
@onready var _pulse: ArcfluxEMP3D = $Pulse

var _playing := false


func _ready() -> void:
	# Own copies so several blasts with different team colours can coexist.
	_telegraph.material_override = _telegraph.material_override.duplicate()
	_telegraph.scale = Vector3(radius, 1.0, radius)
	_telegraph.material_override.set_shader_parameter("team_color", team_color)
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
	var mat := _telegraph.material_override as ShaderMaterial
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, windup)
	tween.tween_callback(_pulse.pulse)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade_out", v), 1.0, 0.0, 0.15)
	tween.tween_interval(1.0)
	tween.tween_callback(func() -> void:
		finished.emit()
		queue_free())
