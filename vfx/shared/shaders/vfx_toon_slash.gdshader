// Stylized 3D sword slash on an open cylinder band (or any mesh whose UV.x runs along the arc).
// A bright head sweeps along UV.x with particle age (or `progress`), leaving a tail that
// thins and steps through flat colour bands. Double-sided, hard-edged, opaque with discard.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec4 color_head : source_color = vec4(1.0, 1.0, 0.9, 1.0);
uniform vec4 color_body : source_color = vec4(1.0, 0.75, 0.25, 1.0);
uniform vec4 color_tail : source_color = vec4(0.95, 0.35, 0.15, 1.0);
uniform vec4 edge_color : source_color = vec4(0.35, 0.06, 0.12, 1.0);
uniform float arc_length : hint_range(0.05, 1.0) = 0.45;
uniform float sweep_span : hint_range(0.2, 1.0) = 0.6;
uniform bool use_particle_life = true;
uniform float progress : hint_range(0.0, 1.0) = 0.5;
uniform float edge_width : hint_range(0.0, 0.2) = 0.05;

varying float life;

void vertex() {
	life = use_particle_life ? INSTANCE_CUSTOM.y : progress;
}

void fragment() {
	// UV.x goes once around the cylinder; use only the first `sweep_span` of it.
	float head = mix(0.0, sweep_span + arc_length, life);
	float d = head - UV.x;                 // 0 at the head, arc_length at the tail end
	if (d < 0.0 || d > arc_length || UV.x > sweep_span) {
		discard;
	}
	float t = d / arc_length;              // 0 head -> 1 tail
	// Thin towards the tail: keep a band of UV.y that shrinks with t.
	float half_width = mix(0.5, 0.06, t);
	float off = abs(UV.y - 0.5);
	if (off > half_width) {
		discard;
	}
	vec3 col = t < 0.08 ? color_head.rgb : (t < 0.45 ? color_body.rgb : color_tail.rgb);
	if (off > half_width - edge_width) {
		col = edge_color.rgb;
	}
	ALBEDO = col;
}
