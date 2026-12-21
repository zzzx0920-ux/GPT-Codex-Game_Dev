// Shared body of the card shaders (vfx_card = additive glow, vfx_card_mix = alpha-blended puffs).

uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform int facing : hint_enum("Camera", "Velocity") = 0;
uniform float energy : hint_range(0.0, 10.0) = 3.0;
uniform float cut : hint_range(0.0, 1.0) = 0.25;
uniform float core_cut : hint_range(0.0, 1.0) = 0.75;
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 0.95, 1.0);
uniform float stretch : hint_range(1.0, 8.0) = 1.0;
// Puffs: two-tone toon shading, the outer band of the mask darker (0 = flat).
uniform float shade : hint_range(0.0, 1.0) = 0.0;
uniform float shade_cut : hint_range(0.0, 1.0) = 0.6;
// Shrinks the shape over the particle's life by raising the cut (toon-style fade).
uniform float erode : hint_range(0.0, 1.0) = 0.0;

uniform vec4 shade_color : source_color = vec4(0.55, 0.5, 0.5, 1.0);
// Atlas: pick a cell per particle from the process material's anim offset (0..1).
uniform int frames_h = 1;
uniform int frames_v = 1;
// Gradient map: colour = ramp(value above the cut) x particle colour (instead of flat colour).
uniform bool use_ramp = false;
// How fast the ramp climbs from the edge colour to the hot centre (lower = more colour, less white).
uniform float ramp_scale : hint_range(0.2, 3.0) = 0.9;
uniform sampler2D ramp_tex : source_color, filter_linear, repeat_disable;
// Outline band just inside the cut (visible with the alpha-blended version).
uniform float outline_width : hint_range(0.0, 0.2) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.1, 0.05, 0.1, 1.0);

// Breakup: tiling noise subtracted from the mask as the particle ages, so erosion
// leaves ragged, uneven holes instead of a clean shrinking outline (0 = off).
uniform sampler2D breakup_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float breakup : hint_range(0.0, 1.0) = 0.0;
uniform float breakup_scale : hint_range(0.1, 4.0) = 1.0;

// Soft: for painted glow textures (no hard cut). The mask becomes the alpha and the
// brightness, faded out by erode over life, so soft halos sit behind toon shapes.
uniform bool soft = false;

varying float life;
varying flat int frame;
varying vec2 seed;

void vertex() {
	life = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	seed = fract(vec2(float(INSTANCE_ID) * 0.6180339, float(INSTANCE_ID) * 0.3819660));
	int total = frames_h * frames_v;
	frame = clamp(int(floor(INSTANCE_CUSTOM.z * float(total))), 0, total - 1);
	vec3 pos = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	if (facing == 0) {
		float a = INSTANCE_CUSTOM.x;
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		vec3 r = (right * cos(a) + up * sin(a)) * sx;
		vec3 u = (-right * sin(a) + up * cos(a)) * sx;
		vec3 world = pos + r * VERTEX.x + u * VERTEX.y;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	} else {
		vec3 axis = MODEL_MATRIX[1].xyz;
		float len = max(length(axis), 0.0001);
		axis /= len;
		vec3 to_cam = normalize(CAMERA_POSITION_WORLD - pos);
		vec3 side = cross(axis, to_cam);
		side = length(side) > 0.0001 ? normalize(side) : INV_VIEW_MATRIX[0].xyz;
		vec3 world = pos + side * VERTEX.x * sx + axis * VERTEX.y * len * stretch;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	}
}

void fragment() {
	vec2 cell = vec2(float(frame % frames_h), float(frame / frames_h));
	float m = texture(mask_tex, (UV + cell) / vec2(float(frames_h), float(frames_v))).r;
	if (breakup > 0.0) {
		float n = texture(breakup_tex, UV * breakup_scale + seed).r;
		m -= breakup * (1.0 - n) * (0.25 + 0.75 * life);
	}
	if (soft) {
		float a = clamp((m - cut) / max(1.0 - cut, 0.001), 0.0, 1.0) * (1.0 - life * erode);
		vec3 sc = use_ramp ? texture(ramp_tex, vec2(clamp(a * ramp_scale, 0.0, 1.0), 0.5)).rgb * COLOR.rgb : mix(COLOR.rgb, core_color.rgb, smoothstep(core_cut, 1.0, m));
		ALBEDO = sc * energy * a;
		ALPHA = COLOR.a * a;
	} else {
	float c = mix(cut, 0.98, life * erode);
	if (m < c) {
		discard;
	}
	vec3 col = m > core_cut ? core_color.rgb : COLOR.rgb;
	if (use_ramp) {
		col = texture(ramp_tex, vec2(clamp((m - c) / max(1.0 - c, 0.001) * ramp_scale, 0.0, 1.0), 0.5)).rgb * COLOR.rgb;
	}
	if (m < c + outline_width) {
		col = outline_color.rgb;
	}
	if (shade > 0.0 && m < shade_cut && m < core_cut) {
		col = mix(col, col * shade_color.rgb, shade);
	}
	ALBEDO = col * energy;
	ALPHA = COLOR.a;
	}
}
