## MOBA-style delayed area blast: a ground telegraph fills up for `windup` seconds,
## then the impact plays (flash column, shockwave, spikes) and the effect frees itself.
## The telegraph ring and the shockwave both end exactly at `radius`, so what the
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
@onready var _emitters: Array[GPUParticles3D] = [$Column, $Shockwave, $Spikes]

var _playing := false


func _ready() -> void:
	# Own copies so several blasts with different team colours can coexist.
	_telegraph.material_override = _telegraph.material_override.duplicate()
	_telegraph.scale = Vector3(radius, 1.0, radius)
	for emitter in _emitters:
		emitter.emitting = false
		emitter.one_shot = true
		var pm := emitter.process_material.duplicate() as ParticleProcessMaterial
		pm.color = team_color.lerp(Color.WHITE, 0.15)
		emitter.process_material = pm
		emitter.scale = Vector3.ONE * radius
	_telegraph.material_override.set_shader_parameter("team_color", team_color)
	if autoplay:
		play()


func play() -> void:
	if _playing:
		return
	_playing = true
	var mat := _telegraph.material_override as ShaderMaterial
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, windup)
	tween.tween_callback(_impact)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade_out", v), 1.0, 0.0, 0.15)
	tween.tween_interval(0.6)
	tween.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _impact() -> void:
	for emitter in _emitters:
		emitter.restart()
