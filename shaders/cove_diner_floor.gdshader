shader_type spatial;

// A twelve-tile repeat for the embossed finish. The non-repeating mask
// follows the kitchen, seat mounts and the public route from the mat.
uniform sampler2D tile : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform sampler2D use_marks : filter_linear_mipmap, repeat_disable;
varying vec2 floor_m;

void vertex() {
	floor_m = VERTEX.xz;
}

void fragment() {
	vec2 st = floor_m / (12.0 * 0.3048);
	vec3 marks = texture(use_marks, floor_m / vec2(11.0, 10.0) + 0.5).rgb;
	vec2 finish = texture(arm, st).rg;
	vec3 base = texture(tile, st).rgb;
	ALBEDO = mix(base, vec3(0.089, 0.059, 0.037), marks.b * 0.62) * (1.0 - marks.r * 0.43);
	AO = finish.r * (1.0 - marks.r * 0.7);
	AO_LIGHT_AFFECT = 0.54;
	ROUGHNESS = clamp(finish.g + 0.17 * marks.r - 0.18 * marks.g + 0.26 * marks.b, 0.29, 0.99);
	NORMAL_MAP = texture(relief, st).rgb;
	NORMAL_MAP_DEPTH = 0.66;
}
