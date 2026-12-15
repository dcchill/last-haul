shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool skin = false;
uniform bool painted = false;
instance uniform vec4 wear = vec4(0.5);
instance uniform vec4 trauma = vec4(0.0);
instance uniform vec3 impact = vec3(0.0,-3.0,0.0);
varying vec3 local_pos;

float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec4 n = vec4(0.0,1.0,59.0,60.0)+dot(cell,vec2(1.0,59.0));
	vec4 h = fract(sin(n)*43758.5453);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

void vertex(){
	local_pos = VERTEX;
}

void fragment(){
	vec3 base = COLOR.rgb;
	if(painted) {
		base *= texture(fabric,UV).rgb;
	}
	vec2 uv = UV*9.0+wear.xx*15.0;
	float broad = noise_at(uv*1.7);
	float detail = noise_at(uv*11.0);
	float grain = noise_at(uv*25.0);
	float side = smoothstep(-.08,.08,local_pos.x*wear.w);
	float stage = wear.z*(.29+.71*side);
	float y = local_pos.y;
	float blood = smoothstep(.56,.82,broad*.63+detail*.31+grain*.14)*stage;
	float mud = (1.0-smoothstep(.06,.58,y))*broad;
	if(skin){
		float vein = 1.0-smoothstep(.015,.06,abs(noise_at(uv*3.0+detail*.28)-.49));
		base = mix(base,base.gbr*vec3(.82,.97,.69),.26*wear.y);
		base = mix(base,vec3(.054,.014,.019),stage*vein*.57);
		base = mix(base,vec3(.114,.021,.016),smoothstep(.68,.84,broad*.72+detail*.34)*stage);
		base *= vec3(1.13,1.06,1.05);
		ROUGHNESS = .58+detail*.24;
	}else{
		vec3 tone = mix(vec3(.7,.88,1.16),vec3(1.19,.83,.59),wear.y);
		base *= mix(tone,tone.bgr,smoothstep(.91,1.06,y))*(.85+.46*wear.x);
		float fray = smoothstep(.81,.93,broad*.35+detail*.6+grain*.16);
		base = mix(base,base*vec3(.26,.20,.16),fray);
		ROUGHNESS = .79+detail*.15;
	}
	float arm = smoothstep(.13,.24,abs(local_pos.x));
	float wound = mix(mix(trauma.z,trauma.w,step(0.0,local_pos.x)),mix(trauma.x,trauma.y,step(0.0,local_pos.x)),arm);
	float torn = (1.0-smoothstep(.025,.14,distance(local_pos,impact)-grain*.036));
	blood = max(blood,max(torn,wound*smoothstep(.5,.79,broad+.24*detail)));
	base = mix(base,vec3(.062,.012,.008)*(.45+detail),blood*.9);
	ALBEDO = mix(base,vec3(.042,.032,.021),mud*.78);
	ROUGHNESS = mix(ROUGHNESS,.42,blood);
	SPECULAR = .31;
}
