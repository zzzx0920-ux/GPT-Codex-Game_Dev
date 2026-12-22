## Finished stylized effects that ship with their own textures, played by name at a
## position and in a direction.
##
##   StylizedVfx.play("slash_steel", self, sword.global_position, -global_basis.z)
##   StylizedVfx.play("lightning_strike", get_tree().current_scene, hit_point)
##   StylizedVfx.shoot(get_tree().current_scene, muzzle.global_position, target_point, _on_hit)
##   StylizedVfx.beam(get_tree().current_scene, tool.global_position, target_point)
##   StylizedVfx.textures("explosion")      # the image files the effect is drawn with
##
## `position` and `direction` are world space. What direction does depends on the effect
## (see `aim` in CATALOG and docs/stylized_effects.md). One-shots free themselves; for a
## looping effect keep the returned node and free it, or parent it to something that moves.
class_name StylizedVfx
extends RefCounted

## How an effect uses `direction`:
## UP      stands on a surface: direction is the surface normal (default: straight up)
## FACE    a flat effect that looks along direction (default: towards +Z)
## SWING   a blade sweep in front of the attacker, direction is where the attack goes
## SPRAY   a burst whose long sparks fly along direction
## SLASH   a finished slash arc in front of the attacker, direction is where the attack goes
## AHEAD   flies, fires or strikes along direction
## FORWARD like AHEAD, for effects drawn along -Z
## POINT   a flipbook drawn pointing right, turned on screen to follow direction
## NONE    always upright or the same from every side, direction is ignored
enum Aim { UP, FACE, SWING, SLASH, AHEAD, FORWARD, SPRAY, POINT, NONE }

const _PARRY := "res://addons/xsxb_slash/examples/parry_fable/textures/"
const PARRY_IMAGES: Array[String] = [_PARRY + "flash.png", _PARRY + "smoke.png", _PARRY + "spark.png", _PARRY + "star.png"]

const MANEKI := preload("res://addons/maneki_vfx/maneki_vfx.gd")
const _M := "res://addons/maneki_vfx/examples/"

