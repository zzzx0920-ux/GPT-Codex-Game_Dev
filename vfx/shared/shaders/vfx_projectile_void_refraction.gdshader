// Refract the captured opaque background locally; transparent passes and HUD
// intentionally are not part of this demonstration's backdrop capture.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r >= 0.99 || strength <= 0.001) {
		discard;
	}
	float radius = mix(0.21, 0.83, smoothstep(0.0, 0.76, age));
	float ring = exp(-pow((r - radius) / 0.185, 2.0));
	float fade = 1.0 - smoothstep(0.71, 0.98, r);
	vec2 radial = p / max(0.025, r);
	vec2 tangent = vec2(-radial.y, radial.x);
	float fold = 0.66 + 0.34 * cos(6.0 * atan(p.y, p.x) + age * 4.0);
	vec2 delta = (radial * (ring * 18.0 + 2.7) + tangent * (ring * fold * 5.0)) * strength * fade / max(VIEWPORT_SIZE, vec2(1.0));
	ALBEDO = texture(screen_tex, clamp(SCREEN_UV + delta, vec2(0.002), vec2(0.998))).rgb;
	ALPHA = clamp(fade * strength * (0.32 + ring * 0.68), 0.0, 1.0);
}
