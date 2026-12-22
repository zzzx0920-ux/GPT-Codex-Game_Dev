## Every GroundWarning shape in a row, enemy red on top and ally colour below. The arrow is
## the direction given. Run with F6.
extends Node3D

const SECONDS := 1.6


func _ready() -> void:
	$Camera3D.look_at_from_position(Vector3(0, 9.5, 8.5), Vector3(0, 0, 0.4))
	while is_inside_tree():
		for i in GroundWarning.SHAPES.size():
			for row in 2:
				GroundWarning.warn(self, GroundWarning.SHAPES[i], Vector3((i - 2) * 3.4, 0.0, row * 4.2 - 1.6),
						Vector3(0.4, 0, -1), 2.0 if GroundWarning.SHAPES[i] == "line" else 1.4, SECONDS, Callable(), GroundWarning.ALLY if row == 1 else GroundWarning.ENEMY)
		await get_tree().create_timer(SECONDS + 0.8).timeout
