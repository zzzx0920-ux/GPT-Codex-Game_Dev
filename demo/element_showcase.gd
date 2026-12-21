## Element preset showcase: for each element the caster plays cast -> flight -> hit
## against a target dummy, then the other sets (electric slash, explosion, smoke,
## item pickup). Uses only the public API (ElementVfx, VfxSpawner), exactly as game
## code would. time_scale < 1 slows everything down for review.
extends Node3D

const ELECTRIC_SLASH := preload("res://vfx/extras/electric_slash.tscn")
const EXPLOSION := preload("res://vfx/extras/explosion.tscn")
const SMOKE := preload("res://vfx/extras/smoke_burst.tscn")
const PICKUP := preload("res://vfx/extras/item_pickup.tscn")
const SEGMENT := 2.4

@export_range(0.1, 1.0, 0.05) var time_scale := 1.0
@export var loop := true

@onready var _label: Label3D = $Label
@onready var _hand: Marker3D = $Caster/Hand
@onready var _target: Marker3D = $Target/HitPoint

var _segments := []
var _i := -1
var _t := SEGMENT


func _ready() -> void:
	Engine.time_scale = time_scale
	$Camera3D.look_at_from_position(Vector3(1.8, 1.9, 4.1), Vector3(1.8, 1.05, 0))
	for e in [ElementVfx.Element.WATER, ElementVfx.Element.FIRE, ElementVfx.Element.VOID, ElementVfx.Element.ICE, ElementVfx.Element.LIGHTNING]:
		_segments.append({"name": ElementVfx.NAMES[e].capitalize() + "  cast > flight > hit", "element": e})
	for extra in [["Electric slash", ELECTRIC_SLASH, Vector3(1.2, 0.0, 0.0)], ["Item pickup", PICKUP, Vector3(1.6, 0.5, 0.8)],
			["Smoke burst", SMOKE, Vector3(2.2, 0.0, 0.3)], ["Explosion", EXPLOSION, Vector3(2.2, 0.0, 0.3)]]:
		_segments.append({"name": extra[0], "scene": extra[1], "at": extra[2]})
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--segment="):
			_i = int(arg.get_slice("=", 1)) - 1
			loop = false


func _process(delta: float) -> void:
	_t += delta
	if _t < SEGMENT:
		return
	_t = 0.0
	_i += 1
	if _i >= _segments.size():
		if not loop:
			set_process(false)
			return
		_i = 0
	var seg: Dictionary = _segments[_i]
	_label.text = seg["name"]
	if seg.has("element"):
		_play_element(seg["element"])
	else:
		VfxSpawner.spawn(seg["scene"], self, seg["at"])


func _play_element(e: ElementVfx.Element) -> void:
	ElementVfx.cast(e, self, _hand.global_position)
	await get_tree().create_timer(0.38).timeout
	ElementVfx.launch(e, self, _hand.global_position, _target.global_position, 8.0, 0.6)
