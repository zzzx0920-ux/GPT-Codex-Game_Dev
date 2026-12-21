## One-line access to the element presets from game code (Dragonfly or any project).
##
##   ElementVfx.cast(ElementVfx.Element.FIRE, self, hand.global_position)
##   ElementVfx.launch(ElementVfx.Element.FIRE, get_tree().current_scene, from, to)
##   var flight := ElementVfx.attach_flight(ElementVfx.Element.ICE, my_projectile)   # my_projectile moves itself
##   ...on impact: flight.stop(); ElementVfx.hit(ElementVfx.Element.ICE, get_tree().current_scene, contact_point)
class_name ElementVfx
extends RefCounted

enum Element { WATER, FIRE, VOID, ICE }

const _NAMES := ["water", "fire", "void", "ice"]


static func scene_path(element: Element, stage: String) -> String:
	var n: String = _NAMES[element]
	return "res://vfx/elements/%s/%s_%s.tscn" % [n, n, stage]


static func cast(element: Element, parent: Node, position: Vector3) -> Node3D:
	return VfxSpawner.spawn(load(scene_path(element, "cast")), parent, position)


static func hit(element: Element, parent: Node, position: Vector3) -> Node3D:
	return VfxSpawner.spawn(load(scene_path(element, "hit")), parent, position)


static func attach_flight(element: Element, projectile: Node3D) -> ElementFlight:
	var flight: ElementFlight = load(scene_path(element, "projectile")).instantiate()
	projectile.add_child(flight)
	return flight


static func launch(element: Element, parent: Node, from: Vector3, to: Vector3, speed := 9.0, arc_height := 0.0) -> ElementProjectile:
	var p := ElementProjectile.new()
	p.setup(load(scene_path(element, "projectile")), load(scene_path(element, "hit")), from, to, speed, arc_height)
	parent.add_child(p)
	return p
