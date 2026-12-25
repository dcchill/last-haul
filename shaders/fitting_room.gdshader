shader_type canvas_item;
render_mode unshaded;
// A defocused steel-lined bay, drawn behind the transparent equipment viewport.
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
uniform float axis = .5;
uniform bool portrait = false;

float pool(vec2 p, vec2 radius) {
	vec2 d = p / radius;
	return exp(-dot(d,d));
}
float seam(float n, float spread) {
	return 1.-smoothstep(0.,spread,abs(fract(n+.5)-.5));
}

void fragment() {
	vec2 p = UV - vec2(axis,.46);
	float h = UV.y;
	vec3 wear = texture(patina,UV*vec2(1.26,.71)).rgb;
	float mist = textureLod(patina, UV*.53+vec2(.18,.13), 4.).r;
	vec3 steel;
	if (portrait) {
		// Soft overhead spill across the vented locker doors.
		float bay = p.x*5.45+.5;
		float vent = smoothstep(.24,.33,h)*(1.-smoothstep(.39,.46,h));
		vent *= (1.-smoothstep(.21,.34,abs(fract(bay)-.5)))*seam(h*35.,.44);
		float panels = seam(bay,.068)+seam(h*1.48-.18,.036);
		float window = pool(p+vec2(.09,.23),vec2(.165,.45));
		steel = vec3(.11,.124,.124) + vec3(.37,.361,.318)*window;
		steel += vec3(.092,.157,.187)*pool(p-vec2(.135,.03),vec2(.11,.42));
		steel *= .58+.53*mist+.19*wear.r-.14*panels-.12*vent;
		steel += vec3(.17,.17,.147)*window*seam((h+p.x*.5)*6.,.34);
		float y = max(.001,h-.73);
		vec2 slab = vec2(p.x,y*2.1)/(y+.144);
		vec3 grit = texture(patina,slab*vec2(.72,1.34)).rgb;
		float joint = seam(slab.x*.72+.5,.008)+seam(slab.y*2.6,.015);
		float footlight = pool(p-vec2(0.,.399),vec2(.24,.092));
		vec3 floor_color = vec3(.093,.108,.118) + vec3(.32,.342,.34)*footlight;
		floor_color *= .75+.6*grit.r+.14*grit.g-.3*joint;
		steel = mix(steel,floor_color,smoothstep(.716,.805,h));
	} else {
		// Charcoal work surface, diffuse diagonal light and fine cutting guides.
		vec2 mat = vec2(p.x*1.78,p.y);
		float pool_light = pool(mat+vec2(.14,.14),vec2(.64,.30));
		float grid = max(seam(mat.x*22.,.035),seam(mat.y*22.,.035));
		steel = vec3(.056,.066,.075)+vec3(.136,.158,.165)*pool_light;
		steel *= .72+.48*mist+.25*wear.r+.058*grid;
		steel += vec3(.048,.044,.036)*pool(vec2(mat.x,mat.y+.5*mat.x+.26),vec2(.44,.095));
		steel *= 1.-.54*pool(mat-vec2(.02,.105),vec2(.45,.047));
	}
	vec2 halo = portrait ? vec2(.25,.65) : vec2(.49,.40);
	float fade = pool(p,halo);
	vec3 color = mix(vec3(.028,.039,.048),steel,fade * (portrait ? 1. : .92));
	color *= .54+.46*smoothstep(.0,.18,h)*(1.-smoothstep(.86,1.,h));
	float grain = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))))-.5;
	COLOR = vec4(color + grain*.028,1.);
}
