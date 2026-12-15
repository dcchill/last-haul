// The retired sedan receives road spray along the sills and wheel returns.
// Local coordinates keep the wear in place when it rotates or gets instanced.
shader_type spatial;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pitting : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D damage : filter_linear_mipmap_anisotropic;
varying vec3 shell;

void vertex() {
	shell = VERTEX;
}
void fragment() {
	float arch = length(vec2(abs(shell.z) - 1.35, shell.y - 0.32));
	float rim = (1.0 - smoothstep(0.39, 0.52, arch)) * smoothstep(0.58, 0.73, abs(shell.x));
	float zone = max(rim, 1.0 - smoothstep(0.28, 0.63, shell.y));
	float chipped = texture(damage, UV * 0.68).r;
	float worn = smoothstep(0.37, 0.72, zone * 0.48 + 0.48 * chipped);
	vec3 paint_orm = texture(orm, UV).rgb;
	ALBEDO = mix(texture(paint, UV).rgb * vec3(0.35, 0.065, 0.042), texture(oxide, UV).rgb * 0.67, worn);
	NORMAL_MAP = mix(texture(relief, UV).rgb, texture(pitting, UV).rgb, worn);
	NORMAL_MAP_DEPTH = 0.57;
	ROUGHNESS = mix(paint_orm.g, 0.91, worn);
	AO = paint_orm.r;
}
