shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform vec4 lh_air;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform float rain = 0.;
uniform float wind = 0.;
uniform float clip_at = .39;
uniform float height = 1.;
uniform bool foliage = true;
varying float shade;
varying vec3 tint;

#include "res://shaders/distance_fade.gdshaderinc"

void vertex() {
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	if (height > 10. && length(MODEL_MATRIX[1].xyz) < .6) {
		// Compress the clear bole below the first whorl on young firs.
		// All bark, dead branch and spray surfaces share this remapping.
		VERTEX.y -= clamp(VERTEX.y,0.,3.8)*.85;
	}
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float vigor = sin(dot(MODEL_MATRIX[3].xz, vec2(1.98,3.97)));
	float growth = smoothstep(.0,height,VERTEX.y);
	shade = mix(.57,1.,smoothstep(.0,.64,growth));
	tint = mix(vec3(1.07,.88,.72),vec3(.79,1.04,.91),.5+.5*vigor);
	float wave = sin(dot(p.xz,vec2(.47,.24))+TIME*1.53)+.36*sin(TIME*2.53+p.z);
	VERTEX.x += growth*wave*wind*lh_air.w;
	VERTEX = fade_collapse(fade_shape(VERTEX,fade_shown),fade_shown);
}

void fragment() {
	if (fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 base = texture(pigment,UV);
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = clip_at;
	vec3 packed = texture(arm,UV).rgb;
	AO = packed.r;
	ALBEDO = base.rgb * mix(1.,.74,rain);
	if (foliage) {
		ALBEDO *= shade*tint;
		BACKLIGHT = ALBEDO*.43;
	}
	ROUGHNESS = clamp(packed.g - rain*.23,.29,.96);
	METALLIC = packed.b;
	SPECULAR = .24;
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = foliage ? .53 : .93;
}
