// Imported palette or vertex-painted models (infected, survivors, weapons): the
// StandardMaterial3D look they had, plus PSX vertex snap and affine UVs. No UV
// quantising: palette swatches would bleed.
// model_two_sided.gdshader is this with cull_disabled; keep the two in step.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

#include "res://shaders/psx.gdshaderinc"
#ifdef LH_DISTANCE_FADE
#include "res://shaders/distance_fade.gdshaderinc"
#endif

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_vertex_color = false;
uniform float roughness_v : hint_range(0.0, 1.0) = 0.9;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.3;

// UV and 1, scaled by view depth (see surface.gdshader).
varying vec3 uv_affine;

void vertex() {
#ifdef LH_DISTANCE_FADE
	fade_shown = fade_amount(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, PROJECTION_MATRIX, IN_SHADOW_PASS);
	VERTEX = fade_shape(VERTEX, fade_shown);
#endif
	if (!IN_SHADOW_PASS) {
		VERTEX = psx_snap(VERTEX, MODELVIEW_MATRIX, PROJECTION_MATRIX, vec2(20.0, 50.0), 0.0);
	}
	uv_affine = vec3(UV, 1.0) * -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
#ifdef LH_DISTANCE_FADE
	VERTEX = fade_collapse(VERTEX, fade_shown);
#endif
}

void fragment() {
#ifdef LH_DISTANCE_FADE
	if (fade_hides(FRAGCOORD.xy, fade_shown)) {
		discard;
	}
#endif
	vec2 uv = uv_affine.z > 0.01 ? mix(UV, uv_affine.xy / uv_affine.z, psx_affine_strength) : UV;
	ALBEDO = gi_albedo(albedo.rgb * texture(albedo_tex, uv).rgb * (use_vertex_color ? COLOR.rgb : vec3(1.0)), PROJECTION_MATRIX);
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
	SPECULAR = specular_v;
}
