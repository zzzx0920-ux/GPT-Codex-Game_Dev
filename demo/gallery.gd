## Effect gallery: shows one effect at a time, centred, with its name on screen,
## from a fixed 3/4 camera. Run this scene (F6) to look at each effect alone.
extends Node3D

const ITEMS := [
	{"name": "1. Fire", "info": "looping - GDQuest stylized fire (MIT), used as published", "scene": "res://vfx/fire/fire.tscn", "time": 2.5, "loop": true},
	{"name": "2. Hit impact", "info": "one-shot - flash, shockwave ring, spikes, debris", "scene": "res://vfx/hit_impact/hit_impact.tscn", "time": 2.0},
	{"name": "3. Sword slash", "info": "one-shot - arc band swept head to tail", "scene": "res://vfx/slash/slash.tscn", "time": 2.0},
	{"name": "4. Ground blast (enemy)", "info": "telegraph fills up, then impact on the ring", "scene": "res://vfx/ground_blast/ground_blast.tscn", "time": 2.5, "team": Color(1.0, 0.28, 0.2)},
	{"name": "5. Ground blast (ally)", "info": "same effect, team colour switched", "scene": "res://vfx/ground_blast/ground_blast.tscn", "time": 2.5, "team": Color(0.25, 0.6, 1.0)},
	{"name": "6. Hit spark (REEBOO)", "info": "finished effect, MIT - addons/reeboo_vfx", "scene": "res://addons/reeboo_vfx/effects/hit_spark.tscn", "time": 1.6},
	{"name": "7. Slash (REEBOO)", "info": "finished effect, MIT - addons/reeboo_vfx", "scene": "res://addons/reeboo_vfx/effects/slash.tscn", "time": 1.6},
	{"name": "8. Pickup sparkle (REEBOO)", "info": "finished effect, MIT - loops", "scene": "res://addons/reeboo_vfx/effects/pickup_sparkle.tscn", "time": 2.5, "loop": true},
]

@export var start_delay: float = 0.3
@export var loop_gallery := true

@onready var _title: Label3D = $Title
@onready var _info: Label3D = $Info

var _index := -1
var _elapsed := 0.0
var _slot_end := 0.0
var _current: Node3D


func _ready() -> void:
	$Camera3D.look_at_from_position(Vector3(1.05, 1.55, 2.1), Vector3(0, 0.55, 0))


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _slot_end:
		_next()


func _next() -> void:
	if is_instance_valid(_current):
		_current.queue_free()
	_index += 1
	if _index >= ITEMS.size():
		if not loop_gallery:
			set_process(false)
			return
		_index = 0
	var item: Dictionary = ITEMS[_index]
	_title.text = item["name"]
	_info.text = item["info"]
	_slot_end = _elapsed + float(item["time"])
	get_tree().create_timer(start_delay).timeout.connect(_spawn.bind(item))


func _spawn(item: Dictionary) -> void:
	var scene: PackedScene = load(item["scene"])
	if item.has("team"):
		var blast := scene.instantiate()
		blast.radius = 1.0
		blast.team_color = item["team"]
		add_child(blast)
		_current = blast
	elif item.get("loop", false):
		_current = scene.instantiate()
		add_child(_current)
	else:
		_current = VfxSpawner.spawn(scene, self, Vector3(0, 0.6, 0))
