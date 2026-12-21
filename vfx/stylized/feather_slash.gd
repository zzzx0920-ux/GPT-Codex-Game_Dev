## Gives XSXB-Slash's textured trail the play() the other slashes have. The trail draws
## while its blade (Hilt to Tip, along +Y) moves, so play() only switches it on; what
## swings the blade is up to the parent (StylizedVfx, or your own weapon).
extends Node3D

@onready var _trail: XsxbSlashTrail = $Trail


func play() -> void:
	_trail.width_scale = 0.75 * global_basis.get_scale().x  # the recipe assumes a longer blade
	_trail.emitting = true
