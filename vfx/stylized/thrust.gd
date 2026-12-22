## A stab made from Binbun's flying slash (CC0): squeezed to a lance that shoots out along
## this node's +X and closes again.
extends Node3D

const REACH := 0.9
const SECONDS := 0.3

@onready var _lance: Node3D = $Lance


func _ready() -> void:
	_lance.hide()


func play() -> void:
	_lance.show()
	_lance.position.x = -REACH
	_lance.scale = Vector3(0.4, 0.8, 0.3)
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(_lance, "position:x", 0.0, SECONDS * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tween.tween_property(_lance, "scale", Vector3(1.0, 1.0, 0.3), SECONDS * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tween.chain().tween_property(_lance, "scale", Vector3(1.2, 0.05, 0.02), SECONDS * 0.6).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_lance.hide)
