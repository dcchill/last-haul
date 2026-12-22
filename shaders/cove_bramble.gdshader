shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/distance_fade.gdshaderinc"
global uniform vec4 lh_air;
uniform float rain = 0.0;

void vertex() {
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float patch = sin(dot(origin.xz,vec2(.47,.24)));
	COLOR.rgb *= mix(vec3(.82,.93,.86),vec3(1.2,1.,.76),patch*.5+.5);
	float gust = sin(TIME*1.53+dot(origin.xz,vec2(.47,.24)))+.43*sin(TIME*2.53+origin.z);
	VERTEX.x += .064*max(VERTEX.y,0.)*VERTEX.y*gust*lh_air.w;
	VERTEX = fade_collapse(fade_shape(VERTEX,fade_shown),fade_shown);
}

void fragment() {
	vec3 pigment = COLOR.rgb*(.89+.26*UV.x);
	ALBEDO = pigment*(1.-.26*rain);
	ROUGHNESS = mix(.76,.39,rain);
	BACKLIGHT = pigment*.26;
}
