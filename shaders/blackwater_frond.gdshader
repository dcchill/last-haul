shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://shaders/distance_fade.gdshaderinc"

uniform vec3 crown;
void vertex() {
	fade_shown = fade_amount(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, PROJECTION_MATRIX, IN_SHADOW_PASS);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 1.33 + dot(world.xz, vec2(0.31, 0.22))) + 0.32 * sin(TIME * 2.4 + world.z);
	VERTEX.xz += vec2(0.033, 0.013) * wave * smoothstep(0.1, 3.0, length(VERTEX-crown));
	VERTEX = fade_collapse(VERTEX, fade_shown);
}
void fragment() {
	if (fade_hides(FRAGCOORD.xy, fade_shown)) discard;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb * 0.72;
	BACKLIGHT = ALBEDO * 0.46;
	ROUGHNESS = 0.9;
}