const CATALOG := {
	"explosion": {"scene": "res://addons/explosion_vfx_lite/scenes/expl_fireball.tscn", "aim": Aim.NONE, "time": 1.4},
	"fire_impact": {"scene": "res://addons/elemental_impacts_lite/scenes/elem_fire.tscn", "aim": Aim.NONE, "time": 1.4},
	"rune_circle": {"scene": "res://addons/magic_cast_vfx_lite/scenes/cast_rune_circle.tscn", "aim": Aim.NONE, "time": 1.8},
	"hit_spark": {"scene": "res://addons/emberset/effects/impact/hit_spark.tscn", "aim": Aim.NONE, "time": 1.6},
	"lightning_strike": {"scene": "res://addons/emberset/effects/lightning/lightning_strike.tscn", "aim": Aim.UP, "time": 2.2},
	"campfire": {"scene": "res://addons/emberset/effects/fire/campfire.tscn", "aim": Aim.UP},
	"loot_beam": {"scene": "res://addons/emberset/effects/loot/loot_beam_rare.tscn", "aim": Aim.UP},
	"portal": {"scene": "res://addons/emberset/effects/portal/arcane_portal.tscn", "aim": Aim.FACE},
	"slash_steel": {"scene": "res://addons/rigmatik_sword_slash_vfx/sword_slash/sword_slash.tscn", "aim": Aim.SWING, "time": 1.6},
	"slash_blood": {"scene": "res://addons/rigmatik_sword_slash_vfx/blood_slash/blood_slash.tscn", "aim": Aim.SWING, "time": 2.0},
	"slash_feather": {"scene": "res://vfx/stylized/feather_slash.tscn", "aim": Aim.SWING, "time": 1.4},
	"parry": {"scene": "res://vfx/stylized/parry.tscn", "aim": Aim.SPRAY, "time": 2.2, "images": PARRY_IMAGES},
	"parry_light": {"scene": "res://vfx/stylized/parry_light.tscn", "aim": Aim.NONE, "time": 2.2, "images": PARRY_IMAGES},
	"fire_slash": {"scene": "res://vfx/stylized/fire_slash.tscn", "aim": Aim.SLASH, "time": 0.8},
	"claw": {"scene": "res://addons/binbun_vfx_vol2/BattleFX/effects/claw/vfx_blank_claw.tscn", "aim": Aim.AHEAD, "time": 0.9, "generated": true},
	"muzzle_flash": {"scene": "res://addons/binbun_vfx/muzzle_flash/effects/big_flash/big_flash_01.tscn", "aim": Aim.AHEAD, "time": 0.19},
	"muzzle_flash_long": {"scene": "res://addons/binbun_vfx/muzzle_flash/effects/muzzle_flash/muzzle_flash_04.tscn", "aim": Aim.AHEAD, "time": 0.19},
	"fire_bolt": {"scene": "res://addons/binbun_vfx_vol2/ElementalMagicFX/effects/projectile/vfx_fire_projectile_01.tscn", "aim": Aim.AHEAD, "generated": true},
	"fire_ring": {"scene": "res://addons/binbun_vfx_vol2/ElementalMagicFX/effects/area/vfx_fire_area_01.tscn", "aim": Aim.UP, "generated": true},
	"dark_bolt": {"scene": "res://addons/binbun_vfx_vol2/DarkMagicFX/effects/projectile/vfx_evil_projectile_01.tscn", "aim": Aim.AHEAD, "generated": true, "tint": Color(0.5, 0.12, 1.0)},
	"dark_orb": {"scene": "res://addons/binbun_vfx_vol2/DarkMagicFX/effects/ball/vfx_ball_evil_01.tscn", "aim": Aim.NONE, "generated": true},
	"dark_ring": {"scene": "res://addons/binbun_vfx_vol2/DarkMagicFX/effects/area/vfx_evil_area_01.tscn", "aim": Aim.UP, "generated": true},
	"ball_lightning": {"scene": "res://addons/binbun_vfx_vol2/ElectricFX/effects/ball/vfx_ball_lightning_01.tscn", "aim": Aim.NONE, "generated": true},
	"zap": {"scene": "res://addons/binbun_vfx_vol2/ElectricFX/effects/zap/vfx_zap_lightning_01.tscn", "aim": Aim.UP, "time": 1.2, "generated": true},
	"sword_wave": {"scene": "res://addons/binbun_vfx_vol2/BattleFX/effects/slash/vfx_blank_slash.tscn", "aim": Aim.AHEAD, "flat": true, "generated": true, "tint": Color(0.25, 0.75, 1.0)},
	"thrust": {"scene": "res://vfx/stylized/thrust.tscn", "aim": Aim.AHEAD, "time": 0.6, "flat": true, "generated": true, "tint": Color(0.25, 0.75, 1.0)},
	"ice_spikes": {"scene": "res://vfx/stylized/ice_spikes.tscn", "aim": Aim.FORWARD, "time": 4.0, "generated": true},
	"level_up": {"scene": "res://addons/buff_pickup_vfx_lite/scenes/buff_levelup.tscn", "aim": Aim.NONE, "time": 1.8},
	"shield": {"scene": "res://addons/nojoule-energy-shield/shield_sphere.tscn", "aim": Aim.NONE, "generated": true},
	"loot_common": {"scene": "res://addons/binbun_vfx/loot_effects/effects/ground/ground_loot_vfx_common.tscn", "aim": Aim.UP, "generated": true},
	"loot_uncommon": {"scene": "res://addons/binbun_vfx/loot_effects/effects/ground/ground_loot_vfx_uncommon.tscn", "aim": Aim.UP, "generated": true},
	"loot_rare": {"scene": "res://addons/binbun_vfx/loot_effects/effects/ground/ground_loot_vfx_rare.tscn", "aim": Aim.UP, "generated": true},
	"loot_epic": {"scene": "res://addons/binbun_vfx/loot_effects/effects/ground/ground_loot_vfx_epic.tscn", "aim": Aim.UP, "generated": true},
	"loot_legendary": {"scene": "res://addons/binbun_vfx/loot_effects/effects/ground/ground_loot_vfx_legendary.tscn", "aim": Aim.UP, "generated": true},
	"loot_mythic": {"scene": "res://addons/binbun_vfx/loot_effects/effects/ground/ground_loot_vfx_mythic.tscn", "aim": Aim.UP, "generated": true},
	"bullet_concrete": {"scene": "res://addons/muzzlux_fx/presets/3d/impact_concrete.tscn", "aim": Aim.UP, "time": 1.5, "generated": true},
	"bullet_metal": {"scene": "res://addons/muzzlux_fx/presets/3d/impact_metal.tscn", "aim": Aim.UP, "time": 1.5, "generated": true},
	"bullet_wood": {"scene": "res://addons/muzzlux_fx/presets/3d/impact_wood.tscn", "aim": Aim.UP, "time": 1.5, "generated": true},
	"step_dust": {"scene": "res://addons/terralux_fx/presets/3d/footfall_dirt.tscn", "aim": Aim.UP, "time": 1.5, "generated": true},
	"fireworks": {"scene": "res://addons/didi_fireworks/fireworks_billboard.tscn", "aim": Aim.NONE, "generated": true},
	"rain": {"scene": "res://addons/nimblux_fx/presets/3d/rain_steady.tscn", "aim": Aim.NONE, "generated": true},
	"fireflies": {"scene": "res://addons/atmolux_fx/presets/3d/fireflies_forest_night.tscn", "aim": Aim.NONE, "generated": true},
	"impact": {"scene": _M + "impact_3d.vfx.json", "aim": Aim.NONE, "time": 1.2, "generated": true},
	"hit_steel": {"scene": "res://addons/edgeflux_fx/presets/3d/hit_spark_steel.tscn", "aim": Aim.UP, "time": 1.2, "generated": true},
	"hit_ice": {"scene": "res://addons/glacilux_fx/presets/3d/impact_shards.tscn", "aim": Aim.UP, "time": 2.0, "generated": true},
	"hit_dark": {"scene": "res://addons/glyphlux_fx/presets/3d/dark_impact.tscn", "aim": Aim.NONE, "time": 2.0, "generated": true, "trigger": true},
	"blast": {"scene": _M + "combat/explosion_3d.vfx.json", "aim": Aim.UP, "time": 3.0},
	"ground_slam": {"scene": _M + "combat/ground_slam_3d.vfx.json", "aim": Aim.UP, "time": 2.5, "generated": true},
	"meteor": {"scene": _M + "combat/meteor_crater_3d.vfx.json", "aim": Aim.UP, "time": 4.0},
	"ice_burst": {"scene": _M + "magic/ice_burst_3d.vfx.json", "aim": Aim.UP, "time": 3.0, "generated": true},
	"summon": {"scene": _M + "magic/summoning_circle_3d.vfx.json", "aim": Aim.UP, "time": 4.0, "generated": true},
	"charge_up": {"scene": _M + "feedback/charge_up_3d.vfx.json", "aim": Aim.NONE, "time": 2.0, "generated": true},
	"heal": {"scene": _M + "feedback/heal_aura_3d.vfx.json", "aim": Aim.UP, "time": 2.5, "generated": true},
	"buff": {"scene": _M + "magic/buff_spirals_3d.vfx.json", "aim": Aim.UP, "generated": true},
	"level_up_beam": {"scene": _M + "magic/level_up_3d.vfx.json", "aim": Aim.UP, "time": 3.0, "generated": true},
	"coins": {"scene": _M + "feedback/coin_burst_3d.vfx.json", "aim": Aim.UP, "time": 3.0, "generated": true},
	"water_splash": {"scene": _M + "nature/water_splash_3d.vfx.json", "aim": Aim.UP, "time": 2.0, "generated": true},
	"aura_poison": {"scene": "res://vfx/status/poison_aura.vfx.json", "aim": Aim.UP, "generated": true},
	"aura_burn": {"scene": "res://vfx/status/burn_aura.vfx.json", "aim": Aim.UP, "generated": true},
	"aura_frost": {"scene": "res://vfx/status/frost_aura.vfx.json", "aim": Aim.UP, "generated": true},
	"aura_curse": {"scene": "res://vfx/status/curse_aura.vfx.json", "aim": Aim.UP, "generated": true},
	"laser_muzzle": {"scene": "res://effects/anvilfx-starter/pulse-laser/pulse-laser-muzzle.tscn", "aim": Aim.POINT, "painted": true},
	"laser_flight": {"scene": "res://effects/anvilfx-starter/pulse-laser/pulse-laser-flight.tscn", "aim": Aim.POINT, "painted": true},
	"laser_hit": {"scene": "res://effects/anvilfx-starter/pulse-laser/pulse-laser-hit.tscn", "aim": Aim.POINT, "painted": true},
	"shell_impact": {"scene": "res://effects/anvilfx-starter/shell-impact/shell-impact.tscn", "aim": Aim.NONE, "painted": true},
	"ping_move": {"scene": "res://effects/anvilfx-starter/command-ping/command-ping-ping-move.tscn", "aim": Aim.NONE, "painted": true},
	"ping_attack": {"scene": "res://effects/anvilfx-starter/command-ping/command-ping-ping-attack.tscn", "aim": Aim.NONE, "painted": true},
	"repair_beam": {"scene": "res://effects/anvilfx-starter/repair-beam/repair-beam-beam.tscn", "aim": Aim.POINT, "painted": true},
	"repair_aura": {"scene": "res://effects/anvilfx-starter/repair-beam/repair-beam-aura.tscn", "aim": Aim.NONE, "painted": true},
}

