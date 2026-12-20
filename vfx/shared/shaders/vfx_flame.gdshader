// Stylized flame on a single upright card, the way RiME's fire is built (Simon Trumpler,
// "Stylized VFX in RiME"): one channel-packed texture holds the silhouette (R), how far
// the UVs may be pushed (G) and an erosion map (B). Two noises pan upward at different
// speeds and push the UVs, so the shape licks and splits without a flipbook. The value
// left above the cut is posterized into toon bands and coloured through a ramp (LUT).
//
// The card turns around Y to face the camera (cylindrical billboard), so the flame
// stays upright from any angle. Put the quad's bottom edge at the origin
// (QuadMesh.center_offset.y = height / 2).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform sampler2D shape_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ramp_tex : source_color, filter_linear, repeat_disable;
uniform vec2 pan_a = vec2(0.06, -1.15);
uniform vec2 pan_b = vec2(-0.09, -0.72);
uniform float scale_a = 0.9;
uniform float scale_b = 1.6;
// How far (in UV) the noise pushes the tip; the base never moves (G channel).
uniform float distort : hint_range(0.0, 0.5) = 0.16;
// Silhouette cut and how much the erosion map (B) eats into the top.
uniform float cut : hint_range(0.0, 1.0) = 0.5;
uniform float erosion : hint_range(0.0, 1.0) = 0.35;
// Toon bands: the ramp is sampled in this many flat steps (0 = smooth).
uniform int bands : hint_range(0, 8) = 4;
uniform float ramp_scale : hint_range(0.2, 3.0) = 1.0;
uniform float energy : hint_range(0.0, 4.0) = 1.3;
uniform float alpha : hint_range(0.0, 1.0) = 1.0;
// Offsets the noise so stacked flames do not move in step.
uniform float seed = 0.0;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 to_cam = CAMERA_POSITION_WORLD - origin;
	to_cam.y = 0.0;
	to_cam = length(to_cam) > 0.0001 ? normalize(to_cam) : vec3(0.0, 0.0, 1.0);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 world = origin + right * VERTEX.x * sx + vec3(0.0, 1.0, 0.0) * VERTEX.y * sy + to_cam * VERTEX.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float w = texture(shape_tex, UV).g;
	vec2 o = vec2(seed * 0.37, seed * 0.61);
	float na = texture(noise_tex, UV * scale_a + TIME * pan_a + o).r;
	float nb = texture(noise_tex, UV * scale_b + TIME * pan_b - o).r;
	vec2 push = vec2(na + nb - 1.0, (na - nb) * 0.5) * distort * w;
	vec3 s = texture(shape_tex, clamp(UV + push, vec2(0.0), vec2(1.0))).rgb;
	float m = s.r - erosion * (1.0 - s.b) * w * (0.6 + 0.4 * nb);
	if (m < cut) {
		discard;
	}
	float t = clamp((m - cut) / max(1.0 - cut, 0.001) * ramp_scale, 0.0, 1.0);
	if (bands > 0) {
		t = (floor(t * float(bands)) + 0.5) / float(bands);
	}
	vec3 col = texture(ramp_tex, vec2(t, 0.5)).rgb;
	ALBEDO = col * energy;
	ALPHA = alpha;
}
