// Slash shader for an arc mesh with VFX UVs (see vfx/slash/slash_arc_mesh.gd).
// The hand-painted-style mask (R shape, G core, B noise) slides along the arc as the
// particle ages, so the solid head sweeps forward and the spiky tail follows it.
// Fast start / slow finish via sweep_power; the tail erodes through the noise
// in the second half of the life. Flat toon bands: core, main colour, tail colour,
// with a darker rim where the shape is being eaten away.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 0.95, 1.0);
uniform vec4 main_color : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform vec4 tail_color : source_color = vec4(0.15, 0.35, 1.0, 1.0);
uniform float energy : hint_range(0.0, 10.0) = 2.5;
// How far the mask travels: it starts fully before the arc and ends past it.
uniform float sweep_from = -0.9;
uniform float sweep_to = 0.35;
uniform float sweep_power : hint_range(0.2, 2.0) = 0.45;
uniform float erode_start : hint_range(0.0, 1.0) = 0.45;
uniform float edge_width : hint_range(0.0, 0.3) = 0.08;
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
	float value = m.r * mix(0.55, 1.0, m.b);
	float threshold = 0.3 + erosion * 0.7;
	if (value < threshold) {
		discard;
	}
	vec3 col = m.g > 0.7 ? core_color.rgb : (m.g > 0.25 ? main_color.rgb : tail_color.rgb);
	if (value < threshold + edge_width) {
		col = tail_color.rgb * 0.6;
	}
	ALBEDO = col * energy * COLOR.rgb;
	ALPHA = COLOR.a;
}
