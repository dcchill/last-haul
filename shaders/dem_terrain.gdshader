// Ground for survey-data terrain (DemTerrain). Vertex colour red is the forest cover:
// leaf litter underfoot, a mottled canopy tone at distances where trees aren't drawn.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D ground_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 meadow : source_color = vec4(0.30, 0.33, 0.20, 1.0);
uniform vec4 litter : source_color = vec4(0.26, 0.22, 0.15, 1.0);
uniform vec4 canopy : source_color = vec4(0.12, 0.17, 0.11, 1.0);
uniform vec4 rock : source_color = vec4(0.40, 0.38, 0.35, 1.0);

varying vec3 w_pos;
varying vec3 w_n;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_n = NORMAL;
}

void fragment() {
	vec3 n = normalize(w_n);
	float dist = length(w_pos - CAMERA_POSITION_WORLD);
	float detail = texture(ground_tex, w_pos.xz * 0.15).r * 2.0;
	float patch = noise(w_pos.xz * 0.021) * 0.6 + noise(w_pos.xz * 0.097) * 0.4;
	float forest = COLOR.r;

	vec3 near_col = mix(meadow.rgb, litter.rgb, forest);
	vec3 far_col = mix(meadow.rgb, canopy.rgb * (0.55 + patch * 0.9), forest);
	vec3 col = mix(near_col * mix(1.0, detail, 0.85), far_col, smoothstep(250.0, 480.0, dist));
	col *= 0.82 + noise(w_pos.xz * 0.006) * 0.36;

	float cliff = smoothstep(0.62, 0.74, 1.0 - n.y + patch * 0.12);
	vec3 side = pow(abs(n), vec3(4.0));
	float stone = mix(texture(rock_tex, w_pos.zy * 0.12).r, texture(rock_tex, w_pos.xy * 0.12).r,
		side.z / max(side.x + side.z, 0.001)) * 2.0;
	col = mix(col, rock.rgb * mix(1.0, stone, 0.8), cliff);

	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