## What shoot() plays at the start, on the way and at the target.
const BOLTS := {
	"laser": {"muzzle": "laser_muzzle", "flight": "laser_flight", "hit": "laser_hit"},
	"fire": {"flight": "fire_bolt", "hit": "fire_impact"},
	"dark": {"flight": "dark_bolt", "hit": "hit_dark"},
	"wave": {"flight": "sword_wave", "hit": "hit_spark"},
}

const SWING_TIME := 0.28
const SWING_HALF_ANGLE := 80.0
const SWING_TILT := 24.0


static func ids() -> PackedStringArray:
	return PackedStringArray(CATALOG.keys())


static func is_looping(id: String) -> bool:
	return id in ["campfire", "loot_beam", "portal", "laser_flight", "fire_bolt", "fire_ring", "dark_bolt",
			"dark_orb", "dark_ring", "sword_wave", "shield", "loot_common", "loot_uncommon",
			"loot_rare", "loot_epic", "loot_legendary", "loot_mythic", "fireworks", "rain", "fireflies",
			"ball_lightning", "repair_beam", "repair_aura", "buff", "aura_poison", "aura_burn", "aura_frost", "aura_curse"]


## Plays `id` at `position`. direction Vector3.ZERO keeps the effect's default.
static func play(id: String, parent: Node, position: Vector3, direction := Vector3.ZERO, size := 1.0) -> Node3D:
	if not CATALOG.has(id):
		push_error("StylizedVfx: unknown effect \"%s\". Known: %s" % [id, ", ".join(ids())])
		return null
	var entry: Dictionary = CATALOG[id]
	if entry.has("painted"):
		return _play_painted(id, entry, parent, position, direction, size)

	var spec: bool = entry["scene"].ends_with(".json")
	var fx: Node3D = _create_maneki(entry["scene"]) if spec else load(entry["scene"]).instantiate()
	# The packs name the same switches differently.
	for property: StringName in [&"autoplay", &"auto_play", &"loop", &"auto_free"]:
		if property in fx:
			fx.set(property, false)
	_own_materials(fx)
	if entry.has("tint"):
		tint(fx, entry["tint"])
	if fx is VFXControllerBB:
		fx.one_shot = true
	if spec and entry.has("time") and fx.core.sustained:
		fx.set_loops(1)  # it would hold its middle part until released
	var holder := Node3D.new()
	holder.name = id.to_pascal_case()
	parent.add_child(holder)
	holder.global_position = position
	if entry["aim"] == Aim.SWING:
		_add_swing(holder, fx, direction, size)
	else:
		if fx is EmbersetEffect:
			fx.size = size  # read once in _ready(); scales particles and light range as well
		else:
			fx.scale = Vector3.ONE * size
		holder.add_child(fx)
		match entry["aim"]:
			Aim.UP:
				if direction != Vector3.ZERO:
					holder.global_basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
			Aim.FACE:
				if direction != Vector3.ZERO:
					holder.global_basis = _facing(direction) * Basis(Vector3.UP, PI)
			Aim.SLASH:
				holder.global_basis = _tilted(holder, direction)
			Aim.AHEAD:
				# These are drawn along +X.
				var ahead := _tilted(holder, direction) if entry.has("flat") else _facing(direction if direction != Vector3.ZERO else Vector3.FORWARD)
				holder.global_basis = ahead * Basis(Vector3.UP, PI / 2.0)
			Aim.SPRAY, Aim.FORWARD:
				holder.global_basis = _facing(direction if direction != Vector3.ZERO else Vector3.FORWARD)
		if fx.has_method("play"):
			fx.play()
		elif entry.has("trigger"):
			fx.trigger()
	if entry.has("time"):
		holder.create_tween().tween_callback(holder.queue_free).set_delay(entry["time"])
	return holder


