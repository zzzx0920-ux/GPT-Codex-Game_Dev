"""Generates game-ready element VFX presets (.tscn) from one shared set of templates.

  vfx/elements/<element>/<element>_cast.tscn        one-shot, at the caster's hand
  vfx/elements/<element>/<element>_projectile.tscn  looping flight visuals; parent it to a moving node
  vfx/elements/<element>/<element>_hit.tscn         one-shot, at the impact point
  vfx/extras/electric_slash.tscn, explosion.tscn, smoke_burst.tscn, item_pickup.tscn

Every preset is built from the same parts (cards, toon meshes, ring waves, toon smoke,
lights, one AnimationPlayer timeline); only the element spec below changes.
Run: python3 tools/build_element_presets.py
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from vfx_tscn import Scene, col, vec3, xform, rot_x, rot_z, mul

T = "res://vfx/shared/textures/"
K = "cc0_kenney/"   # CC0 soft glows from Kenney's Particle Pack (see vfx/shared/textures/cc0_kenney/README.md)
SH = "res://vfx/shared/shaders/"
# Screen-space refraction needs the Forward+/Mobile screen copy; off so presets look the same in every renderer.
DISTORT = False

ELEMENTS = {
    "water": dict(ramp="water_ramp.png", light=(0.4, 0.75, 1.0), core=((0.85, 0.97, 1), (0.35, 0.75, 1), (0.1, 0.35, 0.85), (1, 1, 1), (0.05, 0.15, 0.4)),
                  ring=((0.9, 1, 1), (0.3, 0.7, 1)), wobble=0.07, tint=(0.6, 0.85, 1.0), puff_ramp="water_ramp.png", burst="droplet", hit_ring="expand"),
    "fire": dict(ramp="fire_ramp.png", light=(1.0, 0.55, 0.2), core=((1, 0.95, 0.7), (1, 0.6, 0.2), (0.85, 0.25, 0.1), (1, 1, 0.85), (0.35, 0.05, 0.02)),
                 ring=((1, 0.95, 0.7), (1, 0.5, 0.15)), wobble=0.05, tint=(1.0, 0.6, 0.25), puff_ramp="smoke_ramp.png", burst="flame", hit_ring="expand"),
    "void": dict(ramp="void_ramp.png", light=(0.7, 0.3, 1.0), core=((0.55, 0.25, 0.85), (0.2, 0.06, 0.4), (0.05, 0.02, 0.1), (1, 0.55, 1), (0.9, 0.4, 1)),
                 ring=((1, 0.6, 1), (0.5, 0.15, 0.85)), wobble=0.04, tint=(0.75, 0.4, 1.0), puff_ramp="void_ramp.png", burst="swirl", hit_ring="implode"),
    "ice": dict(ramp="ice_ramp.png", light=(0.6, 0.85, 1.0), core=((0.42, 0.74, 1), (0.16, 0.42, 0.86), (0.05, 0.16, 0.48), (0.92, 0.98, 1), (0.05, 0.12, 0.35)), glow=0.45,
                ring=((0.95, 1, 1), (0.5, 0.8, 1)), wobble=0.0, tint=(0.75, 0.9, 1.0), puff_ramp="ice_ramp.png", burst="shard", hit_ring="expand"),
}


# ------------------------------------------------------------------ building blocks
def card_mat(s, tex, blend="add", facing=0, energy=2.0, energy_override=None, cut=0.5, core=0.75, ramp=None, frames=(1, 1), erode=0.0,
             outline=0.0, outline_color=(0.1, 0.05, 0.1), prio=1, stretch=1.0, ramp_scale=0.9, breakup=0.0, breakup_tex="perlin_noise.png",
             breakup_scale=1.0, soft=False):
    energy = energy_override if energy_override is not None else energy
    shader = s.ext_res("Shader", SH + ("vfx_card.gdshader" if blend == "add" else "vfx_card_mix.gdshader"))
    props = {"render_priority": prio, "shader": shader, "shader_parameter/mask_tex": s.ext_res("Texture2D", T + tex),
             "shader_parameter/facing": facing, "shader_parameter/energy": energy, "shader_parameter/cut": cut,
             "shader_parameter/core_cut": core, "shader_parameter/core_color": col((1, 1, 0.95)), "shader_parameter/stretch": stretch,
             "shader_parameter/erode": erode, "shader_parameter/frames_h": frames[0], "shader_parameter/frames_v": frames[1],
             "shader_parameter/outline_width": outline, "shader_parameter/outline_color": col(outline_color)}
    if soft:
        props["shader_parameter/soft"] = "true"
    if breakup > 0.0:
        props["shader_parameter/breakup"] = breakup
        props["shader_parameter/breakup_scale"] = breakup_scale
        props["shader_parameter/breakup_tex"] = s.ext_res("Texture2D", T + breakup_tex)
    if ramp:
        props["shader_parameter/use_ramp"] = "true"
        props["shader_parameter/ramp_scale"] = ramp_scale
        props["shader_parameter/ramp_tex"] = s.ext_res("Texture2D", T + ramp)
    return s.sub("ShaderMaterial", props, "card")


def toon_mat(s, e, use_life=True, dissolve_start=0.4, wobble=0.0, noise_speed=(0, -0.6), noise_scale=1.5, tint=True, rim=0.75):
    c = e["core"]
    props = {"render_priority": 0, "shader": s.ext_res("Shader", SH + "vfx_toon_mesh.gdshader"),
             "shader_parameter/color_light": col(c[0]), "shader_parameter/color_mid": col(c[1]), "shader_parameter/color_dark": col(c[2]),
             "shader_parameter/rim_color": col(c[3]), "shader_parameter/edge_color": col(c[4]), "shader_parameter/light_dir": vec3((-0.4, 0.8, 0.45)),
             "shader_parameter/band_light": 0.4, "shader_parameter/band_dark": -0.15, "shader_parameter/rim_threshold": rim,
             "shader_parameter/noise_tex": s.ext_res("Texture2D", T + "perlin_noise.png"), "shader_parameter/noise_scale": noise_scale,
             "shader_parameter/noise_speed": f"Vector2({noise_speed[0]:g}, {noise_speed[1]:g})",
             "shader_parameter/use_particle_life": "true" if use_life else "false", "shader_parameter/dissolve": 0.0,
             "shader_parameter/dissolve_start": dissolve_start, "shader_parameter/edge_width": 0.08, "shader_parameter/wobble": wobble,
             "shader_parameter/tint_with_particle_color": "true" if tint else "false"}
    return s.sub("ShaderMaterial", props, "toon")


def smoke_mat(s, ramp, outline=(0.25, 0.22, 0.26), erode_start=0.35):
    props = {"render_priority": 0, "shader": s.ext_res("Shader", SH + "vfx_toon_smoke.gdshader"),
             "shader_parameter/atlas_tex": s.ext_res("Texture2D", T + "toon_smoke_atlas.png"), "shader_parameter/ramp_tex": s.ext_res("Texture2D", T + ramp),
             "shader_parameter/frames_h": 2, "shader_parameter/frames_v": 2, "shader_parameter/light_dir": vec3((-0.4, 0.8, 0.5)),
             "shader_parameter/band_light": 0.3, "shader_parameter/band_dark": -0.15, "shader_parameter/outline_color": col(outline),
             "shader_parameter/outline_width": 0.06, "shader_parameter/erode_start": erode_start, "shader_parameter/erode_amount": 0.95}
    return s.sub("ShaderMaterial", props, "smoke")


def ring_mat(s, e, energy=1.4):
    return s.sub("ShaderMaterial", {"render_priority": 1, "shader": s.ext_res("Shader", SH + "vfx_ring_wave.gdshader"),
                                    "shader_parameter/noise_tex": s.ext_res("Texture2D", T + "perlin_noise.png"),
                                    "shader_parameter/edge_color": col(e["ring"][0]), "shader_parameter/body_color": col(e["ring"][1]),
                                    "shader_parameter/energy": energy, "shader_parameter/noise_scale": 4.0}, "ring")


def ring_mesh(s, inner=0.8):
    return s.sub("ArrayMesh", {"script": s.ext_res("Script", "res://vfx/slash/slash_arc_mesh.gd"), "inner_radius": inner, "outer_radius": 1.0,
                               "arc_degrees": 350.0, "rise": 0.0, "dip": 0.0, "segments": 96, "rings": 2}, "ring")


def crystal_mesh(s, length=0.5, radius=0.09, seed=1):
    return s.sub("ArrayMesh", {"script": s.ext_res("Script", "res://vfx/elements/crystal_shard_mesh.gd"), "length": length, "radius": radius,
                               "sides": 6, "tip_fraction": 0.32, "twist_seed": seed}, "crystal")


def quad(s, w, h=None):
    return s.sub("QuadMesh", {"size": f"Vector2({w:g}, {(h if h is not None else w):g})"}, "quad")


def sphere(s, r, mat=None, segs=24):
    p = {"radius": r, "height": r * 2, "radial_segments": segs, "rings": segs // 2}
    if mat:
        p["material"] = mat
    return s.sub("SphereMesh", p, "sphere")


def curve(s, pts):
    data = ", ".join(f"Vector2({x:g}, {y:g}), 0.0, 0.0, 0, 0" for x, y in pts)
    props = {"_data": f"[{data}]", "point_count": len(pts)}
    top = max(y for _, y in pts)
    if top > 1.0:
        props = {"max_value": f"{top + 0.5:g}", **props}
    c = s.sub("Curve", props, "curve")
    return s.sub("CurveTexture", {"curve": c}, "curvetex")


def grad(s, stops):
    g = s.sub("Gradient", {"offsets": "PackedFloat32Array(%s)" % ", ".join(f"{o:g}" for o, _ in stops),
                           "colors": "PackedColorArray(%s)" % ", ".join(", ".join(f"{v:g}" for v in (tuple(c) + (1,) * (4 - len(c)))) for _, c in stops)}, "grad")
    return s.sub("GradientTexture1D", {"gradient": g}, "gradtex")


def ppm(s, **kw):
    props = {"gravity": vec3(kw.pop("gravity", (0, 0, 0)))}
    for k, v in kw.items():
        props[k] = vec3(v) if isinstance(v, tuple) else (("true" if v else "false") if isinstance(v, bool) else v)
    return s.sub("ParticleProcessMaterial", props, "ppm")


def particles(s, name, parent, mat, mesh, pm, amount, life, expl=1.0, one_shot=True, local=False, emitting=False,
              origin=(0, 0, 0), basis=None, aabb=(-3, -3, -3, 6, 6, 6), fixed_fps=None, preprocess=0.0):
    props = {}
    if origin != (0, 0, 0) or basis:
        props["transform"] = xform(basis, origin)
    props.update({"material_override": mat, "cast_shadow": 0, "emitting": "true" if emitting else "false", "amount": amount,
                  "lifetime": life, "one_shot": "true" if one_shot else "false", "explosiveness": expl})
    if local:
        props["local_coords"] = "true"
    if preprocess > 0.0:
        props["preprocess"] = preprocess
    props["visibility_aabb"] = "AABB(%s)" % ", ".join(f"{v:g}" for v in aabb)
    props["process_material"] = pm
    props["draw_pass_1"] = mesh
    s.node(name, "GPUParticles3D", parent, props)


def light(s, name, parent, color, rng=3.0, energy=0.0, origin=(0, 0, 0)):
    s.node(name, "OmniLight3D", parent, {"transform": xform(None, origin), "light_color": col(color), "light_energy": energy, "omni_range": rng})


def flash_layer(s, parent, e, size=0.9, life=0.16, energy=2.6, origin=(0, 0, 0)):
    # Round first frame from a texture, not a primitive: the flare SDF (round core + rays,
    # interior gradient) cut high so only a hot disc with short rays shows, popping and shrinking.
    m = card_mat(s, "flare_sdf.png", energy=energy, cut=0.62, core=0.8, prio=4)
    pm = ppm(s, angle_min=-10.0, angle_max=10.0, scale_curve=curve(s, [(0, 0.6), (0.2, 1.0), (1, 0.0)]), color=col(e["tint"]))
    particles(s, "Flash", parent, m, quad(s, size * 0.9), pm, 1, life * 0.8, origin=origin, aabb=(-1.5, -1.5, -1.5, 3, 3, 3))
    # Radial impact streaks (from Picster's CC0 effect_2): an impact-frame burst of lines.
    m = card_mat(s, "impact_rays_mask.png", energy=energy * 0.9, cut=0.35, core=0.8, prio=3, erode=0.8)
    pm = ppm(s, angle_min=-180.0, angle_max=180.0, scale_curve=curve(s, [(0, 0.5), (0.3, 1.0), (1, 1.25)]), color=col(e["tint"]))
    particles(s, "Rays", parent, m, quad(s, size * 2.0), pm, 1, life * 1.3, origin=origin, aabb=(-2, -2, -2, 4, 4, 4))
    # ...with a smaller star glint turned 45 degrees so it does not read as a cross.
    m = card_mat(s, "burst_sdf.png", energy=energy * 0.8, cut=0.5, core=0.8, prio=4)
    pm = ppm(s, angle_min=-180.0, angle_max=180.0, scale_curve=curve(s, [(0, 0.2), (0.3, 1.0), (1, 0.0)]), color=col(e["tint"]))
    particles(s, "Glint", parent, m, quad(s, size * 0.6), pm, 1, life, origin=origin, aabb=(-1.5, -1.5, -1.5, 3, 3, 3))
    # Soft painted glow behind the toon shapes (CC0, Kenney): a halo and a long star.
    m = card_mat(s, K + "kenney_circle_05_mask.png", energy=1.2, cut=0.02, core=0.8, prio=0, soft=True, erode=1.0)
    pm = ppm(s, scale_curve=curve(s, [(0, 0.6), (0.3, 1.0), (1, 1.3)]), color=col(e["tint"]))
    particles(s, "Halo", parent, m, quad(s, size * 1.8), pm, 1, life * 1.8, origin=origin, aabb=(-2, -2, -2, 4, 4, 4))
    m = card_mat(s, K + "kenney_star_07_mask.png", energy=1.6, cut=0.02, core=0.7, prio=0, soft=True, erode=1.0)
    pm = ppm(s, angle_min=-12.0, angle_max=12.0, scale_curve=curve(s, [(0, 0.4), (0.2, 1.0), (1, 0.7)]), color=col(e["tint"]))
    particles(s, "Star", parent, m, quad(s, size * 2.2), pm, 1, life * 1.4, origin=origin, aabb=(-2, -2, -2, 4, 4, 4))


def element_cards(s, e, kind):
    """(material, mesh) for the element's signature particle shape."""
    if kind == "droplet":
        return card_mat(s, "droplet_sdf.png", facing=1, energy=1.6, cut=0.5, core=0.85, ramp=e["ramp"], prio=2), quad(s, 0.12, 0.2)
    if kind == "flame":
        return card_mat(s, "flame_atlas.png", energy=1.5, cut=0.5, core=0.97, ramp=e["ramp"], frames=(2, 2), erode=0.7, prio=2, energy_override=0.8,
                        ramp_scale=0.75, breakup=0.3, breakup_scale=0.8), quad(s, 0.4)
    if kind == "swirl":
        return card_mat(s, "swirl_sdf.png", blend="mix", energy=1.2, cut=0.5, core=1.1, ramp=e["ramp"], erode=0.6, outline=0.05,
                        outline_color=(0.02, 0.0, 0.05), prio=2, breakup=0.25, breakup_tex="cell_noise.png"), quad(s, 0.5)
    if kind == "shard":
        return toon_mat(s, e, dissolve_start=0.55, tint=False, rim=0.86), crystal_mesh(s, 0.42, 0.07, seed=3)
    raise ValueError(kind)


