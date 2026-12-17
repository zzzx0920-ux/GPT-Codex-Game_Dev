// Original procedural projectile atlas reader. RGBA are linear data.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_prepass_alpha;

uniform sampler2D mask_atlas : filter_linear, repeat_disable;
uniform int element_index : hint_range(0, 3) = 0;
uniform bool texture_enabled = true;
uniform bool contact_layer = false;
uniform float playback_seconds = 0.0;
uniform float impact_age : hint_range(0.0, 1.0) = 0.0;
uniform float uv_cycles = 2.0;
uniform float phase_speed = 1.15;
uniform vec4 cold : source_color = vec4(0.02, 0.20, 0.25, 1.0);
uniform vec4 tint : source_color = vec4(0.21, 0.94, 0.88, 1.0);
uniform vec4 hot : source_color = vec4(0.86, 1.0, 0.96, 1.0);

varying vec3 normal_world;

void vertex() {
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec2 tile_uv(vec2 uv) {
	vec2 tile = vec2(float(element_index % 2), float(element_index / 2));
	// texel centers: interior 2..125, two pixels of clamped gutter.
	return (tile * 128.0 + mix(vec2(2.5), vec2(125.5), uv)) / 256.0;
}

void fragment() {
	float light = smoothstep(-0.34, 0.9, dot(normalize(normal_world), normalize(vec3(-0.45, 0.81, 0.53))));
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.7);
	vec2 local_uv;
	if (contact_layer) {
		local_uv = clamp(UV, 0.0, 1.0);
	} else {
		local_uv = vec2(fract(UV.x * uv_cycles - playback_seconds * phase_speed), fract(UV.y));
	}
	vec4 packed_data = texture(mask_atlas, tile_uv(local_uv));
	if (!texture_enabled) {
		packed_data = vec4(0.88, 0.16, 1.0, 0.94);
	}
	float erosion = 1.0;
	if (contact_layer) {
		float threshold = mix(0.10, 0.94, pow(impact_age, 1.35));
		erosion = smoothstep(threshold - 0.10, threshold + 0.10, packed_data.b);
	}
	vec3 shade = mix(cold.rgb, tint.rgb, (light * 0.52 + 0.48) * packed_data.r);
	vec3 sheen = hot.rgb * (packed_data.g * 0.49 + rim * 0.12);
	if (element_index == 2 && !contact_layer) {
		shade = mix(cold.rgb * 0.60, tint.rgb, packed_data.r * 0.84);
		sheen = hot.rgb * (packed_data.g * 1.30 + rim * 0.11);
	}
	if (element_index == 3) {
		shade = mix(cold.rgb, tint.rgb, packed_data.r * 0.82);
		sheen = hot.rgb * (packed_data.g * 0.87 + rim * 0.08);
		if (!contact_layer) {
			packed_data.a = min(1.0, 0.32 + 1.2 * packed_data.a);
		}
	}
	ALBEDO = shade + sheen;
	ALPHA = clamp(COLOR.a * packed_data.a * erosion * (0.62 + 0.38 * packed_data.r), 0.0, 1.0);
}
