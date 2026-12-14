// Enhanced Stylized Realism surface (Documentation/ArtDirection/MATERIAL_STANDARDS.md).
// One tiling PBR set per family (albedo as detail normalised to mid-grey and read as
// data, so *2 keeps the tint; OpenGL normal; ORM),
// tinted per colour, with the variants (aged, dirty, damaged, weathered, rusted) made
// from parameters over shared wear masks. PbrLib builds the materials from
// data/pbr_materials.json; don't set these by hand in scenes.
//
// projection: 0 world triplanar (architecture), 1 object triplanar (props without UVs),
// 2 mesh UVs where one UV unit is one metre (Blender assets from tools/kit).
// Vertex colours multiply the albedo.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/psx.gdshaderinc"
#ifdef LH_DISTANCE_FADE
#include "res://shaders/distance_fade.gdshaderinc"
#endif

group_uniforms surface;
uniform int projection = 0;
uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform sampler2D albedo_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float repeats = 0.5;          // texture repeats per metre
uniform float normal_depth : hint_range(0.0, 2.0) = 1.0;
uniform float roughness_add : hint_range(-0.5, 0.5) = 0.0;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.5;
uniform float ao_light : hint_range(0.0, 1.0) = 0.4;
uniform float upright : hint_range(0.0, 1.0) = 0.0; // 1 stands the image's grain upright on walls

group_uniforms wear;
uniform sampler2D wear_tex : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float value_mul : hint_range(0.3, 1.5) = 1.0;
uniform float dust : hint_range(0.0, 1.0) = 0.0;
uniform float grime : hint_range(0.0, 1.0) = 0.0;
uniform float foot : hint_range(0.0, 1.0) = 0.0;
uniform float streaks : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float chips : hint_range(0.0, 1.0) = 0.0;
uniform vec4 substrate : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float substrate_roughness : hint_range(0.0, 1.0) = 0.5;
uniform float substrate_metallic : hint_range(0.0, 1.0) = 1.0;
uniform float rust : hint_range(0.0, 1.0) = 0.0;
uniform float rust_stain : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D rust_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// Mould and bio-residue: grows from the floor line and seeps, with a wet rim.
uniform float contam : hint_range(0.0, 1.0) = 0.0;
// Living tissue: wet in folds, drier on what is exposed.
uniform float wet : hint_range(0.0, 1.0) = 0.0;

// Height of the floor the surface stands on, for the dirt line at its foot.
instance uniform float floor_y = 0.0;

varying vec3 tp_pos;
varying vec3 tp_n;
varying vec3 w_pos;
varying vec3 w_n;
varying mat3 tp_to_world;

void vertex() {
#ifdef LH_DISTANCE_FADE
	fade_shown = fade_amount(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, PROJECTION_MATRIX, IN_SHADOW_PASS);
	VERTEX = fade_shape(VERTEX, fade_shown);
#endif
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (projection == 1) {
		tp_pos = VERTEX;
		tp_n = NORMAL;
		tp_to_world = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	} else {
		tp_pos = w_pos;
		tp_n = w_n;
		tp_to_world = mat3(1.0);
	}
#ifdef LH_DISTANCE_FADE
	VERTEX = fade_collapse(VERTEX, fade_shown);
#endif
}

vec3 weights(vec3 n) {
	vec3 b = pow(abs(n), vec3(6.0));
	return b / max(b.x + b.y + b.z, 1e-4);
}

// Image up is world up on walls.
vec2 uv_x(vec3 p) { return upright > 0.5 ? vec2(-p.y, p.z) : vec2(p.z, -p.y); }
vec2 uv_y(vec3 p) { return p.xz; }
vec2 uv_z(vec3 p) { return upright > 0.5 ? vec2(-p.y, p.x) : vec2(p.x, -p.y); }

// A macro, not a function: Godot won't pass samplers with different hints to one.
#define SAMPLE3(t, p, b, uv, s) (projection == 2 ? texture(t, (uv) * (s)).rgb : 	texture(t, uv_x(p) * (s)).rgb * (b).x + texture(t, uv_y(p) * (s)).rgb * (b).y + texture(t, uv_z(p) * (s)).rgb * (b).z)

// SAMPLE3 read `bias` mip levels coarser, for masks that are thresholded or drive gloss:
// thresholding texel-sized noise speckles and crawls.
#define SOFT3(t, p, b, uv, s, bias) (projection == 2 ? texture(t, (uv) * (s), bias).rgb : 	texture(t, uv_x(p) * (s), bias).rgb * (b).x + texture(t, uv_y(p) * (s), bias).rgb * (b).y + texture(t, uv_z(p) * (s), bias).rgb * (b).z)

