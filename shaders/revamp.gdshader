shader_type spatial;
// Baked revamp assets: albedo, OpenGL normal and packed ORM on UV, plus a tiling micro-detail
// layer on UV2 that fades in close, so large props stay crisp at arm's length.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D emission_map : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float emission_energy = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D micro_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D micro_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float micro_strength : hint_range(0.0, 2.0) = 0.0;
uniform float micro_range = 7.0;
uniform float ao_light : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec4 base = texture(albedo_map, UV);
	vec3 orm = texture(orm_map, UV).rgb;
	vec3 n = texture(normal_map, UV).rgb;
	n.xy = n.xy * 2.0 - 1.0;
	vec3 albedo = base.rgb * tint.rgb;
	float rough = orm.g;
	float near = micro_strength * (1.0 - smoothstep(micro_range * 0.35, micro_range, -VERTEX.z));
	if (near > 0.01) {
		vec3 m = texture(micro_albedo, UV2).rgb;
		// The detail maps sit a little under white; lift them back to neutral.
		albedo *= mix(vec3(1.0), m * 1.075, near);
		vec2 mn = texture(micro_normal, UV2).rg * 2.0 - 1.0;
		n.xy += mn * near;
		rough = clamp(rough + (0.93 - m.r) * near * 0.7, 0.05, 1.0);
	}
	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = orm.b;
	SPECULAR = 0.5;
	AO = orm.r;
	AO_LIGHT_AFFECT = ao_light;
	NORMAL_MAP = vec3(n.xy * 0.5 + 0.5, 1.0);
	EMISSION = texture(emission_map, UV).rgb * emission_energy;
}
