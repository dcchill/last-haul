shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/regional_clouds.gdshaderinc"
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap;
uniform float rain;
uniform bool live;
varying vec3 tint;
varying vec3 world;
varying float shade;

void vertex() {
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float vitality = sin(dot(origin.xz,vec2(1.39,.80)));
	float vigor = .5+.5*sin(dot(origin.xz,vec2(.06,.19))+vitality);
	tint = mix(vec3(1.08,.88,.68),vec3(.73,1.01,.91),vigor);
	float growth = smoothstep(0.,.44,VERTEX.y);
	shade = mix(.47,1.,smoothstep(0.,.68,growth));
	if (live) {
		float wave = sin(dot(origin.xz,vec2(.44,.21))+TIME*1.47)+.38*sin(TIME*2.7+origin.z);
		VERTEX.x += growth*wave*lh_air.w*.011;
	}
	VERTEX = fade_collapse(fade_shape(VERTEX,fade_shown),fade_shown);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	if (fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 base = texture(pigment,UV);
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = .18;
	vec3 color = base.rgb * (1.-.23*rain);
	vec3 packed = texture(arm,UV).rgb;
	AO = packed.r;
	ROUGHNESS = clamp(packed.g - rain*.24,.26,.99);
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = live ? .47 : .89;
	if (live) {
		color *= shade*tint;
		NORMAL = normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.),.72));
		BACKLIGHT = color*.52;
	}
	ALBEDO = color*cloud_shadow(world);
	SPECULAR = .19;
}
