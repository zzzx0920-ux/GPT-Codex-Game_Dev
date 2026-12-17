// Flowing light on a closed 3D mesh. No billboard, engine TIME or depth-writing shell.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, fog_disabled;

uniform sampler2D flight_atlas : filter_linear, repeat_disable;
uniform bool texture_enabled = true;
uniform float playback_seconds = 0.0;
uniform float strength : hint_range(0.0, 2.0) = 1.0;
uniform float focus : hint_range(0.2, 6.0) = 1.0;
uniform vec4 edge_color : source_color = vec4(0.09, 0.55, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(0.78, 0.99, 1.0, 1.0);
varying vec3 local_point;

void vertex() {
	local_point = normalize(VERTEX);
}

vec3 ice_data(vec2 st) {
	// The fourth tile has two texels of padding on every edge.
	vec2 uv = (vec2(130.5) + fract(st) * 123.0) / 256.0;
	return texture_enabled ? texture(flight_atlas, uv).rgb : vec3(0.62, 0.15, 0.5);
}

void fragment() {
	vec3 p = normalize(local_point);
	float t = playback_seconds;
	vec3 a = ice_data(p.yz * 0.45 + vec2(t * 0.33, 0.38));
	vec3 b = ice_data(p.xz * 0.43 + vec2(0.24, -t * 0.39));
	float thread = 0.46 * a.r + 0.33 * b.g + 0.21 * b.b;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = smoothstep(0.06, 0.5, facing);
	float body = pow(facing, 1.38 * focus) * edge;
	float core = pow(facing, 5.6 * focus);
	float ripple = 0.5 + 0.5 * sin(p.x * 7.0 + p.z * 5.0 + t * 10.0);
	ALBEDO = mix(edge_color.rgb, hot_color.rgb, clamp(core + 0.30 * thread, 0.0, 1.0));
	ALPHA = clamp(strength * (body * (0.36 + 0.66 * thread + 0.17 * ripple) + core * 0.43), 0.0, 1.0);
}
