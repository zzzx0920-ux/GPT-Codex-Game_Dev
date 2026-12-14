// Dissolving, scrolling-noise billboard (fire, smoke, magic).
// mask_tex is channel-packed: R = shape, G = dissolve gradient, B = distortion noise.
// Dissolve follows particle lifetime (INSTANCE_CUSTOM.y = age 0..1).
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform sampler2D mask_tex : hint_default_black, repeat_disable;
uniform sampler2D noise_tex : hint_default_black, repeat_enable;
uniform sampler2D ramp_tex : source_color, repeat_disable, filter_linear;
uniform vec2 noise_speed = vec2(0.0, -0.8);
uniform float distortion : hint_range(0.0, 0.3) = 0.08;
uniform float edge_softness : hint_range(0.01, 0.5) = 0.12;
uniform float intensity : hint_range(0.0, 8.0) = 1.5;

varying float life;

void vertex() {
	life = INSTANCE_CUSTOM.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	// Two noise layers at different scale/speed hide tiling.
	float n1 = texture(noise_tex, UV + TIME * noise_speed).r;
	float n2 = texture(noise_tex, UV * 2.3 - TIME * noise_speed * 0.6).r;
	vec2 warped = UV + (vec2(n1, n2) - 0.5) * distortion;
	vec3 m = texture(mask_tex, warped).rgb;
	float heat = m.r * (0.6 + 0.8 * n1 * n2) * mix(0.7, 1.0, m.b);
	// Dissolve: raise the threshold as the particle ages, top of the flame first.
	float threshold = life * 0.85 + (1.0 - m.g) * 0.25;
	float alpha = smoothstep(threshold, threshold + edge_softness, heat);
	ALBEDO = texture(ramp_tex, vec2(clamp(heat, 0.0, 1.0), 0.5)).rgb * intensity * COLOR.rgb;
	ALPHA = alpha * COLOR.a;
}