# ------------------------------------------------------------------ templates
def build_cast(name, e, path):
    s = Scene()
    root = "Pivot"
    s.node(root, "Node3D", ".", {})
    # Gather: element shapes pulled in toward the hand.
    m, mesh = element_cards(s, e, e["burst"])
    pm = ppm(s, emission_shape=2, emission_sphere_radius=0.75, radial_velocity_min=-2.6, radial_velocity_max=-1.9,
             angle_min=-180.0, angle_max=180.0, anim_offset_max=1.0, scale_min=0.5, scale_max=0.9, particle_flag_align_y=(e["burst"] in ("droplet", "shard")),
             scale_curve=curve(s, [(0, 0.4), (0.4, 1.0), (1, 0.2)]), color=col(e["tint"]))
    particles(s, "Gather", root, m, mesh, pm, 18, 0.35, 0.4, local=True, aabb=(-1.5, -1.5, -1.5, 3, 3, 3))
    # Ring closing in on the hand.
    pm = ppm(s, scale_curve=curve(s, [(0, 0.7), (0.7, 0.25), (1, 0.1)]))
    particles(s, "Ring", root, ring_mat(s, e, 1.2), ring_mesh(s, 0.86), pm, 1, 0.4, local=True, basis=rot_x(12), aabb=(-1.5, -1.5, -1.5, 3, 3, 3))
    # Charged core that pops when the spell is ready.
    pm = ppm(s, scale_curve=curve(s, [(0, 0.2), (0.6, 1.0), (0.85, 1.15), (1, 0.0)]))
    particles(s, "Core", root, toon_mat(s, e, dissolve_start=0.8, wobble=e["wobble"], noise_speed=(0.3, -0.8)), sphere(s, 0.16), pm, 1, 0.42, local=True,
              aabb=(-1, -1, -1, 2, 2, 2))
    flash_layer(s, root, e, size=0.9)
    light(s, "Light", root, e["light"], 2.5)
    for p, t in [("Pivot/Gather", 0.0), ("Pivot/Ring", 0.0), ("Pivot/Core", 0.05), ("Pivot/Flash", 0.34), ("Pivot/Rays", 0.34), ("Pivot/Glint", 0.34), ("Pivot/Halo", 0.34), ("Pivot/Star", 0.34)]:
        s.restart_at(p, t)
    s.value_keys("Pivot/Light:light_energy", [0, 0.34, 0.6], [0.4, 2.2, 0.0], [1, 0.5, 1])
    s.write(path, name, "Node3D", {"script": s.ext_res("Script", "res://vfx/vfx_effect.gd")}, anim_length=0.7)


