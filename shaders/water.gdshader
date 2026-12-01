// Murky standing and river water: a dark, silted surface with slow ripples. Seen from
// both sides, so the surface still reads from below while swimming.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(0.1, 0.13, 0.11, 0.86);
uniform sampler2D ripple_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float ripple_scale = 0.16;  // repeats per metre
uniform float ripple_strength = 0.5;
uniform vec2 flow = vec2(0.025, 0.012);

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float height(vec2 p) {
	return texture(ripple_tex, p * ripple_scale + flow * TIME).r
		+ texture(ripple_tex, p.yx * ripple_scale * 1.7 - flow * TIME * 1.3).r;
}

void fragment() {
	float e = 0.12;
	float h = height(w_pos.xz);
	vec3 n = normalize(vec3((h - height(w_pos.xz + vec2(e, 0.0))) * ripple_strength, 1.0,
		(h - height(w_pos.xz + vec2(0.0, e))) * ripple_strength));
	if (!FRONT_FACING) {
		n = -n;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = tint.rgb * (0.7 + 0.3 * h);
	// Clearer looking straight down, nearly opaque at a grazing angle.
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALPHA = mix(0.97, tint.a * 0.8, facing);
	ROUGHNESS = 0.12;
	SPECULAR = 0.35;
}
