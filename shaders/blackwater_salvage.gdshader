// The flooded sedans corrode up from the road. The fire-damaged shells
// have a separate soot bloom rising from the cabin and faded exposed steel.
shader_type spatial;
uniform sampler2D paint : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D damage : filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D pitting : hint_normal,filter_linear_mipmap_anisotropic;
uniform bool burnt;
varying vec3 p;
void vertex(){
	p=VERTEX;
}
void fragment(){
	vec2 q=UV*1.65;
	vec3 panel=texture(damage,q*.31).rgb;
	vec3 spots=texture(damage,q*1.4).rgb;
	float sill=1.-smoothstep(.22,.79,p.y+.28*(panel.r-.5));
	float wheel=1.-smoothstep(.26,.55,length(vec2(abs(p.z)-1.35,p.y-.29)));
	float rot=smoothstep(.52,.79,panel.r*.57+spots.g*.42+sill*.39+wheel*.33);
	vec3 enamel=texture(paint,q).rgb*vec3(.59,.42,.30);
	vec3 scale=texture(oxide,q*.57).rgb*vec3(.79,.63,.52);
	vec3 metal=mix(enamel,scale,rot);
	if(burnt){
		float heat=1.-smoothstep(.38,1.8,abs(p.z)-p.y*.48+panel.r*.7);
		float ash=smoothstep(.52,.82,.32*panel.g+.52*spots.r+.36*heat);
		metal=mix(metal*.24,vec3(.013,.011,.009)+vec3(.082,.079,.07)*ash,heat);
	}
	ALBEDO=metal;
	METALLIC=.22*(1.-rot);
	ROUGHNESS=burnt?.95:mix(.63,.94,rot);
	NORMAL_MAP=mix(texture(relief,q).rgb,texture(pitting,q*.57).rgb,rot);
	NORMAL_MAP_DEPTH=.22+.69*rot;
}