def build_projectile(name, e, path):
    s = Scene()
    # Core faces travel direction (-Z). Ice uses a crystal; others a wobbling toon orb.
    if e["burst"] == "shard":
        s.node("Core", "MeshInstance3D", ".", {"transform": xform(rot_x(-90)), "cast_shadow": 0,
                                                 "mesh": crystal_mesh(s, 0.75, 0.15, seed=7),
                                                 "material_override": toon_mat(s, e, use_life=False, tint=False, rim=0.86)})
    else:
        # Texture orb instead of a sphere: a toon disc (from Kenney circle_05) coloured by the
        # element ramp with a hot core, and a ring (from Kenney circle_02) around it.
        disc = card_mat(s, "orb_disc_sdf.png", energy=1.0, cut=0.5, core=0.97, ramp=e["ramp"], ramp_scale=0.75, prio=4)
        s.node("Core", "MeshInstance3D", ".", {"cast_shadow": 0, "mesh": quad(s, 0.5), "material_override": disc})
        ring = card_mat(s, "orb_ring_sdf.png", energy=1.6, cut=0.55, core=0.85, prio=5)
        s.node("Shell", "MeshInstance3D", ".", {"cast_shadow": 0, "mesh": quad(s, 0.62), "material_override": ring})
    # Glow: a flickering soft flare around the core.
    gm = card_mat(s, K + "kenney_circle_05_mask.png", energy=e.get("glow", 0.9), cut=0.02, core=1.0, prio=0, soft=True)
    pm = ppm(s, angle_min=-180.0, angle_max=180.0, scale_min=0.8, scale_max=1.2, color=col(e["tint"]))
    particles(s, "Glow", ".", gm, quad(s, 1.5), pm, 2, 0.18, 0.0, one_shot=False, local=True, emitting=True, aabb=(-1, -1, -1, 2, 2, 2))
    # Trail: soft element-coloured dots left in world space, shrinking.
    tm = card_mat(s, "ember_mask.png", energy=1.4, cut=0.3, core=0.85, ramp=e["ramp"], erode=0.5, prio=1)
    pm = ppm(s, emission_shape=1, emission_sphere_radius=0.08, spread=180.0, initial_velocity_min=0.1, initial_velocity_max=0.4,
             scale_min=0.8, scale_max=1.3, scale_curve=curve(s, [(0, 1.0), (1, 0.0)]), color=col(e["tint"]))
    particles(s, "Trail", ".", tm, quad(s, 0.34), pm, 72, 0.42, 0.0, one_shot=False, emitting=True, fixed_fps=None)
    # Element-specific secondary trail.
    m, mesh = element_cards(s, e, e["burst"])
    if e["burst"] == "flame":
        pm = ppm(s, emission_shape=1, emission_sphere_radius=0.12, gravity=(0, 2.5, 0), anim_offset_max=1.0, angle_min=-20.0, angle_max=20.0,
                 scale_min=0.5, scale_max=0.9, scale_curve=curve(s, [(0, 0.6), (0.3, 1.0), (1, 0.2)]), color=col((1, 1, 1)))
        particles(s, "Secondary", ".", m, mesh, pm, 24, 0.4, 0.0, one_shot=False, emitting=True)
    elif e["burst"] == "droplet":
        pm = ppm(s, particle_flag_align_y=True, emission_shape=1, emission_sphere_radius=0.12, spread=180.0, initial_velocity_min=0.4,
                 initial_velocity_max=1.0, gravity=(0, -6, 0), scale_min=0.6, scale_max=1.0, color=col((1, 1, 1)))
        particles(s, "Secondary", ".", m, mesh, pm, 16, 0.45, 0.0, one_shot=False, emitting=True)
    elif e["burst"] == "swirl":
        pm = ppm(s, angle_min=-180.0, angle_max=180.0, angular_velocity_min=-540.0, angular_velocity_max=-360.0,
                 scale_curve=curve(s, [(0, 0.6), (0.3, 1.0), (1, 0.0)]), color=col((1, 1, 1)))
        particles(s, "Secondary", ".", m, mesh, pm, 10, 0.4, 0.0, one_shot=False, emitting=True)
    elif e["burst"] == "shard":
        pm = ppm(s, emission_shape=1, emission_sphere_radius=0.18, spread=180.0, initial_velocity_min=0.2, initial_velocity_max=0.6,
                 angular_velocity_min=-200.0, angular_velocity_max=200.0, particle_flag_rotate_y=True, scale_min=0.4, scale_max=0.8,
                 scale_curve=curve(s, [(0, 1.0), (1, 0.3)]))
        particles(s, "Secondary", ".", m, mesh, pm, 14, 0.5, 0.0, one_shot=False, emitting=True)
    light(s, "Light", ".", e["light"], 2.5, 1.4)
    s.write(path, name, "Node3D", {"script": s.ext_res("Script", "res://vfx/elements/element_flight.gd")})


