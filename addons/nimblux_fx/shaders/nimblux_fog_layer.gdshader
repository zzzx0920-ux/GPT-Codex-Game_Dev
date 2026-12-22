// Ground fog: a stack of horizontal noise layers centred on the camera.
// On Forward+ and Mobile the layers fade softly where they meet geometry.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, world_vertex_coords, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

#include "res://addons/nimblux_fx/shaders/nimblux_common.gdshaderinc"

uniform vec3 area_center;
uniform float radius = 40.0;
uniform int layer_count = 8;
uniform float base_height = 0.0;
uniform float thickness = 1.6;
uniform float density : hint_range(0.0, 1.0) = 0.5;
uniform float coverage : hint_range(0.0, 1.0) = 0.6;
uniform float noise_scale = 7.0;
uniform vec3 offset;
uniform float time = 0.0;
uniform float evolve = 0.05;
uniform vec4 color : source_color = vec4(0.8, 0.83, 0.88, 1.0);
uniform float emission = 0.15;
uniform float flash = 0.0;
uniform float soft_distance = 1.5;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
#endif

varying vec3 v_world;
varying float v_layer;

void vertex() {
	int i = int(VERTEX.x + 0.5);
	float spacing = thickness / float(max(layer_count, 1));
	float y = base_height + (float(i) + 0.5) * spacing;
	VERTEX = vec3(area_center.x + (UV.x * 2.0 - 1.0) * radius, y, area_center.z + (UV.y * 2.0 - 1.0) * radius);
	NORMAL = vec3(0.0, 1.0, 0.0);
	v_world = VERTEX;
	v_layer = (float(i) + 0.5) / float(max(layer_count, 1));
}

void fragment() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec2 xz = (v_world.xz - offset.xz * (1.0 + v_layer * 0.35)) / noise_scale;
	float n = nimblux_fbm(vec3(xz, v_layer * 0.9 + time * evolve), 4);
	n = n * 0.8 + nimblux_vnoise(vec3(xz * 3.1, time * evolve * 2.0 + 3.0)) * 0.2;
	float lo = 1.0 - coverage;
	float dens = smoothstep(lo - 0.12, lo + 0.22, n);
	float top = v_layer + (n - 0.5) * 0.5;
	float profile = pow(clamp(1.0 - top, 0.0, 1.0), 1.8);
	float d = length(v_world.xz - cam.xz);
	float fade = 1.0 - smoothstep(radius * 0.5, radius * 0.97, d);
	float spacing = thickness / float(max(layer_count, 1));
	fade *= smoothstep(0.0, spacing * 3.0, abs(cam.y - v_world.y));
	float a = dens * profile * fade * density * 8.0 / float(max(layer_count, 1));
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -sv.z / sv.w;
	a *= clamp((scene_z + VERTEX.z) / soft_distance, 0.0, 1.0);
#endif
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = color.rgb;
	EMISSION = color.rgb * (emission + flash);
	ALPHA = clamp(a * color.a, 0.0, 1.0);
}
