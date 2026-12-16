// Original radial flash layer. World-space quad; the timeline sets strength.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform bool dark_void = false;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float age : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 0.99) {
		discard;
	}
	float angle = atan(p.y, p.x);
	if (!dark_void) {
		float rays = pow(abs(cos(angle * 3.0 + 0.24)), 12.0);
		float core = exp(-12.0 * dot(p, p));
		float star = rays * (1.0 - smoothstep(0.04, 0.86, r));
		float halo = exp(-3.9 * r) * (1.0 - smoothstep(0.47, 0.98, r));
		ALBEDO = mix(vec3(0.38, 0.86, 1.0), vec3(1.0, 1.0, 1.0), clamp(core + star * 0.95, 0.0, 1.0));
		ALPHA = clamp((core * 0.87 + star * 0.91 + halo * 0.48) * strength, 0.0, 1.0);
	} else {
		float outer = 0.48 + 0.09 * sin(5.0 * angle + age * 3.5);
		float center = 1.0 - smoothstep(outer - 0.22, outer + 0.03, r);
		float rim = exp(-pow((r - outer) / 0.085, 2.0));
		float teeth = pow(abs(cos(4.0 * angle + age * 1.9)), 8.0) * (1.0 - smoothstep(0.31, 0.91, r));
		vec3 dark_color = vec3(0.017, 0.006, 0.039);
		vec3 rim_color = mix(vec3(0.25, 0.05, 0.53), vec3(0.71, 0.36, 1.0), teeth);
		ALBEDO = mix(dark_color, rim_color, clamp(rim * 0.95 + teeth * 0.33 * (1.0 - center), 0.0, 1.0));
		ALPHA = clamp(max(center * 0.91, rim * 0.72 + teeth * 0.20) * strength, 0.0, 1.0);
	}
}
