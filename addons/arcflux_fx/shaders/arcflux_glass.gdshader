// ARCFLUX glass: additive fresnel shell for the plasma ball and shield-like domes.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 glow_color : source_color = vec4(0.24, 0.52, 1.0, 1.0);
uniform float glow_energy = 2.2;
uniform float intensity = 1.0;
uniform float rim_power = 3.0;
uniform float base_alpha = 0.04;
// Pushes the shell outward along its normals (local units), for shells around a mesh.
uniform float grow = 0.0;

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, rim_power);
	ALBEDO = glow_color.rgb * glow_energy * (rim + base_alpha) * intensity;
}
