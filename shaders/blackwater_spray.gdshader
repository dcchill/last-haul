shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap;
uniform float rain;
varying vec3 hue;
void vertex(){
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float edge = COLOR.a;
	float gust = sin(dot(p.xz,vec2(.48,.28))+TIME*1.21)+.36*sin(p.y*2.3+TIME*2.9);
	VERTEX.xz+=edge*(.044+rain*.04)*gust*vec2(.94,.34);
	VERTEX = fade_collapse(VERTEX,fade_shown);
	float vigor = sin(dot(MODEL_MATRIX[3].xz,vec2(.37,.73)));
	hue=COLOR.rgb*mix(vec3(.93,.95,1.03),vec3(1.13,1.04,.8),vigor*.5+.5);
}
void fragment(){
	if(fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 leaf=texture(pigment,UV);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.245;
	vec3 data=texture(arm,UV).rgb;
	vec2 veins=texture(relief,UV).rg-.5;
	NORMAL=normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(veins.x*.46,1.,veins.y*.46),.68));
	ALBEDO=leaf.rgb*hue*(1.-rain*.17);
	ROUGHNESS=clamp(data.g-rain*.23,.29,.97);
	BACKLIGHT=ALBEDO*.48;
	AO=data.r;
	SPECULAR=.21;
}
