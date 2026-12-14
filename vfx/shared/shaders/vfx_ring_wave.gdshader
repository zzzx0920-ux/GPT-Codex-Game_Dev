// Ground shockwave on a flat ring band (SlashArcMesh with arc 360, rise 0, dip 0;
// UV.y = 0 inner edge -> 1 outer edge). The particle's scale curve expands it.
// Hard-edged toon band, broken up by noise, eaten away from the inside as it ages,
// with a bright leading (outer) edge.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D noise_tex : hint_default_black, repeat_enable;
uniform vec4 edge_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform vec4 body_color : source_color = vec4(1.0, 0.6, 0.25, 1.0);
uniform float energy : hint_range(0.0, 10.0) = 1.8;
uniform float noise_scale = 4.0;

varying float life;

void vertex() {
	life = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
}

void fragment() {
	float n = texture(noise_tex, vec2(UV.x * noise_scale, UV.y * 0.5 + life * 0.3)).r;
	// Band shrinks toward the outer edge as it ages; noise tears the inner side.
	float inner = mix(0.0, 0.85, life) + (n - 0.5) * 0.35;
	if (UV.y < inner) {
		discard;
	}
	vec3 col = UV.y > 0.82 ? edge_color.rgb : body_color.rgb;
	ALBEDO = col * energy * COLOR.rgb;
	ALPHA = COLOR.a;
}