def build_hit(name, e, path, scale=1.0, extra_smoke=0):
    s = Scene()
    k = scale
    flash_layer(s, ".", e, size=1.3 * k, life=0.16, energy=2.8)
    # Shock ring: water/fire/ice expand, void implodes.
    pts = [(0, 0.25), (0.35, 0.9), (1, 1.1)] if e["hit_ring"] == "expand" else [(0, 1.3), (0.6, 0.45), (1, 0.1)]
    pm = ppm(s, scale_curve=curve(s, [(x, y * k) for x, y in pts]))
    particles(s, "Ring", ".", ring_mat(s, e), ring_mesh(s, 0.86), pm, 1, 0.4, basis=rot_x(10), aabb=(-3, -3, -3, 6, 6, 6))
    pm = ppm(s, scale_curve=curve(s, [(x, y * k * 0.45) for x, y in pts]))
    particles(s, "Shock", ".", ring_mat(s, e, 1.8), ring_mesh(s, 0.9), pm, 1, 0.22, basis=rot_x(80), aabb=(-2, -2, -2, 4, 4, 4))
    # Burst of the element's shape.
    m, mesh = element_cards(s, e, e["burst"])
    b = e["burst"]
    if b == "droplet":
        pm = ppm(s, particle_flag_align_y=True, direction=(0, 1, 0.6), spread=70.0, initial_velocity_min=3.0 * k, initial_velocity_max=6.0 * k,
                 gravity=(0, -9, 0), scale_min=0.8 * k, scale_max=1.5 * k, color=col((1, 1, 1)))
        particles(s, "Burst", ".", m, mesh, pm, 26, 0.7, 0.95)
    elif b == "flame":
        pm = ppm(s, emission_shape=1, emission_sphere_radius=0.2 * k, direction=(0, 1, 0), spread=90.0, initial_velocity_min=1.5 * k,
                 initial_velocity_max=3.5 * k, gravity=(0, 2, 0), damping_min=2.0, damping_max=4.0, anim_offset_max=1.0, angle_min=-30.0,
                 angle_max=30.0, scale_min=0.8 * k, scale_max=1.4 * k, scale_curve=curve(s, [(0, 0.5), (0.2, 1.0), (1, 0.3)]), color=col((1, 1, 1)))
        particles(s, "Burst", ".", m, mesh, pm, 22, 0.6, 0.9)
    elif b == "swirl":
        pm = ppm(s, emission_shape=2, emission_sphere_radius=0.9 * k, radial_velocity_min=-3.0 * k, radial_velocity_max=-2.0 * k,
                 angle_min=-180.0, angle_max=180.0, angular_velocity_min=-600.0, angular_velocity_max=-300.0,
                 scale_curve=curve(s, [(0, 0.5), (0.3, 1.0), (1, 0.1)]), color=col((1, 1, 1)))
        particles(s, "Burst", ".", m, mesh, pm, 14, 0.45, 0.85)
    elif b == "shard":
        pm = ppm(s, particle_flag_align_y=True, direction=(0, 1, 0), spread=80.0, initial_velocity_min=3.5 * k, initial_velocity_max=6.5 * k,
                 gravity=(0, -7, 0), damping_min=2.0, damping_max=3.0, scale_min=0.7 * k, scale_max=1.4 * k)
        particles(s, "Burst", ".", m, mesh, pm, 16, 0.8, 0.95)
    if b == "flame":
        m2 = card_mat(s, K + "kenney_scorch_02_mask.png", energy=1.4, cut=0.05, core=0.7, ramp=e["ramp"], ramp_scale=1.2, prio=1, soft=True, erode=1.0)
        pm = ppm(s, angle_min=-180.0, angle_max=180.0, scale_curve=curve(s, [(0, 0.5), (0.25, 1.0), (1, 1.2)]), color=col((1, 1, 1)))
        particles(s, "Scorch", ".", m2, quad(s, 1.3 * k), pm, 2, 0.45, 0.9)
    elif b == "swirl":
        m2 = card_mat(s, K + "kenney_twirl_01_mask.png", energy=1.8, cut=0.05, core=0.8, prio=1, soft=True, erode=1.0)
        pm = ppm(s, angle_min=-180.0, angle_max=180.0, angular_velocity_min=-720.0, angular_velocity_max=-480.0,
                 scale_curve=curve(s, [(0, 1.3), (0.6, 0.6), (1, 0.2)]), color=col(e["tint"]))
        particles(s, "Twirl", ".", m2, quad(s, 1.6 * k), pm, 3, 0.45, 0.9)
    # Sparks: small velocity-stretched streaks for every element.
    sm = card_mat(s, "spark_sdf.png", facing=1, energy=2.4, cut=0.5, core=0.74, ramp=e["ramp"], prio=3)
    pm = ppm(s, particle_flag_align_y=True, direction=(0, 1, 0), spread=180.0, initial_velocity_min=3.0 * k, initial_velocity_max=7.0 * k,
             gravity=(0, -4, 0), damping_min=6.0, damping_max=10.0, scale_min=0.7, scale_max=1.3, color=col(e["tint"]))
    particles(s, "Sparks", ".", sm, quad(s, 0.05 * k, 0.32 * k), pm, 12, 0.35, 0.95)
    # A second, slower wave of sparks a few frames later so the hit does not end on one beat.
    pm = ppm(s, particle_flag_align_y=True, direction=(0, 1, 0), spread=180.0, initial_velocity_min=1.5 * k, initial_velocity_max=3.5 * k,
             gravity=(0, -3, 0), damping_min=4.0, damping_max=6.0, scale_min=0.5, scale_max=0.9, color=col(e["tint"]))
    particles(s, "Sparks2", ".", sm, quad(s, 0.04 * k, 0.22 * k), pm, 8, 0.4, 0.8)
    # Toon puffs (foam, smoke, mist, void haze).
    pm = ppm(s, emission_shape=1, emission_sphere_radius=0.25 * k, direction=(0, 1, 0), spread=90.0, initial_velocity_min=0.8 * k,
             initial_velocity_max=2.0 * k, damping_min=2.0, damping_max=3.0, gravity=(0, 0.4, 0), anim_offset_max=1.0, angle_min=-20.0, angle_max=20.0,
             scale_min=0.7, scale_max=1.3, scale_curve=curve(s, [(0, 0.4), (0.3, 1.0), (1, 1.3)]))
    particles(s, "Puffs", ".", smoke_mat(s, e["puff_ramp"]), quad(s, 0.6 * k), pm, 12 + extra_smoke, 0.9 + 0.4 * (extra_smoke > 0), 0.9)
    if DISTORT and b in ("swirl", "flame"):
        dm = s.sub("ShaderMaterial", {"render_priority": 5, "shader": s.ext_res("Shader", SH + "vfx_distort.gdshader"),
                                      "shader_parameter/mask_tex": s.ext_res("Texture2D", T + ("swirl_sdf.png" if b == "swirl" else "flare_sdf.png")),
                                      "shader_parameter/strength": 0.035, "shader_parameter/tint": col((1, 1, 1))}, "distort")
        pm = ppm(s, scale_curve=curve(s, [(0, 0.4), (0.3, 1.0), (1, 1.2)]))
        particles(s, "Distort", ".", dm, quad(s, 1.6 * k), pm, 1, 0.45, aabb=(-2, -2, -2, 4, 4, 4))
    light(s, "Light", ".", e["light"], 3.5 * k, 0.0)
    for p, t in ([("Flash", 0.0), ("Rays", 0.0), ("Glint", 0.0), ("Halo", 0.0), ("Star", 0.0), ("Shock", 0.02), ("Ring", 0.03), ("Sparks", 0.0), ("Sparks2", 0.06),
                  ("Burst", 0.04), ("Puffs", 0.08)]
                 + ([("Scorch", 0.0)] if b == "flame" else []) + ([("Twirl", 0.0)] if b == "swirl" else []) + ([("Distort", 0.0)] if DISTORT and b in ("swirl", "flame") else [])):
        s.restart_at(p, t)
    s.value_keys("Light:light_energy", [0, 0.04, 0.5], [0.0, 3.5 * k, 0.0], [1, 0.4, 1])
    s.write(path, name, "Node3D", {"script": s.ext_res("Script", "res://vfx/vfx_effect.gd")}, anim_length=1.0 + 0.5 * (extra_smoke > 0))


