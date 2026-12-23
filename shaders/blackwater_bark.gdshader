shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rain;
uniform sampler2D arm : filter_linear_mipmap, repeat_enable;
uniform bool palm = false;
varying vec3 p;
varying vec3 n;
void vertex(){
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	p = VERTEX;
	n = NORMAL;
	VERTEX = fade_collapse(VERTEX,fade_shown);
}
void fragment(){
	if(fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	float blend = smoothstep(0.24,0.82,abs(n.x));
	vec2 a = vec2(p.x,-p.y)*vec2(0.89,0.6);
	vec2 b = vec2(p.z,-p.y)*vec2(0.89,0.6);
	float value = mix(0.55,1.1,smoothstep(0.05,1.42,p.y));
	if(palm){
		a = a.yx*vec2(1.8,0.63);
		b = b.yx*vec2(1.8,0.63);
		float ring = fract(p.y*6.7 + 0.21*sin(p.x*8.0+p.z*6.0));
		value *= 1.27+0.29*smoothstep(0.16,0.95,ring)-0.28*smoothstep(0.91,1.0,ring);
	}
	vec3 col = mix(texture(bark,a).rgb,texture(bark,b).rgb,blend);
	vec2 d = mix(texture(bark_n,a).rg,texture(bark_n,b).rg,blend)-0.5;
	if(palm) d=d.yx;
	vec3 delta = vec3(d.x*(1.0-blend),d.y,d.x*blend);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*delta*0.86);
	vec2 data=mix(texture(arm,a).rg,texture(arm,b).rg,blend);
	float flood=1.-smoothstep(.0,.81,p.y+data.r*.26);
	float algae=smoothstep(.48,.98,texture(arm,p.xz*.48+vec2(.0,p.y*.21)).r);
	vec3 pale=mix(vec3(.58,.61,.44),vec3(.85,.89,.81),algae);
	ALBEDO=col*value*(palm ? vec3(.98,.97,.96) : pale*1.47)*(1.-.39*flood-.17*rain);
	ROUGHNESS=clamp(data.g-.21*rain-.13*flood,.35,.93);
	AO=data.r;
}
