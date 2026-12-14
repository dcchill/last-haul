// What DistanceFade draws an opaque StandardMaterial3D with. The engine's own distance
// fade measures from the light in shadow passes, so it would punch holes in shadows.
// LH_FADE_TWO_SIDED and LH_FADE_NEAREST are set by scripts/art/distance_fade.gd.
shader_type spatial;
#ifdef LH_FADE_TWO_SIDED
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

#include "res://shaders/distance_fade.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
#ifdef LH_FADE_NEAREST
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_nearest_mipmap, repeat_enable;
#else
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_depth = 0.0;
uniform bool use_vertex_color = false;
uniform float roughness_v : hint_range(0.0, 1.0) = 1.0;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.5;

void vertex() {
	fade_shown = fade_amount(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, PROJECTION_MATRIX, IN_SHADOW_PASS);
	VERTEX = fade_collapse(VERTEX, fade_shown);
}

void fragment() {
	if (fade_hides(FRAGCOORD.xy, fade_shown)) {
		discard;
	}
	ALBEDO = albedo.rgb * texture(albedo_tex, UV).rgb * (use_vertex_color ? COLOR.rgb : vec3(1.0));
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
	SPECULAR = specular_v;
}