# ------------------------------------------------------------------ looping fire (vfx/fire/fire.tscn)
def flame_mat(s, ramp="fire_ramp.png", seed=0.0, cut=0.5, ramp_scale=1.0, energy=1.3, distort=0.16, erosion=0.35, bands=4, prio=1):
    return s.sub("ShaderMaterial", {"render_priority": prio, "shader": s.ext_res("Shader", SH + "vfx_flame.gdshader"),
                                    "shader_parameter/shape_tex": s.ext_res("Texture2D", T + "flame_shape_mask.png"),
                                    "shader_parameter/noise_tex": s.ext_res("Texture2D", T + "perlin_noise.png"),
                                    "shader_parameter/ramp_tex": s.ext_res("Texture2D", T + ramp),
                                    "shader_parameter/seed": seed, "shader_parameter/cut": cut, "shader_parameter/ramp_scale": ramp_scale,
                                    "shader_parameter/energy": energy, "shader_parameter/distort": distort, "shader_parameter/erosion": erosion,
                                    "shader_parameter/bands": bands}, "flame")


def flame_card(s, name, mat, w, h, origin=(0, 0, 0), z=0.0):
    mesh = s.sub("QuadMesh", {"size": f"Vector2({w:g}, {h:g})", "center_offset": f"Vector3(0, {h / 2:g}, {z:g})"}, "flamequad")
    s.node(name, "MeshInstance3D", ".", {"transform": xform(None, origin), "cast_shadow": 0, "mesh": mesh, "material_override": mat,
                                          "custom_aabb": f"AABB({-w:g}, 0, {-w:g}, {2 * w:g}, {h * 1.3:g}, {2 * w:g})"})


