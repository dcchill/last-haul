// World and prop surface material (Art Direction Bible: texture-led, weathered,
// simplified response). Mats builds one ShaderMaterial per material key.
//
// albedo = tint * photo detail * grime, where:
//   detail  - triplanar CC0 photo map, normalised to mid-grey (so *2 keeps the tint)
//   grime   - a large-scale blotch mask, darkening at the foot of walls,
//             and vertical water streaks on near-vertical faces
// MeshKit meshes have no UVs and are often single quads per wall, so grime is
// computed per pixel in space rather than painted into vertex colours. Vertex
// colours, when a mesh has them, still multiply in.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform sampler2D detail : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float detail_scale = 0.5;   // repeats per metre
uniform float detail_mix : hint_range(0.0, 1.0) = 1.0;
uniform bool world_space = true;    // false: object space (moving or instanced props)
uniform sampler2D grime_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grime : hint_range(0.0, 1.0) = 0.5;
uniform float streaks : hint_range(0.0, 1.0) = 0.5;
uniform float foot : hint_range(0.0, 1.0) = 0.5;  // darkening near the ground
uniform float roughness_v : hint_range(0.0, 1.0) = 0.9;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.3;
// Negative mip bias keeps photo detail crisp at mid-range (period crunch, not mush).
uniform float mip_bias = -0.6;

varying vec3 tp_pos;
varying vec3 tp_n;
varying vec3 w_pos;
varying vec3 w_n;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tp_pos = world_space ? w_pos : VERTEX;
	tp_n = world_space ? w_n : NORMAL;
}

vec3 tri(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 b = pow(abs(n), vec3(4.0));
	b /= max(b.x + b.y + b.z, 1e-4);
	// Image up = world up on walls, so brick courses and streaks run the right way.
	vec3 x = texture(t, vec2(p.z, -p.y) * s, mip_bias).rgb;
	vec3 y = texture(t, p.xz * s, mip_bias).rgb;
	vec3 z = texture(t, vec2(p.x, -p.y) * s, mip_bias).rgb;
	return x * b.x + y * b.y + z * b.z;
}

void fragment() {
	vec3 d = tri(detail, tp_pos, tp_n, detail_scale) * 2.0;
	vec3 col = tint.rgb * mix(vec3(1.0), d, detail_mix);

	// Large blotches of dirt and damp: the grime mask at ~9 m scale.
	float blot = tri(grime_tex, tp_pos, tp_n, 0.11).r;
	float g = mix(1.0, 0.62 + 0.38 * blot, grime);

	// Water streaks run down vertical faces; a stretched lookup of the same mask.
	float vert = 1.0 - abs(tp_n.y);
	vec3 side = normalize(vec3(-tp_n.z, 0.0, tp_n.x) + vec3(1e-4));
	float u = dot(tp_pos, side);
	float s = texture(grime_tex, vec2(u * 0.7, tp_pos.y * 0.05)).r;
	g *= mix(1.0, 0.72 + 0.28 * smoothstep(0.15, 0.7, s), streaks * vert);

	// Dirt and damp gather at the foot of exterior walls.
	float h = clamp(w_pos.y / 0.7, 0.0, 1.0);
	g *= mix(1.0, 0.7 + 0.3 * h, foot * vert);

	ALBEDO = col * g * COLOR.rgb;
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
	SPECULAR = specular_v;
}
