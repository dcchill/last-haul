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

#include "res://shaders/psx.gdshaderinc"
#ifdef LH_DISTANCE_FADE
#include "res://shaders/distance_fade.gdshaderinc"
#endif
#include "res://shaders/plant_motion.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform sampler2D detail : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float detail_scale = 0.5;   // repeats per metre
uniform float detail_mix : hint_range(0.0, 1.0) = 1.0;
uniform bool world_space = true;    // false: object space (moving or instanced props)
uniform bool slope_blend = false;
uniform sampler2D rock_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 rock_tint : source_color = vec4(0.43, 0.41, 0.38, 1.0);
uniform float rock_detail_scale = 0.19;
uniform float rock_start_degrees : hint_range(0.0, 89.0) = 34.0;
uniform float rock_full_degrees : hint_range(1.0, 90.0) = 53.0;
uniform sampler2D grime_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grime : hint_range(0.0, 1.0) = 0.5;
uniform float streaks : hint_range(0.0, 1.0) = 0.5;
uniform float foot : hint_range(0.0, 1.0) = 0.5;  // darkening near the ground
uniform float roughness_v : hint_range(0.0, 1.0) = 0.9;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.3;
// Negative mip bias keeps photo detail crisp at mid-range (period crunch, not mush).
uniform float mip_bias = -0.6;
// False on architecture, which must not wobble (Mats.still).
uniform bool snap = true;

varying vec3 tp_pos;
// tp_pos and 1, scaled by view depth: dividing them undoes perspective correction (affine).
varying vec4 tp_affine;
varying vec3 tp_n;
varying vec3 w_pos;
varying vec3 w_n;

void vertex() {
#ifdef LH_DISTANCE_FADE
	fade_shown = fade_amount(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, PROJECTION_MATRIX, IN_SHADOW_PASS);
	VERTEX = fade_shape(VERTEX, fade_shown);
#endif
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tp_pos = world_space ? w_pos : VERTEX;
	tp_n = world_space ? w_n : NORMAL;
	if (plant_height > 0.0) {
		VERTEX = bend_ground_plant(VERTEX, MODEL_MATRIX, TIME);
	}
	if (snap && !IN_SHADOW_PASS) {
		VERTEX = psx_snap(VERTEX, MODELVIEW_MATRIX, PROJECTION_MATRIX, vec2(8.0, 25.0), 0.0);
	}
	tp_affine = vec4(tp_pos, 1.0) * -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
#ifdef LH_DISTANCE_FADE
	VERTEX = fade_collapse(VERTEX, fade_shown);
#endif
}

// Samples on the PSX texel grid, with the gradients of the unsnapped position so mip
// selection does not break at texel edges.
vec3 texel(sampler2D t, vec2 uv) {
	float bias = exp2(mip_bias);
	vec2 q = psx_precision_uv > 0.0 ? (floor(uv * psx_precision_uv) + 0.5) / psx_precision_uv : uv;
	return textureGrad(t, q, dFdx(uv) * bias, dFdy(uv) * bias).rgb;
}

vec3 triplanar_weights(vec3 n) {
	vec3 b = pow(abs(n), vec3(4.0));
	return b / max(b.x + b.y + b.z, 1e-4);
}

vec3 tri(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 b = triplanar_weights(n);
	// Image up = world up on walls, so brick courses and streaks run the right way.
	vec3 x = texel(t, vec2(p.z, -p.y) * s);
	vec3 y = texel(t, p.xz * s);
	vec3 z = texel(t, vec2(p.x, -p.y) * s);
	return x * b.x + y * b.y + z * b.z;
}

vec3 rock_patch(vec2 uv, vec2 dx, vec2 dy, float seed) {
	float angle = seed * 2.39996;
	float c = cos(angle);
	float s = sin(angle);
	float scale = mix(0.85, 1.35, fract(seed * 0.618034));
	mat2 transform = mat2(vec2(c, s), vec2(-s, c)) * scale;
	vec2 offset = fract(seed * vec2(0.754878, 0.569840));
	return textureGrad(rock_detail, transform * uv + offset, transform * dx, transform * dy).rgb;
}

vec3 rock_texel(vec2 uv, float variation) {
	// Derivatives exclude the patch index so rotation changes do not blur the mip.
	vec2 dx = dFdx(uv) * 0.73;
	vec2 dy = dFdy(uv) * 0.73;
	float patch = floor(variation);
	float blend = smoothstep(0.15, 0.85, fract(variation));
	return mix(rock_patch(uv, dx, dy, patch), rock_patch(uv, dx, dy, patch + 1.0), blend);
}

vec3 rock_triplanar(vec3 p, vec3 n, float variation) {
	vec3 b = triplanar_weights(n);
	vec3 x = rock_texel(vec2(p.z, -p.y) * rock_detail_scale, variation);
	vec3 y = rock_texel(p.xz * rock_detail_scale, variation + 19.0);
	vec3 z = rock_texel(vec2(p.x, -p.y) * rock_detail_scale, variation + 37.0);
	return x * b.x + y * b.y + z * b.z;
}

void fragment() {
#ifdef LH_DISTANCE_FADE
	if (fade_hides(FRAGCOORD.xy, fade_shown)) {
		discard;
	}
#endif
	// Affine warp on props only: walls and floors are single quads many metres long,
	// where it would tear the texture apart.
	vec3 pos = tp_pos;
	if (!world_space && tp_affine.w > 0.01) {
		pos = mix(tp_pos, tp_affine.xyz / tp_affine.w, psx_affine_strength);
	}
	vec3 d = tri(detail, pos, tp_n, detail_scale) * 2.0;
	vec3 col = tint.rgb * mix(vec3(1.0), d, detail_mix);

	// Large blotches of dirt and damp: the grime mask at ~9 m scale.
	float blot = tri(grime_tex, tp_pos, tp_n, 0.11).r;
	if (slope_blend) {
		float up = normalize(w_n).y;
		float start = cos(radians(rock_start_degrees));
		float full = cos(radians(max(rock_full_degrees, rock_start_degrees + 1.0)));
		float rock = 1.0 - smoothstep(full, start, up);
		vec3 stone = rock_triplanar(tp_pos, tp_n, blot * 8.0);
		stone = rock_tint.rgb * max(vec3(0.0), 1.0 + (stone - 0.5) * 2.7);
		col = mix(col, stone, rock);
	}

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

	ALBEDO = gi_albedo(col * g * COLOR.rgb, PROJECTION_MATRIX);
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
	SPECULAR = specular_v;
}