def build_fire(path):
    """Stylized campfire built from finished CC0 textures (Kenney flame_05/flame_06):
    a steady body card (vfx_flame: panning-noise distortion, banded) plus separate tongue
    cards of different heights that rise, swell and shrink, coloured with a hard
    three-tone ramp (red outer, orange, yellow core). Stylized-fire rules: thick base
    tapering to curved tips, several tongues of varied height, three flat tones."""
    s = Scene()
    toon = "fire_toon_ramp.png"
    # Body: wide back tongue and a hot inner one from the same texture.
    flame_card(s, "FlameBack", flame_mat(s, ramp=toon, seed=3.1, ramp_scale=0.9, energy=1.15, distort=0.14, erosion=0.25, bands=0, prio=0),
               0.75, 1.05, z=-0.02)
    flame_card(s, "Core", flame_mat(s, ramp=toon, seed=7.3, cut=0.64, ramp_scale=1.4, energy=1.25, distort=0.1, erosion=0.15, bands=0, prio=2),
               0.5, 0.7, z=0.02)
    # Tongues: separate flames of varied height around the base, upright along their velocity.
    tm = card_mat(s, "flame_tongue_atlas.png", blend="mix", facing=1, energy=1.0, cut=0.5, core=1.1, ramp=toon, ramp_scale=0.72, frames=(2, 2),
                  erode=0.55, breakup=0.15, breakup_scale=0.7, prio=1)
    pm = ppm(s, particle_flag_align_y=True, emission_shape=6, emission_ring_axis=(0, 1, 0), emission_ring_height=0.0, emission_ring_radius=0.2,
             emission_ring_inner_radius=0.0, direction=(0, 1, 0), spread=8.0, initial_velocity_min=0.35, initial_velocity_max=0.7,
             gravity=(0, 0.4, 0), anim_offset_max=1.0, scale_min=0.6, scale_max=1.25,
             scale_curve=curve(s, [(0, 0.35), (0.3, 1.0), (1, 0.15)]), color=col((1, 1, 1)))
    particles(s, "Tongues", ".", tm, quad(s, 0.32, 0.62), pm, 9, 0.6, 0.0, one_shot=False, emitting=True, preprocess=0.6,
              origin=(0, 0.28, 0), aabb=(-1, -0.5, -1, 2, 3, 2))
    # Embers: tiny sparks that rise, drift and flicker (alternating bright/dim ramp keys).
    em = card_mat(s, "spark_sdf.png", facing=1, energy=2.2, cut=0.5, core=0.8, prio=3)
    pm = ppm(s, particle_flag_align_y=True, emission_shape=1, emission_sphere_radius=0.2, direction=(0, 1, 0), spread=25.0,
             initial_velocity_min=0.8, initial_velocity_max=1.8, gravity=(0, 0.6, 0), damping_min=0.3, damping_max=0.6,
             turbulence_enabled=True, turbulence_noise_strength=0.6, turbulence_noise_scale=2.0,
             scale_min=0.5, scale_max=1.0, scale_curve=curve(s, [(0, 1.0), (1, 0.0)]),
             color_ramp=grad(s, [(0, (1, 0.95, 0.6)), (0.15, (1, 0.6, 0.2)), (0.3, (1, 0.9, 0.5)), (0.45, (0.9, 0.35, 0.1)),
                                 (0.6, (1, 0.75, 0.3)), (0.8, (0.7, 0.2, 0.08)), (1, (0.4, 0.08, 0.05))]))
    particles(s, "Embers", ".", em, quad(s, 0.03, 0.1), pm, 14, 1.4, 0.0, one_shot=False, emitting=True, preprocess=1.4,
              origin=(0, 0.4, 0), aabb=(-1.5, -0.5, -1.5, 3, 4, 3))
    # Soft base glow (CC0 Kenney circle) so the fire lights its surroundings.
    gm = card_mat(s, K + "kenney_circle_05_mask.png", energy=0.4, cut=0.02, core=1.0, prio=0, soft=True)
    pm = ppm(s, scale_min=0.9, scale_max=1.1, color=col((1, 0.45, 0.15)))
    particles(s, "Glow", ".", gm, quad(s, 1.9), pm, 2, 0.5, 0.0, one_shot=False, emitting=True, preprocess=0.5, local=True,
              origin=(0, 0.35, 0), aabb=(-1, -1, -1, 2, 2, 2))
    light(s, "Light", ".", (1.0, 0.6, 0.25), 3.0, 1.2, (0, 0.5, 0))
    s.write(path, "Fire", "Node3D", {})


