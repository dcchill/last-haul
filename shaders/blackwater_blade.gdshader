shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D film : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 tint : source_color;
uniform float height = 1.;
uniform float rain;
varying vec3 local;
varying vec3 stains;
void vertex(){
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	local=VERTEX;
	vec3 origin=MODEL_MATRIX[3].xyz;
	float sway=sin(dot(origin.xz,vec2(.46,.33))+TIME*1.84)+.27*sin(VERTEX.y*3.+TIME*2.55);
	float age=.5+.5*sin(dot(origin.xz,vec2(.16,.34))+1.8*sin(origin.x));
	stains=mix(vec3(.74,.91,.81),vec3(1.13,1.03,.76),age);
	VERTEX.xz += vec2(.035,.009)*sway*smoothstep(.0,height,VERTEX.y)*(1.+rain);
	VERTEX=fade_collapse(VERTEX,fade_shown);
}
void fragment(){
	if(fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	float t=clamp(local.y/height,.0,1.);
	vec2 q=vec2(local.x+local.z*.57,local.y);
	vec2 ribs=texture(film,q*vec2(4.6,.48)).rg;
	float scald=smoothstep(.65,1.,t+(.78-ribs.r)*.86);
	vec3 surface=tint*mix(.23,.67,smoothstep(.02,.84,t))*stains*clamp(.5+.86*ribs.g,.53,1.18);
	ALBEDO=mix(surface,surface*vec3(1.3,.89,.51),scald)*(1.-rain*.19);
	NORMAL=normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.),.39));
	BACKLIGHT=ALBEDO*.22;
	ROUGHNESS=.73-rain*.31;
	SPECULAR=.24;
}
