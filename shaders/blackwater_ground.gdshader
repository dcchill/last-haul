shader_type spatial;
#include "res://shaders/tidal_bed.gdshaderinc"
// The surface ID only changes where a baked ribbon or paint exists.
// Sapling margins, shoulders and the flat field share the same coordinates.
uniform int surface = 0;
uniform float rain;
varying vec3 pos;
uniform sampler2D field_c : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D field_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D field_a : filter_linear_mipmap,repeat_enable;
uniform sampler2D litter_c : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D litter_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D litter_a : filter_linear_mipmap,repeat_enable;
uniform sampler2D peat_c : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D peat_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D peat_a : filter_linear_mipmap,repeat_enable;
uniform sampler2D sand_c : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sand_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sand_a : filter_linear_mipmap,repeat_enable;
uniform sampler2D chips_c : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D chips_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D chips_a : filter_linear_mipmap,repeat_enable;
uniform sampler2D rut_c : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rut_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rut_a : filter_linear_mipmap,repeat_enable;
uniform sampler2D road_c : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D road_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D road_a : filter_linear_mipmap,repeat_enable;

void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = pos.xz;
	vec4 data = district(p);
	float shoulder = (1.-data.r)*10.-5.5;
	float path = (1.-data.g)*3.6;
	mat2 turn = mat2(vec2(.8,.6),vec2(-.6,.8));
	vec2 scatter = texture(peat_a,p*.057).gr - .64;
	float mottle = texture(field_c,turn*p*.071).g-.135;
	vec2 fine = p + scatter*.035;
	float grain = texture(chips_a,p*.54).r-.74;
	float drift = clamp(mottle*1.15+(scatter.x-scatter.y)*.35+grain*.39,-.46,.41);
	float dust = smoothstep(-.32,.16,shoulder+drift*.71);
	float fill = 1.-smoothstep(.44,1.83,shoulder+drift*1.48);
	float band = 1.-smoothstep(.98,1.87,path+drift*1.57);
	float wheel = 1.-smoothstep(.084,.47,abs(path-.79+drift*.39));
	float grooves = 1.-smoothstep(.23,.72,abs(abs(shoulder+2.78)-.94));
	float wet = 1.-smoothstep(-.29,-.033,pos.y+.089*drift);
	float marl = 1.-smoothstep(-.12,.027,pos.y-.054*drift);
	float beach = surface==1 ? smoothstep(.0,.81,COLOR.r+drift*.43) : 0.;
	float breakdown = texture(litter_a,p*.141).r-texture(peat_a,p*.217).r;
	float dead = smoothstep(-.24,.79,.57*data.b+drift+breakdown*.91+.17);
	float soil = clamp(.09+.21*data.b+.63*marl-drift*.65,0.,1.);
	float gravel = surface==5 ? 1. : fill;
	if(surface==3 || surface==6 || surface==7 || surface==8) {
		if(surface==8) dust=0.;
		gravel=1.;
	} else if(surface==4) {
		gravel=max(gravel,1.-smoothstep(.53,1.61,shoulder+drift*1.22));
	}
	vec3 pigment=vec3(0.);
	vec3 arm=vec3(0.);
	vec2 slope=vec2(0.);
	vec2 a=fine*.5;
	vec2 b=turn*fine/1.5;
	vec2 c=turn*fine*.5;
	vec2 d=fine*.42;
	vec2 e=fine/3.;
	vec2 f=turn*fine/2.17;
	vec2 g=p*.5;
	float lawn=(1.-beach)*(1.-soil)*(1.-dead);
	float duff=(1.-beach)*dead*(1.-marl);
	float mud=max(0.,1.-lawn-duff-beach);
	vec3 bed = texture(field_c,a).rgb*lawn*vec3(.69,1.14,.87)+texture(litter_c,b).rgb*duff*vec3(.56,.74,.62)+texture(peat_c,c).rgb*mud+texture(sand_c,d).rgb*beach;
	vec3 packed = texture(field_a,a).rgb*lawn+texture(litter_a,b).rgb*duff+texture(peat_a,c).rgb*mud+texture(sand_a,d).rgb*beach;
	vec2 relief = (texture(field_n,a).rg-.5)*lawn+transpose(turn)*((texture(litter_n,b).rg-.5)*duff+(texture(peat_n,c).rg-.5)*mud)+(texture(sand_n,d).rg-.5)*beach;
	float compact = band*clamp(.72+breakdown*.39+.37*wheel,.2,1.)*(1.-gravel);
	pigment = mix(bed,texture(rut_c,f).rgb*mix(1.24,.88,wheel),compact);
	arm = mix(packed,texture(rut_a,f).rgb,compact);
	slope = mix(relief,transpose(turn)*(texture(rut_n,f).rg-.5),compact);
	pigment = mix(pigment,texture(chips_c,e).rgb*vec3(1.05,.96,.81),gravel);
	arm = mix(arm,texture(chips_a,e).rgb,gravel);
	slope = mix(slope,texture(chips_n,e).rg-.5,gravel);
	if(surface==3 || surface==6 || surface==7 || surface==8) {
		vec3 worn = texture(road_c,g).rgb;
		vec3 tar = texture(road_a,g).rgb;
		float trace = (surface==8 ? .0 : grooves);
		worn *= (1.08-.24*trace)*vec3(.73,.92,1.11);
		if(surface==6 || surface==7) {
			float intact = smoothstep(.38,.78,tar.r+.63*drift-.14*trace);
			vec3 stripe = surface==6 ? vec3(.48,.47,.41) : vec3(.61,.38,.085);
			worn=mix(worn,stripe*(.36+tar.r*.53),intact*.91);
		}
		pigment=mix(worn,pigment,dust);
		arm=mix(tar,arm,dust);
		arm.g-=trace*.065;
		slope=mix(texture(road_n,g).rg-.5,slope,dust);
	}
	vec3 n=mat3(VIEW_MATRIX)*vec3(slope.x,0.,-slope.y);
	NORMAL=normalize(NORMAL+n*1.46);
	ALBEDO=pigment*clamp(1.+mottle*.67+(scatter.x-scatter.y)*.18,.74,1.22)*(1.-wet*.54-rain*.19);
	ROUGHNESS=mix(clamp(arm.g,.41,.98),.21,max(wet,rain*(.57+drift*.46)));
	AO=arm.r;
}
