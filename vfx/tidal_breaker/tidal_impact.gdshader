shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform sampler2D breakup_map : repeat_enable, filter_linear;
uniform int layer_role = 0; // 0 detached splash sheet, 1 bottom foam, 2 landing arcs
uniform float progress = 0.0;
uniform float turn = 0.0;
uniform float strength = 1.0;
varying vec3 observed;

void vertex() {
	if (layer_role == 0) {
		float u = UV.x;
		float v = UV.y;
		float born = smoothstep(0.0,0.24,progress);
		float fall = 1.0 - smoothstep(.36,1.0,progress);
		float opening = 0.65 + 0.72 * born;
		float a = (v-.5)*opening + turn;
		float billow = pow(max(0.0,sin(v*3.14159)),.64);
		float tongues = .70 + .17*sin(v*19.0 + turn*3.4) + .12*sin(v*34.0+turn);
		float end_h = .80 * billow * tongues;
		float lift = pow(u,.86)*end_h*born*fall*strength;
		float reach = (.065+.23*progress)*u + u*u*(.38 + .44*progress)*(.63+.37*billow);
		float height = lift + .060*sin(u*2.9)*billow*born*fall;
		VERTEX = vec3(reach*cos(a), max(.018,height-.12*progress*u*u), reach*sin(a));
	}
	observed = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (layer_role == 0) {
		float u = UV.x;
		float v = UV.y;
		vec2 flow = vec2(.36 + u * .64 - .19*progress, v + .018*sin(u*21.0-progress*7.0));
		// The strip of water is coherent first. Small holes start at the
		// strongest stretching towards the edge, leaving an irregular fringe.
		vec4 tex = texture(breakup_map,flow);
		float stretch = smoothstep(.26,.84,u);
		float cut = smoothstep(.28,.91,progress)*(.14+.35*stretch);
		float lip = smoothstep(.65,.90,u + .061*sin(v*36.0)+.016*sin(v*91.0+5.0*progress));
		float birth = smoothstep(.0,.14,progress);
		float tail = 1.0-smoothstep(.53,1.0,progress);
		float islands = tex.a + 0.12*sin(v*71.0-u*11.4+progress*4.0)*stretch;
		float ragged = smoothstep(cut-.035,cut+.092,islands);
		float end_break = 0.96 - .063*sin(v*19.0+turn) - .050*sin(v*41.0) - .17*smoothstep(.44,1.0,progress);
		ragged *= 1.0-smoothstep(end_break - .035,end_break+.022,u);
		float edge = smoothstep(.0,.123,v) * (1.0-smoothstep(.88,1.0,v));
		vec3 N = normalize(cross(dFdx(observed), dFdy(observed)));
		float sheen = pow(1.0-abs(dot(N,normalize(-observed))),2.1);
		vec3 paint = mix(vec3(.075,.29,.50),vec3(.27,.73,.87),stretch*.75+sheen*.20);
		float foam = clamp(lip*.90+tex.g*.22,0.0,1.0)*ragged;
		ALBEDO = mix(paint,vec3(.82,.98,1.0),foam);
		ALPHA = birth*tail*edge*ragged*mix(.52,.94,foam)*strength;
	} else {
		vec2 p = (UV-0.5)*2.0;
		vec4 tex = texture(breakup_map,UV*vec2(1.44,1.37)+vec2(-progress*.17,turn));
		float angle = atan(p.y,p.x);
		float r = length(p);
		if (layer_role == 1) {
			float lead = smoothstep(0.0,.66,progress);
			// The spreading stain travels forward, not equally in every direction.
			vec2 bias = vec2(p.x+.27-.22*lead,p.y);
			float tread = length(bias*vec2(.90,1.16)) + .10*sin(angle*6.0+.88) + .03*sin(angle*18.0+2.3);
			float reach = mix(.18,.80,1.0-pow(1.0-progress,2.55));
			float sheet = 1.0-smoothstep(reach-.09,reach+.025,tread);
			float strands = (1.0-smoothstep(.010,.065,abs(tread-reach+.055)))
				* smoothstep(.30,.68,tex.a + .22*sin(angle*3.3-.55));
			float tips = sin(p.y*36.0 + .41*sin(p.x*19.0) - progress*5.0);
			float tracks = smoothstep(.53,.91,tips) * smoothstep(-.17,.40,p.x)
				* sheet * smoothstep(.25,.53,tex.a) * (1.0-smoothstep(.31,.71,progress));
			float fingers = (1.0-smoothstep(.012,.060,abs(tread-reach+.24))) * tex.g + tracks*.64;
			float lace = clamp(strands+fingers*.65,0.0,1.0);
			float remain = smoothstep(.0,.13,progress)*(1.0-smoothstep(.51,1.0,progress));
			vec3 wet = mix(vec3(.043,.19,.29),vec3(.17,.43,.56),tex.a);
			ALBEDO = mix(wet,vec3(.68,.89,.93),lace);
			ALPHA = remain * max(sheet*.67,lace*.72);
		} else {
			float size = mix(.13,.86,1.0-pow(1.0-progress,2.4));
			float wave = (1.0-smoothstep(.015,.07,abs(r-size + .035*sin(angle*7.0+turn))));
			float visible_arc = smoothstep(-.26,.56,sin(angle*2.0+turn*7.7));
			ALBEDO = vec3(.59,.84,.93);
			ALPHA = wave*visible_arc*(1.0-smoothstep(.16,1.0,progress))*strength;
		}
	}
}
