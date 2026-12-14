// Cartoon smoke puffs on camera-facing cards (after McGuire et al. 2004,
// "Real-Time Cartoon Rendering of Smoke"). Each puff in the atlas was rendered from a
// bundle of spheres and stores:  RG = normal.xy,  B = erosion order,  A = coverage SDF.
// The normal is rotated with the card and lit in the shader: 3 flat tones from a fixed
// world light, looked up in ramp_tex (gradient map). A second SDF threshold draws the
// outline; the puff breaks apart along its erosion map late in life.
// Atlas frame per particle: set the process material's anim offset (0..1, random).
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D atlas_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D ramp_tex : source_color, filter_linear, repeat_disable;
uniform int frames_h = 2;
uniform int frames_v = 2;
uniform vec3 light_dir = vec3(-0.4, 0.8, 0.5);
uniform float band_light : hint_range(-1.0, 1.0) = 0.3;
uniform float band_dark : hint_range(-1.0, 1.0) = -0.15;
uniform vec4 outline_color : source_color = vec4(0.28, 0.22, 0.24, 1.0);
uniform float outline_width : hint_range(0.0, 0.2) = 0.06;
uniform float erode_start : hint_range(0.0, 1.0) = 0.3;
uniform float erode_amount : hint_range(0.0, 1.0) = 0.95;

varying float life;
varying flat int frame;
varying vec3 v_right;
varying vec3 v_up;
varying vec3 v_fwd;

void vertex() {
	life = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	int total = frames_h * frames_v;
	frame = clamp(int(floor(INSTANCE_CUSTOM.z * float(total))), 0, total - 1);
	float a = INSTANCE_CUSTOM.x;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	v_right = right * cos(a) + up * sin(a);
	v_up = -right * sin(a) + up * cos(a);
	v_fwd = INV_VIEW_MATRIX[2].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + (v_right * VERTEX.x + v_up * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec2 cell = vec2(float(frame % frames_h), float(frame / frames_h));
	vec4 t = texture(atlas_tex, (UV + cell) / vec2(float(frames_h), float(frames_v)));
	float erosion = smoothstep(erode_start, 1.0, life) * erode_amount;
	if (t.a < 0.5 - outline_width || t.b < erosion - 0.02) {
		discard;
	}
	vec2 nxy = t.rg * 2.0 - 1.0;
	vec3 n = normalize(v_right * nxy.x + v_up * nxy.y + v_fwd * sqrt(max(0.0, 1.0 - dot(nxy, nxy))));
	float ndl = dot(n, normalize(light_dir));
	float tone = ndl > band_light ? 0.95 : (ndl > band_dark ? 0.6 : 0.25);
	vec3 col = texture(ramp_tex, vec2(tone, 0.5)).rgb * COLOR.rgb;
	if (t.a < 0.5 || t.b < erosion + 0.03) {
		col = outline_color.rgb;
	}
	ALBEDO = col;
	ALPHA = COLOR.a;
}
