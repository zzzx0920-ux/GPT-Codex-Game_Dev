// Card (quad) shader for the small layers of an effect: flashes, sparks, embers.
// facing 0: billboard toward the camera, spun by the particle angle.
// facing 1: stretched along the particle's Y axis (turn on Align Y in the process
//           material so Y follows velocity) and turned to face the camera around it.
// The mask is cut with a hard step (toon edge) plus a hot core; colour comes from
// the particle colour / colour ramp, brightness above 1 feeds Glow.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform int facing : hint_enum("Camera", "Velocity") = 0;
uniform float energy : hint_range(0.0, 10.0) = 3.0;
uniform float cut : hint_range(0.0, 1.0) = 0.25;
uniform float core_cut : hint_range(0.0, 1.0) = 0.75;
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 0.95, 1.0);
uniform float stretch : hint_range(1.0, 8.0) = 1.0;

void vertex() {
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
	float m = texture(mask_tex, UV).r;
	if (m < cut) {
		discard;
	}
	vec3 col = m > core_cut ? core_color.rgb : COLOR.rgb;
	ALBEDO = col * energy;
	ALPHA = COLOR.a;
}
