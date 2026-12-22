// Glow around lights seen through fog. One camera-facing quad per light; positions,
// radii and colours come from uniform arrays filled by NimbluxFog3D.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled, world_vertex_coords;

uniform int light_count = 0;
uniform vec4 light_pos[32];
uniform vec4 light_color[32];
uniform float strength = 1.0;
uniform float near_fade = 1.0;

varying vec2 v_uv;
varying vec3 v_color;

void vertex() {
	int i = int(VERTEX.x + 0.5);
	v_uv = UV;
	v_color = vec3(0.0);
	VERTEX = vec3(0.0, -100000.0, 0.0);
	if (i < light_count) {
		vec3 p = light_pos[i].xyz;
		float r = light_pos[i].w;
		vec3 cam = INV_VIEW_MATRIX[3].xyz;
		float dist = length(cam - p);
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		// Pull the quad toward the camera so it is not cut by the lamp's own geometry.
		vec3 c = p + normalize(cam - p) * min(r * 0.3, dist * 0.5);
		VERTEX = c + (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * r * 2.0;
		v_color = light_color[i].rgb * light_color[i].a * strength * smoothstep(near_fade, near_fade * 3.0, dist);
	}
}

void fragment() {
	float d = length(v_uv * 2.0 - 1.0);
	float g = exp(-d * d * 5.0) * 0.8 + exp(-d * d * 40.0) * 0.6;
	ALBEDO = v_color * g * (1.0 - smoothstep(0.85, 1.0, d));
}
