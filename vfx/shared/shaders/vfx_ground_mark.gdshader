// Ground mark (cracks, scorch) on a flat quad lying on the floor. Works in every
// renderer (Decal nodes are not available in Compatibility). `fade` 1 -> 0 is
// keyed by the effect's timeline; the cracks shrink back along their gradient.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D mark_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec4 color : source_color = vec4(0.12, 0.08, 0.06, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float glow : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 m = texture(mark_tex, UV).rg;     // R: crack shape, G: distance from centre (1 at centre)
	if (m.r < 0.4 || m.g < 1.0 - fade) {
		discard;
	}
	float hot = step(1.0 - glow * 0.7, m.g);
	ALBEDO = mix(color.rgb, glow_color.rgb * 2.0, hot);
	ALPHA = 0.9;
}
