// Additive billboard for sparks, glows and flashes.
// Particle color/alpha (ParticleProcessMaterial Color / Color Ramp) tints the mask.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform sampler2D shape_mask : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float intensity : hint_range(0.0, 8.0) = 2.0;

void vertex() {
	// Particle billboard: face the camera, keep particle position and scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float mask = texture(shape_mask, UV).r;
	ALBEDO = COLOR.rgb * intensity;
	ALPHA = mask * COLOR.a;
}
