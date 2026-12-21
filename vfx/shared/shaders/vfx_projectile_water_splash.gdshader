// Original directional water sheet. Raw RGBA is shape/rim/erosion/coverage.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_prepass_alpha;

uniform sampler2D water_splash : filter_linear, repeat_disable;
uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform bool show_mask = true;

void fragment() {
	vec4 values = texture(water_splash, UV);
	float q = smoothstep(0.03, 0.97, age);
	float threshold = mix(0.08, 0.92, pow(q, 1.46));
	float coverage = values.a;
	float rim = values.g;
	float density = values.r;
	if (!show_mask) {
		// A flat procedural envelope, useful for seeing what the source mask adds.
		vec2 d = (UV - vec2(0.48, 0.64)) * vec2(1.2, 1.58);
		coverage = 1.0 - smoothstep(0.32, 0.48, length(d));
		rim = 0.16;
		density = 0.50;
		values.b = 0.80;
	}
	vec3 teal = mix(vec3(0.05, 0.34, 0.48), vec3(0.12, 0.86, 0.94), density);
	ALBEDO = teal + vec3(0.72, 0.98, 1.0) * rim * 0.72;
	ALPHA = coverage * smoothstep(threshold - 0.11, threshold + 0.11, values.b) * (1.0 - 0.20 * q);
}
