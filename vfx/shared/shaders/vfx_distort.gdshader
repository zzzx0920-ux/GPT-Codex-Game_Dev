// Screen-space refraction card (heat haze, void ripples): bends what is already drawn
// behind it along the gradient of a distance-field mask. Billboard; strength fades
// with the particle's life. Uses the screen texture, so it costs a copy per frame.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 0.2) = 0.04;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying float life;

void vertex() {
	life = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + (right * VERTEX.x + up * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float m = texture(mask_tex, UV).r;
	if (m < 0.3) {
		discard;
	}
	vec2 g = vec2(dFdx(m), dFdy(m));
	float k = strength * (1.0 - life) * smoothstep(0.3, 0.6, m);
	vec2 offs = normalize(g + vec2(1e-5)) * k;
	ALBEDO = texture(screen_tex, SCREEN_UV + offs).rgb * tint.rgb;
	ALPHA = 1.0;
}