# ------------------------------------------------------------------ extra sets
def build_electric_slash(path):
    s = Scene()
    e = dict(ramp="electric_ramp.png", tint=(0.6, 0.8, 1.0), light=(0.5, 0.7, 1.0))
    s.node("Pivot", "Node3D", ".", {"transform": xform(rot_z(-28), (0, 0.9, 0))})
    arc = s.sub("ArrayMesh", {"script": s.ext_res("Script", "res://vfx/slash/slash_arc_mesh.gd"), "inner_radius": 0.75, "outer_radius": 1.45,
                              "arc_degrees": 200.0, "rise": 0.18, "dip": 0.08, "segments": 64, "rings": 4}, "arc")
    am = s.sub("ShaderMaterial", {"render_priority": 1, "shader": s.ext_res("Shader", SH + "vfx_slash_mask.gdshader"),
                                  "shader_parameter/mask_tex": s.ext_res("Texture2D", "res://vfx/slash/slash_sdf_mask.png"),
                                  "shader_parameter/ramp_tex": s.ext_res("Texture2D", T + "electric_ramp.png"),
                                  "shader_parameter/outline_color": col((0.05, 0.03, 0.25)), "shader_parameter/outline_width": 0.05,
                                  "shader_parameter/energy": 1.8, "shader_parameter/ramp_shift": 0.3, "shader_parameter/streak_strength": 0.3,
                                  "shader_parameter/sweep_from": -0.9, "shader_parameter/sweep_to": 0.35, "shader_parameter/sweep_power": 0.35,
                                  "shader_parameter/erode_start": 0.3, "shader_parameter/use_particle_life": "true", "shader_parameter/progress": 0.5}, "arcmat")
    particles(s, "Arc", "Pivot", am, arc, ppm(s), 1, 0.28, local=True, aabb=(-1.6, -0.5, -1.6, 3.2, 1, 3.2))
    # Lightning bolts crackling along the arc: three quick bursts.
    bm = card_mat(s, "bolt_atlas.png", energy=2.6, cut=0.5, core=0.72, ramp="electric_ramp.png", frames=(2, 2), prio=3)
    for i in range(5):
        pm = ppm(s, emission_shape=6, emission_ring_axis=(0, 1, 0), emission_ring_height=0.05, emission_ring_radius=1.25,
                 emission_ring_inner_radius=0.9, anim_offset_max=1.0, angle_min=-180.0, angle_max=180.0, scale_min=0.6, scale_max=1.1,
                 color=col((1, 1, 1)))
        particles(s, f"Bolts{i}", "Pivot", bm, quad(s, 0.55 if i < 3 else 0.4), pm, 6 if i < 3 else 4, 0.1, 1.0, local=True, aabb=(-2, -1, -2, 4, 2, 4))
    gm = card_mat(s, K + "kenney_circle_05_mask.png", energy=1.3, cut=0.02, core=1.0, prio=0, soft=True, erode=1.0)
    pm = ppm(s, emission_shape=6, emission_ring_axis=(0, 1, 0), emission_ring_height=0.05, emission_ring_radius=1.15, emission_ring_inner_radius=1.0,
             scale_min=0.8, scale_max=1.3, color=col(e["tint"]))
    particles(s, "ArcGlow", "Pivot", gm, quad(s, 0.9), pm, 10, 0.3, 1.0, local=True, aabb=(-2, -1, -2, 4, 2, 4))
    sm = card_mat(s, "spark_sdf.png", facing=1, energy=2.6, cut=0.5, core=0.74, ramp="electric_ramp.png", prio=3)
    pm = ppm(s, particle_flag_align_y=True, emission_shape=6, emission_ring_axis=(0, 1, 0), emission_ring_height=0.05, emission_ring_radius=1.3,
             emission_ring_inner_radius=1.0, direction=(1, 0, 0), spread=180.0, initial_velocity_min=2.0, initial_velocity_max=5.0,
             damping_min=8.0, damping_max=12.0, color=col(e["tint"]))
    particles(s, "Sparks", "Pivot", sm, quad(s, 0.04, 0.28), pm, 20, 0.3, 0.9, local=True)
    light(s, "Light", "Pivot", e["light"], 3.0, 0.0, (0.9, 0.2, 0.3))
    for p, t in [("Pivot/Arc", 0.0), ("Pivot/ArcGlow", 0.01), ("Pivot/Bolts0", 0.02), ("Pivot/Sparks", 0.05), ("Pivot/Bolts1", 0.08), ("Pivot/Bolts2", 0.13),
                 ("Pivot/Bolts3", 0.21), ("Pivot/Bolts4", 0.3)]:
        s.restart_at(p, t)
    # Stroboscopic light: uneven on/off beats instead of a smooth fade.
    s.value_keys("Pivot/Light:light_energy", [0, 0.03, 0.06, 0.09, 0.13, 0.16, 0.21, 0.24, 0.3, 0.33, 0.42], [0.0, 3.0, 0.6, 2.6, 0.4, 2.2, 0.3, 1.6, 0.2, 1.0, 0.0])
    s.write(path, "ElectricSlash", "Node3D", {"script": s.ext_res("Script", "res://vfx/vfx_effect.gd")}, anim_length=0.7)


