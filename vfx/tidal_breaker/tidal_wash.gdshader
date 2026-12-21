shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D detail_map : repeat_enable, filter_linear;
uniform float wash = -0.1;
uniform bool base_only = false;
void fragment() {
	vec2 p=(UV-0.5)*2.0;
	float angle=atan(p.y,p.x);
	float r=length(p);
	float a=r+.065*sin(angle*7.0+r*6.0)
		+.032*sin(angle*15.0-r*11.0)+.045*cos(angle*4.0+r*9.0);
	float age=clamp(wash,0.0,1.0);
	float reach=mix(.26,.84,1.0-pow(1.0-age,2.5));
	if (base_only) {
		reach = mix(.17,.71,smoothstep(0.0,.57,age));
	}
	vec4 pigment=texture(detail_map,UV*vec2(0.83,1.5)-vec2(age*.155,0.0));
	float broad=1.0-smoothstep(reach-.13,reach+.02,a);
	float in_front=smoothstep(-.30,.38,p.x);
	float tear=smoothstep(.29,.64,pigment.a+.21*sin(angle*5.0-age*2.1));
	float outline=(1.0-smoothstep(.014,.065,abs(a-(reach-.023))))*tear;
	float runner=(1.0-smoothstep(.025,.098,abs(a-(reach-.21))))*in_front*tear*.46;
	float lace=max(max(outline,runner),pigment.g*.53*broad);
	vec3 deep=mix(vec3(.045,.19,.33),vec3(.10,.42,.56),pigment.a);
	ALBEDO=mix(deep,vec3(.73,.94,.98),lace);
	float fade=smoothstep(0.0,.16,age)*(1.0-smoothstep(.50,1.0,age));
	ALPHA=fade*max(broad*.73,lace*.92);
	if (base_only) {
		ALBEDO = deep * 0.85;
		ALPHA = fade * broad * 0.78;
	}
}
