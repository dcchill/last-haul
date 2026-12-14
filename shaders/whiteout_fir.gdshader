shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float snow_load = .42;
uniform float far_tree = 0.;
varying vec3 offset;
varying float coverage;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	fade_shown = fade_amount(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, PROJECTION_MATRIX, IN_SHADOW_PASS);
	offset = p - MODEL_MATRIX[3].xyz;
	coverage = .12*sin(dot(MODEL_MATRIX[3].xz,vec2(.08,.11))) + snow_load;
	VERTEX.x += sin(p.x*.54 + p.z*.9 + TIME*1.7) * VERTEX.y*.0015;
	VERTEX = fade_collapse(VERTEX,fade_shown);
}
void fragment() {
	if(fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 albedo = texture(leaves,UV);
	ALPHA = albedo.a;
	ALPHA_SCISSOR_THRESHOLD = .36;
	float line = .6*sin(offset.y*5.5+offset.x*4.+offset.z*3.8)+.4*cos(offset.y*7.-offset.x*5.7+offset.z);
	float weight = clamp(coverage*.65+.16*line + albedo.g*1.95+(1.-UV.y)*.14,0.,1.);
	vec3 rime = mix(vec3(.13,.19,.25),vec3(.48,.55,.65),max(0.,line));
	vec3 leaf = albedo.rgb*COLOR.rgb*vec3(.48,.57,.64);
	float dust = smoothstep(.50,.86,weight)*mix(1.,.22,far_tree);
	ALBEDO = mix(leaf,rime,dust);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = .9;
	BACKLIGHT = ALBEDO*.17;
}