## A bolt that flies from `from` to `to`, and the hit there. `kind` is a key of BOLTS:
## "laser" (with a muzzle flash), "fire", "dark" or "wave". `on_hit` is called with the point when
## the bolt arrives. Returns the flying bolt.
static func shoot(parent: Node, from: Vector3, to: Vector3, on_hit := Callable(), speed := 18.0, size := 1.0, kind := "laser") -> Node3D:
	if not BOLTS.has(kind):
		push_error("StylizedVfx: unknown bolt \"%s\". Known: %s" % [kind, ", ".join(BOLTS.keys())])
		return null
	var parts: Dictionary = BOLTS[kind]
	var direction := to - from
	if parts.has("muzzle"):
		play(parts["muzzle"], parent, from, direction, size)
	var bolt := play(parts["flight"], parent, from, direction, size)
	var flight := bolt.create_tween()
	flight.tween_property(bolt, "global_position", to, maxf(from.distance_to(to) / speed, 0.02))
	flight.tween_callback(func() -> void:
		play(parts["hit"], parent, to, direction, size)
		if on_hit.is_valid():
			on_hit.call(to)
		bolt.queue_free())
	return bolt


## Lightning that jumps along `points`, two to four of them: the caster, then each enemy.
## `on_hit` is called with the number of the point (1, 2, 3) as the bolt reaches it.
static func chain(parent: Node, points: PackedVector3Array, on_hit := Callable()) -> Node3D:
	if points.size() < 2 or points.size() > 4:
		push_error("StylizedVfx: chain() needs two to four points, got %d" % points.size())
		return null
	var last := points.size() - 1
	var fx := _create_maneki(_M + "energy/chain_lightning_3d.vfx.json")
	fx.autofree = true
	fx.cull = false
	parent.add_child(fx)
	for i in 4:
		# Hops that are not needed shrink to nothing on the last point.
		fx.set_point(["hand", "t1", "t2", "t3"][i], points[mini(i, last)] + Vector3.UP * 0.01 * maxi(i - last, 0))
	fx.cue.connect(func(cue: String) -> void:
		var hop := cue.trim_prefix("hit_").to_int()
		if hop <= last and on_hit.is_valid():
			on_hit.call(hop))
	fx.play()
	return fx


