shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform int layer_kind = 0; // 0 flagstone floor; 1 obstacle
uniform vec3 contact = vec3(1.36, 0.0, 0.52);
uniform float wet_age = 0.0;
uniform vec4 dry_a : source_color = vec4(.16,.22,.28,1);
uniform vec4 dry_b : source_color = vec4(.22,.30,.36,1);
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	wn = normalize((MODEL_NORMAL_MATRIX * NORMAL).xyz);
}

void fragment() {
	vec3 q=wp-contact;
	float born=smoothstep(0.0,.24,wet_age);
	float fade=1.0-smoothstep(.75,1.85,wet_age);
	float pooled=born*fade;
	if (layer_kind == 0) {
		// Broad stone joints reveal identical terrain on both sides of the comparison.
		vec2 stone = wp.xz * vec2(1.20,1.48);
		stone.x += floor(stone.y)*.47;
		vec2 t=fract(stone);
		float line_dist=min(min(t.x,1.0-t.x),min(t.y,1.0-t.y));
		float aa=clamp(length(fwidth(stone))*.39,.012,.16);
		float seam=smoothstep(.028-aa,.028+aa,line_dist);
		float tile=.5+.5*sin(dot(floor(stone),vec2(2.4,6.1)));
		vec3 dry=mix(dry_a.rgb,dry_b.rgb,tile*.42)*mix(.76,1.0,seam);
		vec2 wet=(q.xz-vec2(-.41+.55*born,.03-.12*born))*vec2(.83,1.53);
		float ang=atan(wet.y,wet.x);
		float rad=length(wet)+.073*sin(ang*7.0+.66)+.046*sin(ang*15.0+.63);
		float border=mix(.18,1.06,born);
		float field=1.0-smoothstep(border-.14,border+.047,rad);
		float wetness=field*pooled;
		float glint=pow(1.0-abs(sin(wp.x*7.0 + wp.z*10.6 + wet_age*1.3)),15.0);
		float thin=glint*wetness*.22*smoothstep(.21,.74,tile)*(1.0-smoothstep(.52,1.19,wet_age));
		// A broken cool sheen, narrower and shorter lived than the dark soaked stone.
		float arc=1.0-smoothstep(.035,.115,abs(rad-border+.18));
		float sheen=arc*smoothstep(-.21,.59,sin(ang*2.70+.42))*wetness*(1.0-smoothstep(.30,1.28,wet_age));
		sheen *= .48 + .52*smoothstep(.04,.84,sin(wp.x*23.0 + wp.z*17.0));
		ALBEDO = dry*(1.0 - wetness*.37) + thin*vec3(.22,.46,.59)
			+ sheen*vec3(.080,.18,.25);
	} else {
		float facets=.48+.52*max(0.0,dot(wn,normalize(vec3(-.53,.79,.51))));
		float splits=.5+.5*sin(wp.y*27.0+wp.z*14.0+wp.x*4.0);
		vec3 dry=mix(dry_a.rgb,dry_b.rgb,facets*.82+splits*.085);
		// Wetness stays at the base and climbs the strike side only.
		float facing=1.0-smoothstep(.15,.42,q.x);
		float surge=(.21 + .66 * smoothstep(.0,.22,wet_age)) *
			(1.0-.40*smoothstep(.26,.93,wet_age));
		float edge=1.0-smoothstep(surge-.06,surge+.055,wp.y+.055*sin(wp.z*32.0));
		float wet=pooled*facing*edge;
		float runs=pow(1.0-abs(sin(wp.z*82.0+3.1*sin(wp.z*21.5)+wp.y*4.0)),11.0);
		ALBEDO=dry*(1.0 - wet*.53) + vec3(.18,.42,.55)*runs*wet*.50;
	}
}
