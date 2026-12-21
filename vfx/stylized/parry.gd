## Gives XSXB-Slash's parry burst the play() the other effects have, and turns it so its
## long sparks, which the burst throws along its -X, fly along this node's -Z.
extends Node3D

## "perfect" is the big one, "normal" the lighter one.
@export_enum("perfect", "normal") var tier := "perfect"
## The recipe's clash sound.
@export var sound := false


func play() -> void:
	var burst: XsxbParryBurst = $Burst
	burst.sfx_enabled = sound
	burst.scale_mul = global_basis.get_scale().x
	# In the Compatibility renderer the heat-ripple ring draws black, so leave it out there.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		burst._refr_inst.layers = 0
	burst.trigger(tier, -1, Basis(Vector3.UP, -PI / 2.0))