## Plays any other maneki-vfx effect file (addons/maneki_vfx/examples/, or one of your own)
## and frees it when it ends. Returns maneki's own player.
static func play_file(path: String, parent: Node, position: Vector3, size := 1.0) -> Node3D:
	var fx := _create_maneki(path)
	fx.autofree = true
	fx.scale = Vector3.ONE * size
	parent.add_child(fx)
	fx.global_position = position
	fx.play()
	return fx


## How strong the full-screen flashes of these effects are, 0 to 1.
static var screen_flash := 0.2


static func _create_maneki(path: String) -> Node3D:
	MANEKI.flash_scale = screen_flash
	var fx: Node3D = MANEKI.create(path)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# With glow on, the heat-haze layers read a black screen texture in this renderer.
		var spec: Dictionary = fx.core.spec.duplicate()
		spec["layers"] = spec["layers"].map(func(layer: Dictionary) -> Dictionary:
			return layer.merged({"enabled": false}, true) if layer["type"] == "distortion" else layer)
		fx.core.spec = spec
	return fx


## Recolours a playing sword_wave, claw or other Binbun effect.
static func tint(effect: Node, color: Color) -> void:
	var colors := {"primary_color": color.lerp(Color.WHITE, 0.6), "secondary_color": color, "tertiary_color": color.darkened(0.7)}
	for part in effect.find_children("*", "GeometryInstance3D", true, false):
		var material := (part as GeometryInstance3D).material_override as ShaderMaterial
		if material == null:
			continue
		for parameter: String in colors:
			material.set_shader_parameter(parameter, colors[parameter])


## Binbun's scenes animate and colour materials that all copies of an effect share. Give
## each copy its own, before its animation starts and holds on to them.
static func _own_materials(effect: Node) -> void:
	for part in effect.find_children("*", "GeometryInstance3D", true, false):
		var material := (part as GeometryInstance3D).material_override as ShaderMaterial
		if material and material.shader and material.shader.resource_path.contains("/binbun_vfx"):
			part.material_override = material.duplicate()