def build_smoke_burst(path):
    s = Scene()
    pm = ppm(s, emission_shape=1, emission_sphere_radius=0.5, direction=(0, 1, 0), spread=60.0, initial_velocity_min=0.4, initial_velocity_max=1.2,
             damping_min=0.5, damping_max=1.0, gravity=(0, 0.25, 0), anim_offset_max=1.0, angle_min=-25.0, angle_max=25.0, scale_min=0.8, scale_max=1.4,
             scale_curve=curve(s, [(0, 0.3), (0.2, 1.0), (1, 1.5)]))
    particles(s, "Smoke", ".", smoke_mat(s, "smoke_ramp.png", erode_start=0.45), quad(s, 1.1), pm, 22, 2.4, 0.85, aabb=(-4, -1, -4, 8, 6, 8))
    s.restart_at("Smoke", 0.0)
    s.write(path, "SmokeBurst", "Node3D", {"script": s.ext_res("Script", "res://vfx/vfx_effect.gd")}, anim_length=2.6)


def build_item_pickup(path):
    s = Scene()
    e = dict(ramp="pickup_ramp.png", tint=(1.0, 0.85, 0.4), light=(1.0, 0.8, 0.35), ring=((1, 0.97, 0.8), (1, 0.75, 0.25)))
    pm = ppm(s, scale_curve=curve(s, [(0, 0.2), (0.4, 0.9), (1, 1.1)]))
    particles(s, "Ring", ".", ring_mat(s, e, 1.3), ring_mesh(s, 0.85), pm, 1, 0.45, origin=(0, 0.03, 0), aabb=(-2, -1, -2, 4, 2, 4))
    sm = card_mat(s, "flare_sdf.png", energy=2.2, cut=0.5, core=0.7, ramp="pickup_ramp.png", prio=3)
    pm = ppm(s, emission_shape=6, emission_ring_axis=(0, 1, 0), emission_ring_height=0.0, emission_ring_radius=0.5, emission_ring_inner_radius=0.2,
             direction=(0, 1, 0), spread=10.0, initial_velocity_min=1.2, initial_velocity_max=2.6, damping_min=1.0, damping_max=2.0,
             angle_min=-45.0, angle_max=45.0, scale_min=0.4, scale_max=0.9, scale_curve=curve(s, [(0, 0.0), (0.2, 1.0), (1, 0.0)]), color=col((1, 1, 1)))
    particles(s, "Sparkles", ".", sm, quad(s, 0.3), pm, 18, 0.8, 0.6)
    bm = card_mat(s, "spark_sdf.png", facing=1, energy=1.8, cut=0.5, core=0.8, ramp="pickup_ramp.png", prio=2)
    pm = ppm(s, particle_flag_align_y=True, emission_shape=6, emission_ring_axis=(0, 1, 0), emission_ring_height=0.0, emission_ring_radius=0.35,
             emission_ring_inner_radius=0.0, direction=(0, 1, 0), spread=2.0, initial_velocity_min=3.0, initial_velocity_max=4.5,
             damping_min=3.0, damping_max=4.0, color=col((1, 1, 1)))
    particles(s, "Beams", ".", bm, quad(s, 0.06, 0.9), pm, 10, 0.45, 0.9)
    flash_layer(s, ".", e, size=0.8, life=0.2, energy=2.4, origin=(0, 0.6, 0))
    light(s, "Light", ".", e["light"], 2.5, 0.0, (0, 0.6, 0))
    for p, t in [("Ring", 0.0), ("Beams", 0.0), ("Sparkles", 0.04), ("Flash", 0.08), ("Rays", 0.08), ("Glint", 0.08), ("Halo", 0.08), ("Star", 0.08)]:
        s.restart_at(p, t)
    s.value_keys("Light:light_energy", [0, 0.08, 0.6], [0.0, 2.5, 0.0], [1, 0.5, 1])
    s.write(path, "ItemPickup", "Node3D", {"script": s.ext_res("Script", "res://vfx/vfx_effect.gd")}, anim_length=1.0)


if __name__ == "__main__":
    for el, e in ELEMENTS.items():
        d = f"vfx/elements/{el}"
        os.makedirs(d, exist_ok=True)
        cap = el.capitalize()
        build_cast(f"{cap}Cast", e, f"{d}/{el}_cast.tscn")
        build_projectile(f"{cap}Projectile", e, f"{d}/{el}_projectile.tscn")
        build_hit(f"{cap}Hit", e, f"{d}/{el}_hit.tscn")
    os.makedirs("vfx/extras", exist_ok=True)
    build_electric_slash("vfx/extras/electric_slash.tscn")
    build_hit("Explosion", ELEMENTS["fire"], "vfx/extras/explosion.tscn", scale=1.8, extra_smoke=10)
    build_smoke_burst("vfx/extras/smoke_burst.tscn")
    build_item_pickup("vfx/extras/item_pickup.tscn")
    build_fire("vfx/fire/fire.tscn")
    print("ok")
