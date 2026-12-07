// Glass family of the PBR library: a tinted, smooth pane whose dirt, dust and scratches
// come from the shared wear mask. Alpha blended, so keep panes few and flat.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(0.6, 0.68, 0.68, 0.18);
uniform float roughness_v : hint_range(0.0, 1.0) = 0.05;
uniform sampler2D wear_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float grime : hint_range(0.0, 1.0) = 0.0;
uniform float dust : hint_range(0.0, 1.0) = 0.0;
uniform float streaks : hint_range(0.0, 1.0) = 0.0;
uniform float chips : hint_range(0.0, 1.0) = 0.0;
uniform float rust_stain : hint_range(0.0, 1.0) = 0.0;

varying vec3 w_pos;
varying vec3 w_n;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 side = normalize(vec3(-w_n.z, 0.0, w_n.x) + vec3(1e-4));
	vec2 uv = vec2(dot(w_pos, side), -w_pos.y);
	if (abs(w_n.y) > 0.7) {
		uv = w_pos.xz;
	}
	vec3 fine = texture(wear_tex, uv * 0.9).rgb;
	vec3 broad = texture(wear_tex, uv * 0.31 + vec2(0.37, 0.71)).rgb;
	float dirt = (1.0 - smoothstep(0.2, 0.85, broad.b * 0.6 + fine.b * 0.4)) * grime;
	float run = (1.0 - smoothstep(0.2, 0.6, texture(wear_tex, uv * vec2(0.9, 0.09)).b)) * streaks;
	// Read coarser and widened by the pixel footprint, so scratches fade instead of crawling.
	float mark = texture(wear_tex, uv * 1.7, 1.0).r;
	float soft = fwidth(mark);
	float scratch = smoothstep(0.12 - soft, 0.6 + soft, mark) * (1.0 - smoothstep(0.2, 0.55, broad.b)) * chips * 0.6;
	float stain = (1.0 - smoothstep(0.1, 0.45, texture(wear_tex, uv * vec2(1.5, 0.07) + vec2(0.43, 0.2)).b)) * rust_stain;
	float film = clamp(dirt * 0.75 + run * 0.5 + dust * 0.35 * (1.0 - broad.b * 0.5), 0.0, 1.0);
	vec3 col = mix(tint.rgb, vec3(0.17, 0.15, 0.11), film);
	col = mix(col, vec3(0.75, 0.78, 0.78), scratch);
	col = mix(col, vec3(0.25, 0.1, 0.03), stain);
	ALBEDO = col;
	ROUGHNESS = clamp(roughness_v + film * 0.7 + scratch * 0.4 + stain * 0.5, 0.02, 1.0);
	SPECULAR = 0.5;
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	ALPHA = clamp(tint.a + fresnel * 0.35 + film * 0.55 + scratch * 0.5 + stain * 0.4, 0.0, 0.95);
}