## Ripples a playing "shield" where something hit it.
static func hit_shield(shield: Node3D, point: Vector3) -> void:
	shield.get_child(0).impact(point)


## Burns a mesh away to ash from `point` (its centre by default). Works on animated
## characters. The mesh node stays; restore() on the returned node brings it back.
static func dissolve(mesh: MeshInstance3D, point := Vector3.ZERO) -> CineluxDissolve3D:
	return Cinelux.apply(mesh, "ash", point)


## A painted beam held between two points. Call set_ends(from, to) on the returned node
## while they move, and stop() to let go.
static func beam(parent: Node, from: Vector3, to: Vector3, width := 1.0) -> StylizedBeam:
	var node := StylizedBeam.new()
	node.set_ends(from, to)
	node.width = width
	parent.add_child(node)
	return node


## Paths of the image files an effect is drawn with. Empty for the ones marked "generated"
## in CATALOG: their noise is made by Godot when they load.
static func textures(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not CATALOG.has(id):
		return out
	var scene: String = CATALOG[id]["scene"]
	if CATALOG[id].has("images"):
		return PackedStringArray(CATALOG[id]["images"])  # loaded by a recipe, not by the scene
	if CATALOG[id].has("painted"):
		# AnvilFX lists its sheets in effect.json; the scene name ends with the sheet's.
		var folder := scene.get_base_dir()
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("effect.json")))
		var only := scene.get_file().get_basename().trim_prefix(folder.get_file()).trim_prefix("-")
		for sheet: Dictionary in info["sheets"]:
			if only == "" or sheet["name"] == only:
				for layer: Dictionary in sheet["layers"]:
					out.append(folder.path_join(layer["file"]))
		return out
	if scene.ends_with(".json"):
		for asset: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(scene)).get("assets", {}).values().filter(func(a: Variant) -> bool: return a is Dictionary):
			out.append(asset["path"])
		return out
	_collect_textures(scene, out, {})
	out.sort()
	return out


static func _collect_textures(path: String, out: PackedStringArray, seen: Dictionary) -> void:
	for line in ResourceLoader.get_dependencies(path):
		var dependency := line.get_slice("::", 2) if "::" in line else line
		if seen.has(dependency):
			continue
		seen[dependency] = true
		if dependency.get_extension() in ["png", "webp", "jpg"]:
			out.append(dependency)
		elif dependency.get_extension() in ["tscn", "tres", "gd"]:
			_collect_textures(dependency, out, seen)


static func _play_painted(id: String, entry: Dictionary, parent: Node, position: Vector3, direction: Vector3, size: float) -> Node3D:
	# The dark multiply layer of these sheets draws as a box in the Compatibility renderer.
	var options := {"parent": parent, "scale": size, "holdout": 0.0, "loop": is_looping(id)}
	if entry["aim"] == Aim.POINT and direction != Vector3.ZERO:
		options["direction"] = direction.normalized()
	return AnvilFX.spawn3d(entry["scene"], position, options)


## The slash trails follow a moving weapon. This swings an invisible blade through an arc
## centred on `direction`, so the slash can be played from a point and a direction alone.
static func _add_swing(holder: Node3D, fx: Node3D, direction: Vector3, size: float) -> void:
	holder.global_basis = _tilted(holder, direction)
	var arm := Node3D.new()
	arm.rotation_degrees.y = SWING_HALF_ANGLE
	holder.add_child(arm)
	fx.scale = Vector3.ONE * size
	fx.rotation_degrees.x = -90.0  # the packs' blade is +Y; point it forward (-Z)
	arm.add_child(fx)
	fx.play()
	arm.create_tween().tween_property(arm, "rotation_degrees:y", -SWING_HALF_ANGLE, SWING_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Facing along direction with the sweep tilted towards the camera: a side view would see
## a level slash edge-on.
static func _tilted(holder: Node3D, direction: Vector3) -> Basis:
	var facing := _facing(direction if direction != Vector3.ZERO else Vector3.FORWARD)
	var tilt := -SWING_TILT
	var camera := holder.get_viewport().get_camera_3d()
	if camera and (camera.global_position - holder.global_position).dot(facing.x) < 0.0:
		tilt = SWING_TILT
	return facing * Basis(Vector3.BACK, deg_to_rad(tilt))


static func _facing(direction: Vector3) -> Basis:
	var d := direction.normalized()
	return Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 else Vector3.BACK)
