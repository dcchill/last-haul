shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform vec4 lh_air;
uniform float wind = 0.018;
uniform float threshold = 0.37;

// Distant trees: cards lit from straight above, far paler than the full tree. Between
// these distances they go from the full tree's light and shade to their own.
uniform vec2 match_span = vec2(0.0);
uniform float match_tone = 1.0;

#include "res://shaders/distance_fade.gdshaderinc"

void vertex(){
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	VERTEX = fade_shape(VERTEX,fade_shown);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float shade = sin(dot(MODEL_MATRIX[3].xz,vec2(.58,.4)));
	COLOR.rgb *= vec3(1.+.16*shade,1.+.085*shade,1.-.015*shade);
	if(match_span.y>0.0){
		vec3 toward = MAIN_CAM_INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz;
		float own = smoothstep(match_span.x,match_span.y,length(toward));
		vec3 facing = normalize(vec3(normalize(toward.xz+vec2(1e-4)),1.0).xzy);
		NORMAL = normalize(mix(inverse(mat3(MODEL_MATRIX))*facing*length(MODEL_MATRIX[1].xyz),NORMAL,own));
		COLOR.rgb *= mix(match_tone,1.0,own);
	}
	float wave = sin(dot(p.xz,vec2(0.47,0.24)) + TIME*1.53) + 0.43*sin(TIME*2.53 + p.z);
	VERTEX.x += wave*wind*(1.0-UV.y)*lh_air.w*mix(1.08,.58,fade_grow);
	VERTEX = fade_collapse(VERTEX,fade_shown);
}
void fragment(){
	if(fade_hides(FRAGCOORD.xy,fade_shown)){
		discard;
	}
	vec4 leaf = texture(leaves,UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = threshold;
	// Both faces share the same outward canopy normal.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 pigment = leaf.rgb * COLOR.rgb;
	float green = smoothstep(.01,.14,pigment.g-pigment.b);
	vec3 moss = pigment * vec3(.83,.88,1.06);
	ALBEDO = mix(pigment,mix(moss,vec3(dot(moss,vec3(.21,.72,.07))),.13),green);
	ROUGHNESS = 0.88;
	BACKLIGHT = ALBEDO * 0.29;
}
