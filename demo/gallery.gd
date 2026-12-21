## Effect gallery: shows one effect at a time, centred, with its name on screen,
## from a fixed 3/4 camera. Run this scene (F6) to look at each effect alone.
extends Node3D

const ITEMS := [
	{"name": "1. Fire", "info": "looping - gennai PYROLUX campfire (MIT)", "scene": "res://vfx/fire/fire.tscn", "time": 2.5, "loop": true},
	{"name": "2. Hit impact", "info": "one-shot - gennai EDGEFLUX (MIT)", "scene": "res://vfx/hit_impact/hit_impact.tscn", "time": 1.5, "at": Vector3(0, 0.6, 0)},
	{"name": "3. Sword slash", "info": "one-shot - gennai EDGEFLUX (MIT)", "scene": "res://vfx/slash/slash.tscn", "time": 1.5, "at": Vector3(-0.6, -0.3, 0)},
	{"name": "4. Rising slash", "info": "one-shot - gennai EDGEFLUX (MIT)", "scene": "res://vfx/slash/slash_rising.tscn", "time": 1.5, "at": Vector3(-0.6, -0.65, 0)},
	{"name": "5. Ground slam", "info": "shockwave, three fissures, spark - gennai (MIT)", "scene": "res://vfx/slam/slam.tscn", "time": 2.5, "at": Vector3.ZERO},
	{"name": "6. Ground blast (enemy)", "info": "telegraph fills up, ARCFLUX pulse lands on the ring", "scene": "res://vfx/ground_blast/ground_blast.tscn", "time": 2.2, "team": Color(1.0, 0.28, 0.2)},
	{"name": "7. Ground blast (ally)", "info": "same effect, team colour switched", "scene": "res://vfx/ground_blast/ground_blast.tscn", "time": 2.2, "team": Color(0.25, 0.6, 1.0)},
	{"name": "8. Explosion", "info": "one-shot - gennai PYROLUX (MIT)", "scene": "res://vfx/extras/explosion.tscn", "time": 2.8, "at": Vector3.ZERO},
	{"name": "9. Smoke burst", "info": "one-shot - gennai PYROLUX (MIT)", "scene": "res://vfx/extras/smoke_burst.tscn", "time": 2.8, "at": Vector3.ZERO},
	{"name": "10. Electric slash", "info": "one-shot - gennai EDGEFLUX + ARCFLUX (MIT)", "scene": "res://vfx/extras/electric_slash.tscn", "time": 1.6, "at": Vector3(-0.3, 0, 0)},
	{"name": "11. Item pickup", "info": "one-shot - REEBOO (MIT)", "scene": "res://vfx/extras/item_pickup.tscn", "time": 1.8, "at": Vector3(0, 0.6, 0)},
	{"name": "12. Stylized fire (GDQuest)", "info": "looping - used as published (MIT code)", "scene": "res://vfx/fire/fire_gdquest.tscn", "time": 2.0, "loop": true},
	{"name": "13. Pressure wave", "info": "one-shot - gennai BLASTLUX (MIT)", "scene": "res://addons/blastlux_fx/presets/3d/shockwave_pressure_disc.tscn", "time": 1.5, "loop": true, "at": Vector3(0, 0.7, 0), "scale": 0.25},
	{"name": "14. Cinder bolt", "info": "one-shot - gennai CINELUX (MIT)", "scene": "res://addons/cinelux_fx/presets/3d/bolt_cinder_heavy.tscn", "time": 1.6, "loop": true, "at": Vector3(-1.4, 0.6, 0.6), "yaw": -90.0},
	{"name": "15. Hit spark (REEBOO)", "info": "finished effect (MIT)", "scene": "res://addons/reeboo_vfx/effects/hit_spark.tscn", "time": 1.4, "at": Vector3(0, 0.6, 0)},
	{"name": "16. Slash (REEBOO)", "info": "finished effect (MIT)", "scene": "res://addons/reeboo_vfx/effects/slash.tscn", "time": 1.4, "at": Vector3(0, 0.0, 0)},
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
		_current.position = item.get("at", Vector3.ZERO)
		_current.rotation_degrees.y = item.get("yaw", 0.0)
		_current.scale = Vector3.ONE * float(item.get("scale", 1.0))
		add_child(_current)
	else:
		_current = VfxSpawner.spawn(scene, self, item["at"])
