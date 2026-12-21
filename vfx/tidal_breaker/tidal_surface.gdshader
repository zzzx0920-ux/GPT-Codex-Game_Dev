shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform sampler2D profiles : filter_linear, repeat_disable;
uniform sampler2D foam_map : filter_linear, repeat_disable;
uniform float phase = 0.0;
uniform bool surface_flow = false;
uniform sampler2D current_map : repeat_enable, filter_linear;
varying float beat;
varying vec3 v_observed;
varying float skirt;
varying float skirt_height;

vec2 row(float u, float id) {
	vec4 data = textureLod(profiles, vec2((0.5 + u * 255.0) / 256.0, (id + 0.5) / 8.0), 0.0);
	vec2 pos = vec2(dot(data.rg, vec2(65280.0,255.0)), dot(data.ba, vec2(65280.0,255.0))) / 65535.0;
	return pos * vec2(3.2,1.7) - vec2(1.6,0.0);
}

void vertex() {
	skirt = 1.0 - COLOR.g;
	skirt_height = COLOR.r;
	float span = UV.y * 2.0 - 1.0;
	float v = UV.y;
	// A single crest collapses asymmetrically across its width.
	beat = phase - 0.041 * sin(v * 4.5 + 0.28) + 0.021 * span;
	float t = clamp(beat, 0.0, 0.94);
	float k = smoothstep(0.035, 0.32, t)
		+ smoothstep(0.32, 0.52, t)
		+ smoothstep(0.52, 0.72, t)
		+ smoothstep(0.72, 0.91, t);
	vec2 p = mix(row(UV.x, floor(k)), row(UV.x,min(4.0,floor(k)+1.0)), fract(k));
	float gather = smoothstep(0.01, 0.24, phase);
	float advance = mix(-0.90, 0.77, smoothstep(0.04,0.94,phase));
	float edge = clamp(1.0 - pow(abs(span), 6.0) * 0.38,0.0,1.0);
	float occupied = 0.26+0.74*gather;
	float ripple = (0.034*sin(v*38.0+UV.x*19.0-phase*9.0)+0.016*cos(v*83.0+UV.x*13.0)) * smoothstep(.33, .93, UV.x) * sin(v*3.14159);
	float tail_w = smoothstep(.015,.24,UV.x);
	float tail_scale = mix(0.43,1.0,tail_w);
	float y = max(0.022, p.y*(.52+.48*gather)*edge*(.96+.066*sin(v*5.2+1.0)) + ripple);
	VERTEX = vec3(p.x*occupied+advance-0.33*span*span*UV.x,
		y, span*(0.37+0.53*gather)*tail_scale*(1.0-0.15*UV.x));
	// Lower the inside of the trailing side skirt, not the opening below the lip.
	VERTEX.y = mix(VERTEX.y, mix(0.020, VERTEX.y, COLOR.r), skirt);
	VERTEX.z *= 1.0 - skirt * (1.0 - COLOR.r) * 0.08;
	VERTEX.x += skirt * (1.0 - COLOR.r) * UV.x * 0.31;
	v_observed = (MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz;
}

// Two overlapping short moves, half a cycle apart. The currently
// discontinuous phase always has zero weight (the Valve flow-map method).
vec2 advected_patterns(vec2 uv, float life) {
	vec2 velocity = (texture(current_map, uv).rg * 2.0 - 1.0);
	float time = life*1.36 + .078*sin(uv.y*5.4+uv.x*4.2);
	float a = fract(time);
	float b = fract(time + .5);
	vec2 field = uv*vec2(1.16,1.0);
	vec2 one = texture(current_map, field - velocity*(a-.5)*.46).ba;
	vec2 two = texture(current_map, field - velocity*(b-.5)*.46 + vec2(.137,.073)).ba;
	float xa = 1.0-abs(2.0*a-1.0);
	float cross_fade = xa*xa*(3.0-2.0*xa);
	return mix(two,one,cross_fade);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	vec4 m = texture(foam_map, vec2(u, clamp(v+.018*sin(u*17.0-beat*22.0),0.0,1.0)));
	vec3 N = normalize(cross(dFdx(v_observed), dFdy(v_observed)));
	float n_light = abs(dot(N, normalize(vec3(-.39,.66,.57))));
	float face_rim = pow(1.0 - abs(dot(N,normalize(-v_observed))),2.3);
	float depth = clamp(.19 + .43*n_light + .33*u - .25*m.b,0.0,1.0);
	vec3 navy = vec3(.032,.095,.31);
	vec3 cobalt = vec3(.044,.29,.63);
	vec3 blue_cyan = vec3(.08,.59,.79);
	vec3 water = mix(navy,cobalt,smoothstep(.18,.72,depth));
	water = mix(water,blue_cyan,smoothstep(.41,.99,depth + .30*face_rim));
	if (!surface_flow || skirt >= 0.5) {
		water += m.g * vec3(.025,.12,.15);
	}
	float active = smoothstep(.12,.36,beat);
	float late = smoothstep(.64,.92,beat);
	float lip = smoothstep(.32,.74,m.r)*active;
	lip *= smoothstep(.12,.32,m.a + (1.0-late)*.42);
	float rim_line = face_rim*.23*smoothstep(.59,.91,u);
	water *= 1.0 - .23*smoothstep(.68,.83,u)*active;
	vec3 foam = mix(vec3(.42,.73,.83),vec3(.92,1.0,1.0),smoothstep(.40,.93,m.r + .21*n_light));
	vec3 paint = mix(water,foam,max(lip,rim_line));
	if (surface_flow && skirt < 0.5) {
		vec2 mark = advected_patterns(UV,phase);
		// Long painted highlights live on the shoulder; cells live where
		// the curl aerates and shrink into an edge as the lip breaks.
		float life = smoothstep(.08,.31,beat);
		float release = smoothstep(.58,.89,beat);
		float curtains = smoothstep(.18,.46,u)*(1.0-smoothstep(.84,.99,u));
		float moving_band = .26 + .51*smoothstep(.11,.65,beat);
		float intensity = 0.45 + .55*(1.0-smoothstep(.09,.33,abs(u-moving_band)));
		float glint = smoothstep(.075,.52,mark.y)*curtains*life*intensity*(1.0-release*.75);
		float crown = smoothstep(.46,.78,u)*(1.0-smoothstep(.95,1.0,u));
		float web = smoothstep(.10,.54,mark.x)*crown*life;
		web *= smoothstep(.11,.37,m.a+.21*(1.0-release));
		float white_cap = lip*(.74+.26*smoothstep(.15,.62,m.a+mark.x*.32));
		vec3 glazed = mix(water,vec3(.30,.80,.96),glint*.81);
		paint = mix(glazed,foam,clamp(max(white_cap,web*.74)+rim_line*.35,0.0,1.0));
	}
	ALBEDO = mix(paint, mix(navy*0.73, water*0.86, .30+ .36*n_light), skirt * .70);
	float edge_fade = smoothstep(.0,.15,v)*smoothstep(.0,.15,1.0-v)*smoothstep(0.0,.06,u);
	float rest = (1.0-smoothstep(.80,.98,phase))*smoothstep(0.004,0.105,phase);
	float skirt_end = mix(0.68,0.39,skirt_height) + .017*sin(skirt_height*13.0 - beat*6.0);
	float skirt_fade = smoothstep(0.0,.09,u)*(1.0-smoothstep(skirt_end-.13,skirt_end+.032,u));
	ALPHA = mix(edge_fade, skirt_fade, skirt)*rest;
	ALPHA_SCISSOR_THRESHOLD = 0.25 + late*.34 + (1.0-m.a)*late*.17;
}
