shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/regional_clouds.gdshaderinc"
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform float rain;
uniform bool meadow;
uniform bool brush;
uniform bool live;
uniform bool wall_vine = false;
global uniform float lh_cove_wet;
varying vec3 shoot_normal;
varying vec3 world;
varying vec3 tint;
varying float shade;

void vertex(){
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	vec3 base = MODEL_MATRIX[3].xyz;
	shoot_normal = MODEL_NORMAL_MATRIX*NORMAL;
	float age = .5+.5*sin(dot(base.xz,vec2(.47,.31))+sin(base.x*.19)*1.9+sin(base.z*2.1));
	tint = mix(vec3(.71,.98,.76),vec3(1.41,1.12,.89),age);
	shade = smoothstep(-.025,meadow ? .29 : .12,VERTEX.y);
	if(live){
		float breeze = sin(dot(base.xz+VERTEX.xz,vec2(.31,.46))+TIME*1.57)+.37*sin(TIME*2.4+base.z);
		VERTEX.x += max(0.,VERTEX.y)*shade*breeze*lh_air.w*(wall_vine?.008:.042);
	}
	VERTEX = fade_collapse(fade_shape(VERTEX,fade_shown),fade_shown);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	if (fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 leaf = texture(pigment,UV);
	vec3 data = texture(arm,UV).rgb;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .32;
	vec3 color = leaf.rgb;
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = .91;
	if(brush){
		NORMAL = normalize(mat3(VIEW_MATRIX)*shoot_normal);
		NORMAL_MAP_DEPTH = .21;
		color *= vec3(.51,.62,.42)*tint*mix(.52,1.,shade);
		BACKLIGHT = color*.13;
	} else if(live){
		NORMAL = normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.),meadow ? .76 : .37));
		NORMAL_MAP_DEPTH = meadow ? .14 : .46;
		color *= mix(.35,1.15,shade)*(meadow ? tint : vec3(1.));
		BACKLIGHT = color*.27;
	}
	float wet = wall_vine?lh_cove_wet:rain;
	ALBEDO = color*(1.-.29*wet)*cloud_shadow(world);
	AO = data.r;
	ROUGHNESS = clamp(data.g-.29*wet,live ? .73 : .33,.97);
	SPECULAR = live ? .034 : .2;
}
