// Ground telegraph for area abilities (MOBA style), drawn on a PlaneMesh.
// Primary read: a crisp ring at exactly the hit radius, plus a fill that grows
// from the centre to the ring as `progress` goes 0 -> 1 (time until impact),
// with a bright leading edge. Secondary: a dark, low-value area so it never
// competes with the ring. Team colour comes from `team_color`.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 team_color : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float ring_width : hint_range(0.01, 0.2) = 0.06;
uniform float area_alpha : hint_range(0.0, 1.0) = 0.28;
uniform float fill_alpha : hint_range(0.0, 1.0) = 0.55;
uniform float edge_width : hint_range(0.0, 0.1) = 0.025;
uniform float fade_out : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float d = length(UV - 0.5) * 2.0;     // 0 centre, 1 at the hit radius
	if (d > 1.0) {
		discard;
	}
	vec3 col = team_color.rgb * 0.25;     // secondary: dark area
	float a = area_alpha;
	if (d < progress) {                   // fill: time until impact
		col = team_color.rgb * 0.6;
		a = fill_alpha;
	}
	if (abs(d - progress) < edge_width && progress > 0.02) {
		col = mix(team_color.rgb, vec3(1.0), 0.6);   // bright leading edge
		a = 0.9;
	}
	if (d > 1.0 - ring_width) {           // primary: exact hit radius
		col = mix(team_color.rgb, vec3(1.0), 0.35);
		a = 1.0;
	}
	ALBEDO = col;
	ALPHA = a * fade_out;
}
