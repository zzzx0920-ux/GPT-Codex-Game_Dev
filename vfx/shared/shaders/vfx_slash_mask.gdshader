// Slash on an arc mesh with VFX UVs (see vfx/slash/slash_arc_mesh.gd), driven by a
// distance-field mask, the way stylized VFX artists build it:
//   mask R = shape distance field (0.5 = edge, rising to 1 in the hot core)
//   mask G = motion-blurred brush streaks, B = breakup noise
// The mask slides along the arc with the particle's age (fast start, slow finish).
// One threshold gives the shape, a second one the dark outline, and the value above
// the threshold is gradient-mapped through ramp_tex for the colour (swap the ramp to
// recolour). Late in life the threshold rises, so the shape erodes along its streaks.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D ramp_tex : source_color, filter_linear, repeat_disable;
uniform vec4 outline_color : source_color = vec4(0.06, 0.08, 0.3, 1.0);
uniform float outline_width : hint_range(0.0, 0.2) = 0.05;
uniform float energy : hint_range(0.0, 10.0) = 1.6;
uniform float ramp_shift : hint_range(-1.0, 1.0) = 0.0;
uniform float streak_strength : hint_range(0.0, 0.5) = 0.18;
// How far the mask travels: it starts fully before the arc and ends past it.
uniform float sweep_from = -0.9;
uniform float sweep_to = 0.35;
uniform float sweep_power : hint_range(0.2, 2.0) = 0.45;
uniform float erode_start : hint_range(0.0, 1.0) = 0.35;
uniform bool use_particle_life = true;
uniform float progress : hint_range(0.0, 1.0) = 0.5;

varying float life;

void vertex() {
	life = use_particle_life ? clamp(INSTANCE_CUSTOM.y, 0.0, 1.0) : progress;
}

void fragment() {
	float offset = mix(sweep_from, sweep_to, pow(life, sweep_power));
	vec2 muv = vec2(UV.x - offset, UV.y);
	if (muv.x < 0.0 || muv.x > 1.0) {
		discard;
	}
	vec3 m = texture(mask_tex, muv).rgb;
	float erosion = smoothstep(erode_start, 1.0, life);
	// Streaks and noise only bite in when the shape erodes, so it tears along the brush lines.
	float value = m.r - (1.0 - m.g) * streak_strength * erosion - (1.0 - m.b) * 0.1 * erosion;
	float threshold = 0.5 + erosion * 0.45;
	if (value < threshold - outline_width) {
		discard;
	}
	if (value < threshold) {
		ALBEDO = outline_color.rgb;
	} else {
		float t = clamp((value - threshold) / max(1.0 - threshold, 0.001) + ramp_shift, 0.0, 1.0);
		ALBEDO = texture(ramp_tex, vec2(t, 0.5)).rgb * energy * COLOR.rgb;
	}
	ALPHA = COLOR.a;
}
