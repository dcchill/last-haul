shader_type spatial;
render_mode unshaded, cull_disabled;

// Editor review only. Visualize the inputs to the production material before
// its procedural wear and lighting. Data samplers remain linear.
uniform sampler2D color_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D ao_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D specular_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 base_color : source_color = vec4(1.0);
uniform float metallic_factor = 0.0;
uniform float roughness_factor = 1.0;
uniform float specular_factor = 0.5;
uniform int metal_channel = 2;
uniform int rough_channel = 1;
uniform int ao_channel = 0;
uniform bool mapped_specular = false;
uniform bool vertex_color = false;
uniform vec4 response_profile = vec4(0.0);
uniform float mip_level = -1.0;
uniform int channel = 0;

vec4 sample_map(sampler2D map, vec2 uv) {
	return mip_level < 0.0 ? texture(map, uv) : textureLod(map, uv, mip_level);
}

float scalar(vec4 value, int component) {
	return component == 4 ? dot(value.rgb, vec3(0.299, 0.587, 0.114)) : value[component];
}

void fragment() {
	vec3 color = sample_map(color_map, UV).rgb * base_color.rgb;
	if (vertex_color) { color *= COLOR.rgb; }
	float metal = mix(metallic_factor * scalar(sample_map(metal_map, UV), metal_channel), response_profile.x, response_profile.z);
	float rough = mix(roughness_factor * scalar(sample_map(rough_map, UV), rough_channel), response_profile.y, response_profile.z);
	float ao = scalar(sample_map(ao_map, UV), ao_channel);
	vec2 xy = sample_map(normal_map, UV).rg * 2.0 - 1.0;
	vec3 normal = vec3(xy, sqrt(max(0.0, 1.0 - dot(xy, xy)))) * 0.5 + 0.5;
	float specular = mapped_specular ? sample_map(specular_map, UV).r : specular_factor;
	if (channel == 1) { ALBEDO = vec3(metal); }
	else if (channel == 2) { ALBEDO = vec3(rough); }
	else if (channel == 3) { ALBEDO = vec3(ao); }
	else if (channel == 4) { ALBEDO = normal; }
	else if (channel == 5) { ALBEDO = mix(vec3(0.16 * specular * specular), color, metal); }
	else { ALBEDO = color; }
}
