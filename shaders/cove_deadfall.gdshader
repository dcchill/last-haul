// One draw covers pine bark and the exposed end fibres on both fallen pieces.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/distance_fade.gdshaderinc"

uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D ridges : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D broken : source_color, filter_linear_mipmap_anisotropic;

void vertex() {
	fade_shown = fade_amount(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, PROJECTION_MATRIX, IN_SHADOW_PASS);
	VERTEX = fade_collapse(VERTEX, fade_shown);
}

void fragment() {
	if (fade_hides(FRAGCOORD.xy, fade_shown)) { discard; }
	float exposed = 1.0 - COLOR.a;
	vec3 dry = texture(broken, UV).rgb * vec3(0.74, 0.64, 0.55);
	ALBEDO = mix(texture(bark, UV).rgb, dry, exposed) * COLOR.rgb;
	NORMAL_MAP = texture(ridges, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.13, exposed);
	ROUGHNESS = mix(0.92, 0.83, exposed);
}
