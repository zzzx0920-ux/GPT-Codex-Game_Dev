## One-line access to the element effects from game code.
##
##   ElementVfx.cast(ElementVfx.Element.FIRE, self, hand.global_position)
##   var shot := ElementVfx.launch(ElementVfx.Element.FIRE, get_tree().current_scene, from, to)
##   shot.arrived.connect(func(point: Vector3) -> void: apply_damage(point))
##   ElementVfx.hit(ElementVfx.Element.ICE, get_tree().current_scene, contact_point)
##
## The looks are finished MIT effects by gennai (addons/). They fly themselves, so for a
## projectile that your own code moves use attach_flight(), which still uses the
## handmade flight visuals and has no LIGHTNING version.
class_name ElementVfx
extends RefCounted

enum Element { WATER, FIRE, VOID, ICE, LIGHTNING }

const NAMES: Array[String] = ["water", "fire", "void", "ice", "lightning"]


static func scene_path(element: Element, stage: String) -> String:
	return "res://vfx/elements/%s/%s_%s.tscn" % [NAMES[element], NAMES[element], stage]


static func cast(element: Element, parent: Node, position: Vector3) -> Node3D:
	return VfxSpawner.spawn(load(scene_path(element, "cast")), parent, position)


static func hit(element: Element, parent: Node, position: Vector3) -> Node3D:
	return VfxSpawner.spawn(load(scene_path(element, "hit")), parent, position)


## Flies from `from` to `to` and plays the hit there. speed 0 keeps the published speed.
static func launch(element: Element, parent: Node, from: Vector3, to: Vector3, speed := 0.0, size := 1.0) -> ElementProjectile:
	var p := ElementProjectile.new()
	p.setup(element, from, to, speed, size)
	parent.add_child(p)
	return p


static func attach_flight(element: Element, projectile: Node3D) -> ElementFlight:
	if element == Element.LIGHTNING:
		push_error("ElementVfx: lightning is instant and has no flight visuals; use launch()")
		return null
	var n := NAMES[element]
	var flight: ElementFlight = load("res://vfx/handmade/elements/%s/%s_projectile.tscn" % [n, n]).instantiate()
	projectile.add_child(flight)
	return flight
