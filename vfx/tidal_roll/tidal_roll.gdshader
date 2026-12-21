shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float phase = 0.0;
uniform vec3 deep : source_color = vec3(0.025, 0.26, 0.50);
uniform vec3 aqua : source_color = vec3(0.05, 0.77, 0.93);
uniform vec3 foam : source_color = vec3(0.91, 1.0, 0.96);

void fragment() {
	float u = UV.x;
	float v = UV.y;
	// Independently scroll long strands, then use a stable band to place the crest.
	float stream = sin(v * 25.0 + 2.1 * sin(u * 9.0 - phase * 6.0) - u * 7.0);
	float tear = sin(v * 49.0 + u * 14.0 + 1.4 * sin(v * 33.0 + phase * 4.0));
	float band = smoothstep(0.70, 0.96, u);
	float lip = smoothstep(0.82, 0.89, u + 0.025 * stream + 0.012 * tear);
	float threads = smoothstep(0.76, 0.96, stream) * smoothstep(0.25, 0.68, u);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float shading = 0.5 + 0.5 * dot(normalize(NORMAL), normalize(vec3(-0.35, 0.79, 0.5)));
	vec3 water = mix(deep, aqua, clamp(0.11 + u * 0.43 + shading * 0.28 + rim * 0.20 + threads * 0.19, 0.0, 1.0));
	// A broken line at the high point reads as a crest from above, not just
	// the white edge tucked under the curl.
	float peak = 0.57 + 0.024 * sin(v * 16.0 - phase * 4.5) + 0.014 * stream;
	float breaking_cap = (1.0 - smoothstep(0.014, 0.061, abs(u - peak)))
		* smoothstep(-0.37, 0.71, stream * 0.62 + tear * 0.38)
		* smoothstep(0.04, 0.23, v) * (1.0 - smoothstep(0.78, 0.96, v));
	water = mix(water, foam, max(max(lip * 0.94, band * threads * 0.5), breaking_cap * 0.83));
	ALBEDO = water;
	EMISSION = water * (0.11 + lip * 0.16);
}
