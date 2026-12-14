// Stylized 3D mesh shader for VFX (toon / cel look).
// Used on real meshes (spheres, cones, tori) drawn by GPUParticles3D or MeshInstance3D.
//  - 3 flat light bands from a fixed world-space light direction (no scene lights needed)
//  - hard rim highlight (fresnel step)
//  - noise dissolve with a coloured burn edge; follows particle age when use_particle_life is on
//  - optional vertex wobble along the normal
// Opaque with discard (alpha scissor), so meshes sort correctly in depth.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec4 color_light : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform vec4 color_mid : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 color_dark : source_color = vec4(0.85, 0.18, 0.1, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 0.85, 1.0);
uniform vec4 edge_color : source_color = vec4(0.35, 0.05, 0.1, 1.0);
uniform vec3 light_dir = vec3(-0.4, 0.8, 0.45);
uniform float band_light : hint_range(-1.0, 1.0) = 0.45;
uniform float band_dark : hint_range(-1.0, 1.0) = -0.15;
uniform float rim_threshold : hint_range(0.0, 1.0) = 0.72;
uniform sampler2D noise_tex : hint_default_black, repeat_enable;
uniform float noise_scale = 1.5;
uniform vec2 noise_speed = vec2(0.0, -0.6);
uniform bool use_particle_life = true;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve_start : hint_range(0.0, 1.0) = 0.35;
uniform float edge_width : hint_range(0.0, 0.3) = 0.08;
uniform float wobble : hint_range(0.0, 0.3) = 0.0;
uniform bool tint_with_particle_color = true;

varying float life;
varying vec3 world_normal;

void vertex() {
	life = use_particle_life ? INSTANCE_CUSTOM.y : 0.0;
	if (wobble > 0.0) {
		float n = textureLod(noise_tex, UV * noise_scale + TIME * noise_speed, 0.0).r;
		VERTEX += NORMAL * (n - 0.5) * wobble;
	}
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Dissolve: after dissolve_start of the lifetime the mesh burns away through noise.
	float amount = use_particle_life ? smoothstep(dissolve_start, 1.0, life) : dissolve;
	float n = texture(noise_tex, UV * noise_scale + TIME * noise_speed).r;
	if (n < amount) {
		discard;
	}
	float ndl = dot(world_normal, normalize(light_dir));
	vec3 col = ndl > band_light ? color_light.rgb : (ndl > band_dark ? color_mid.rgb : color_dark.rgb);
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	col = rim > rim_threshold ? rim_color.rgb : col;
	if (amount > 0.0 && n < amount + edge_width) {
		col = edge_color.rgb;
	}
	if (tint_with_particle_color) {
		col *= COLOR.rgb;
	}
	ALBEDO = col;
}
