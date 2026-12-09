uniform bool dkrp_enabled = false;
uniform sampler2D dkrp_mask : filter_nearest, repeat_disable;
uniform sampler2D dkrp_blue_noise : filter_nearest, repeat_enable;
uniform int dkrp_pattern = 3;
uniform float dkrp_pattern_scale = 1.0;
uniform float dkrp_intensity = 0.12;
uniform float dkrp_strength = 1.0;
uniform float dkrp_quantization = 0.18;
uniform float dkrp_shadow = 0.16;
uniform float dkrp_highlight = 0.88;

vec3 dkrp_display(vec3 color, vec2 uv, vec2 fragcoord) {
	float exposure_mask = texture(dkrp_mask, uv).r;
	if (exposure_mask < 0.01) {
		return color;
	}
	vec2 px = floor(fragcoord / dkrp_pattern_scale);
	float ordered = bayer4(px);
	if (dkrp_pattern != 0) {
		ordered = (floor(ordered * 16.0) * 4.0 + floor(bayer4(floor(px / 4.0)) * 4.0) + 0.5) / 64.0;
	}
	float noise = texture(dkrp_blue_noise, (px + 0.5) / 64.0).r;
	float threshold = dkrp_pattern < 2 ? ordered : (dkrp_pattern == 2 ? noise : mix(ordered, noise, 0.65));
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
	float midtone = smoothstep(dkrp_shadow, dkrp_shadow + 0.15, luma)
		* (1.0 - smoothstep(dkrp_highlight - 0.15, dkrp_highlight, luma));
	float levels = mix(80.0, 18.0, dkrp_quantization);
	float rounded = floor(luma * levels + 0.5) / levels;
	float ordered_luma = floor(luma * levels + threshold) / levels;
	float delta = (rounded - luma) * dkrp_quantization + (ordered_luma - rounded) * dkrp_intensity;
	return color + delta * midtone * exposure_mask * dkrp_strength;
}