vec3 tangent_normal(vec2 rg) {
	vec2 xy = rg * 2.0 - 1.0;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

// Perturbation of the surface normal from the three planar samples, in projection space.
// Each plane's tangent axes follow its uv axes above (normal maps are +Y up).
vec3 tri_bump(sampler2D t, vec3 p, vec3 b, float s) {
	vec3 x = tangent_normal(texture(t, uv_x(p) * s).rg);
	vec3 y = tangent_normal(texture(t, uv_y(p) * s).rg);
	vec3 z = tangent_normal(texture(t, uv_z(p) * s).rg);
	vec3 on_x = upright > 0.5 ? vec3(0.0, -x.x, -x.y) : vec3(0.0, x.y, x.x);
	vec3 on_z = upright > 0.5 ? vec3(-z.y, -z.x, 0.0) : vec3(z.x, z.y, 0.0);
	return on_x * b.x + vec3(y.x, 0.0, -y.y) * b.y + on_z * b.z;
}

void fragment() {
#ifdef LH_DISTANCE_FADE
	if (fade_hides(FRAGCOORD.xy, fade_shown)) {
		discard;
	}
#endif
	vec3 b = weights(tp_n);
	vec3 base = SAMPLE3(albedo_tex, tp_pos, b, UV, repeats);
	vec3 orm = SAMPLE3(orm_tex, tp_pos, b, UV, repeats);
	vec3 col = tint.rgb * base * 2.0;
	float rough = orm.g + roughness_add;
	float metal = metallic_v * orm.b;
	float ao = orm.r;
	float flatten = 0.0;

	vec3 gn = normalize(w_n);
	float vert = 1.0 - smoothstep(0.35, 0.8, abs(gn.y));
	float up = smoothstep(0.7, 0.95, gn.y);
	bool worn = max(max(max(dust, grime), max(streaks, fade)), max(max(chips, rust), max(rust_stain, max(foot, contam)))) > 0.0;
	float rust_k = 0.0;

	col = mix(col, vec3(dot(col, vec3(0.2126, 0.7152, 0.0722))), desaturate) * value_mul;

	if (wet > 0.0) {
		float fold = 1.0 - smoothstep(0.3, 0.7, SOFT3(wear_tex, tp_pos + vec3(2.1, 0.4, 3.3), b, UV + vec2(0.19, 0.53), 1.9, 1.5).b);
		rough = mix(rough, mix(0.72, 0.34, fold), wet);
		col *= mix(1.0, mix(1.08, 0.78, fold), wet);
	}

	if (worn) {
		// Fine and broad lookups of the wear mask. B is the grime blotch (white = clean).
		vec3 fine = SAMPLE3(wear_tex, tp_pos, b, UV, 0.9);
		vec3 broad = SAMPLE3(wear_tex, tp_pos + vec3(3.7, 1.9, 5.3), b, UV + vec2(0.37, 0.71), 0.23);
		vec3 side = normalize(vec3(-gn.z, 0.0, gn.x) + vec3(1e-4));
		vec2 run = vec2(dot(w_pos, side) * 0.55, w_pos.y * 0.09);
		float run_mask = texture(wear_tex, run).b;

		// Fade: sunlight bleaches tops and south faces.
		float sun = clamp(max(gn.y, 0.0) + max(gn.z, 0.0) * 0.6, 0.0, 1.0);
		col = mix(col, vec3(dot(col, vec3(0.333))) * 1.25 + 0.03, fade * (0.35 + 0.65 * sun) * (0.5 + 0.5 * broad.b));

		// Grime: blotches, cavities and the floor line darken and dull the surface.
		float blotch = 1.0 - smoothstep(0.25, 0.8, broad.b * 0.65 + fine.b * 0.35);
		float floor_line = (1.0 - smoothstep(0.02, 0.55, w_pos.y - floor_y + (fine.b - 0.5) * 0.25)) * vert;
		float dirt = clamp(blotch * grime + floor_line * foot + (1.0 - ao) * grime, 0.0, 1.0);
		col *= mix(vec3(1.0), vec3(0.42, 0.36, 0.28), dirt * 0.85);
		rough = mix(rough, 0.88, dirt * 0.7);
		metal *= 1.0 - dirt * 0.6;

		// Water streaks on upright faces.
		float streak = (1.0 - smoothstep(0.2, 0.62, run_mask)) * vert * streaks;
		col *= mix(vec3(1.0), vec3(0.55, 0.5, 0.43), streak * 0.65);
		rough = mix(rough, 0.82, streak * 0.5);

		// Chips and scratches reveal what is under the finish.
		// Where wear happens at all (broad), then its shape: fine scratches and larger knocks.
		vec3 scuff = SAMPLE3(wear_tex, tp_pos + vec3(1.3, 4.1, 2.2), b, UV + vec2(0.61, 0.17), 1.7);
		float zone = 1.0 - smoothstep(chips * 0.6 - 0.15, chips * 0.6 + 0.1, broad.b);
		// Edges widen with the pixel footprint, so patches fade at a distance instead of crawling.
		float cw = fwidth(scuff.r) + fwidth(fine.r);
		float chip = max(smoothstep(0.12 - cw, 0.5 + cw, scuff.r), smoothstep(0.45 - cw, 0.8 + cw, fine.r)) * zone * step(0.001, chips);
		col = mix(col, substrate.rgb * (0.8 + 0.4 * base.r), chip);
		rough = mix(rough, substrate_roughness, chip);
		metal = mix(metal, substrate_metallic, chip);
		flatten = chip * 0.5;

		// Rust: patches grow with `rust`; runs of rust colour grow below them with `rust_stain`.
		float edge = 1.0 - rust * 0.9;
		float patchy = fine.g * 0.7 + broad.g * 0.7;
		rust_k = smoothstep(edge - 0.06, edge + 0.06, patchy) * step(0.001, rust);
		float halo = smoothstep(edge - 0.45, edge, patchy) * step(0.001, rust) * (1.0 - rust_k);
		float drip = (1.0 - smoothstep(0.15, 0.45, texture(wear_tex, run * vec2(1.7, 0.8) + vec2(0.43, 0.2)).b)) * mix(0.35, 1.0, vert) * rust_stain;
		float stain = clamp(halo * 0.7 + drip * smoothstep(0.35, 0.8, 1.0 - broad.b * 0.7), 0.0, 1.0);
		col = mix(col, col * vec3(0.86, 0.52, 0.28) + vec3(0.025, 0.008, 0.0), stain);
		rough = mix(rough, 0.8, stain * 0.7);
		metal *= 1.0 - stain * 0.7;
		if (rust_k > 0.0) {
			vec3 rc = SAMPLE3(rust_albedo, tp_pos, b, UV, 0.8);
			vec3 ro = SAMPLE3(rust_orm, tp_pos, b, UV, 0.8);
			col = mix(col, rc * 0.85, rust_k);
			rough = mix(rough, ro.g, rust_k);
			metal *= 1.0 - rust_k;
			ao = mix(ao, ro.r, rust_k);
		}

		// Contamination: a dry, dark crust inside a wet, darkened rim.
		if (contam > 0.0) {
			vec3 growth = SOFT3(wear_tex, tp_pos + vec3(5.1, 2.3, 0.7), b, UV + vec2(0.13, 0.29), 0.45, 2.0);
			vec3 grain = SOFT3(wear_tex, tp_pos, b, UV, 0.9, 3.0);
			float low = (1.0 - smoothstep(0.0, 1.3, w_pos.y - floor_y)) * vert;
			float field = (1.0 - growth.b) * 0.55 + (1.0 - grain.b) * 0.15 + low * 0.5;
			float lim = 1.0 - contam * 0.42;
			float fw = fwidth(field);
			float core = smoothstep(lim - 0.07 - fw, lim + 0.2 + fw, field);
			float rim = smoothstep(lim - 0.2 - fw, lim + fw, field) * (1.0 - core);
			col *= mix(vec3(1.0), vec3(0.55, 0.6, 0.42), rim);
			rough = mix(rough, 0.34, rim * 0.85);
			col = mix(col, vec3(0.036, 0.05, 0.02) * (0.7 + 1.1 * grain.r), core * 0.88);
			rough = mix(rough, 0.93, core);
			metal *= 1.0 - max(core, rim * 0.5);
			flatten = max(flatten, rim * 0.6);
		}

		// Dust settles on whatever faces up.
		float settled = up * dust * (0.45 + 0.55 * (1.0 - broad.b * 0.6));
		col = mix(col, vec3(0.19, 0.165, 0.13), settled * 0.8);
		rough = mix(rough, 0.95, settled);
		metal *= 1.0 - settled;
		flatten = max(flatten, settled * 0.5);
	}

	float depth = normal_depth * (1.0 - flatten);
	if (projection == 2) {
		vec2 rg = texture(normal_tex, UV * repeats).rg;
		if (rust_k > 0.0) {
			rg = mix(rg, texture(rust_normal, UV * 0.8).rg, rust_k);
		}
		NORMAL_MAP = vec3(rg, 1.0);
		NORMAL_MAP_DEPTH = depth;
	} else {
		vec3 bump = tri_bump(normal_tex, tp_pos, b, repeats) * depth;
		if (rust_k > 0.0) {
			bump = mix(bump, tri_bump(rust_normal, tp_pos, b, 0.8), rust_k);
		}
		vec3 world = normalize(gn + tp_to_world * bump);
		NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? world : -world, 0.0)).xyz);
	}

	ALBEDO = gi_albedo(col * COLOR.rgb, PROJECTION_MATRIX);
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = clamp(metal, 0.0, 1.0);
	SPECULAR = specular_v;
	AO = ao;
	AO_LIGHT_AFFECT = ao_light;
}
