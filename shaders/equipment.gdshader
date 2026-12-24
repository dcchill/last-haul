shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/loot_wear.gdshaderinc"
uniform bool command_shell = false;

uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D paint : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform float depth = 0.0;
uniform float rough;
uniform float metal;
uniform bool wood;
uniform bool palette;
uniform bool hd_ak = false;
uniform bool use_color;
uniform vec4 response_profile = vec4(0.0, 0.0, 0.0, 0.5);
uniform float toe = 0.0;
uniform bool has_occlusion = false;
// The original SLR spec/gloss sheets have no AO. Their packed response uses
// red for Godot's dielectric specular amount, green/blue for roughness/metal.
uniform bool source_spec_gloss = false;
uniform bool clear_lens = false;
uniform bool tube_enamel = false;
uniform vec4 coat : source_color = vec4(0.0);
uniform sampler2D pattern : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
instance uniform float deposits = 0.0;

varying vec3 local_pos;
varying vec3 local_normal;
// Keep wear in the source mesh's coordinates when a held part shares the receiver origin.
instance uniform vec3 held_mesh_shift = vec3(0.0);


void vertex() {
	local_pos = VERTEX - held_mesh_shift;
	local_normal = NORMAL;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float grain(vec3 p) {
	vec3 i = floor(p);
	vec3 t = smoothstep(vec3(0.0), vec3(1.0), fract(p));
	vec3 x = vec3(1,0,0), y = x.zxy, z = x.yzx;
	return mix(mix(mix(hash(i),hash(i+x),t.x),mix(hash(i+y),hash(i+x+y),t.x),t.y),
		mix(mix(hash(i+z),hash(i+z+x),t.x),mix(hash(i+y+z),hash(i+x+y+z),t.x),t.y),t.z);
}

void fragment() {
	vec3 color = base.rgb * texture(paint, UV).rgb;
	if (use_color) { color *= COLOR.rgb; }
	vec3 response = texture(orm, UV).rgb;
	float metallic = mix(metal * response.b, response_profile.x, response_profile.z);
	float finish = mix(rough * response.g, response_profile.y, response_profile.z);
	// Recover near-black paint without raising white lettering or baking light.
	if (source_spec_gloss) {
		metallic = metal * response.b;
		finish = rough * response.g;
		SPECULAR = response.r;
	} else {
		color += toe * vec3(0.86,0.96,1.04) * (1.0 - smoothstep(0.01,0.10,max(color.r,max(color.g,color.b))));
	}
	AO = has_occlusion && !source_spec_gloss ? mix(1.0, response.r, 0.64) : 1.0;
	if (coat.a > 0.0) {
		// Apply gun paint after decoding the source. Keep bright printed marks.
		float body = 1.0 - smoothstep(0.12,0.55,max(color.r,max(color.g,color.b)));
		vec3 camo = surface_sample(pattern,local_pos*2.5,surface_weights(local_normal)).rgb;
		color = mix(color, coat.rgb * (0.16 + 0.84*color) * camo, body * 0.73);
		metallic *= 1.0 - 0.85*body;
		finish = mix(finish,0.57,0.35*body);
	}
	if (source_spec_gloss) {
		// The source maps already contain handling wear, scratches and labels.
		// Preserve them while keeping the existing per-instance condition control.
		float cavity = clear_lens ? 0.0 : clamp(UV2.y * 2.6, 0.0, 1.0);
		float soot = clear_lens ? 0.0 : deposits * (0.09 + 0.31*cavity);
		ALBEDO = mix(color, vec3(0.009,0.007,0.005), soot);
		METALLIC = metallic * (1.0 - soot);
		ROUGHNESS = clamp(finish + 0.33*soot, 0.0, 1.0);
	} else {
		float timber = wood ? 1.0 : 0.0;
		if (hd_ak) {
			// The optional single-sheet export bakes orange varnish and almost
			// mirror black into one swatch. Use chroma to recover its two finishes.
			float lacquer = smoothstep(0.026,0.087,color.r - color.g);
			timber = lacquer;
			vec3 steel = vec3(dot(color, vec3(0.23,0.61,0.16))) * vec3(0.79,0.94,1.06);
			vec3 stain = color * vec3(0.36,0.58,0.64) + vec3(0.016,0.012,0.009);
			color = mix(steel, stain, lacquer);
			finish = mix(0.39,0.54,lacquer) + 0.09*(response.g - 0.5);
			metallic = mix(0.64,0.0,lacquer);
		}
		if (palette) {
			// Legacy swatches combine warm stained timber and cool dark hardware.
			float warm = smoothstep(0.025, 0.09, color.r - color.b);
			timber = warm;
			metallic = mix(0.46, 0.0, warm);
			finish = mix(0.49, 0.61, warm);
			color = mix(color, vec3(dot(color, vec3(0.3,0.6,0.1))), 0.23);
		}
		float patch = grain(local_pos * 42.0);
		float pixel = max(length(dFdx(local_pos)), length(dFdy(local_pos)));
		float detail = 1.0 - smoothstep(0.0005, 0.003, pixel);
		// Long fibres under varnish, short scuffs in the coating, fine stipple
		// on moulded surfaces. Fade the small scales before they alias in motion.
		float tooth = (grain(local_pos * 940.0 + patch * 1.8) - 0.5) * detail;
		vec3 streaks = local_pos * vec3(52.0, 570.0, 61.0);
		float fibre = grain(streaks + timber * patch * 2.4);
		float line = (1.0 - smoothstep(0.12, 0.32, fibre)) * detail;
		// UV2.x marks exposed edges. Break up the polish along them without
		// letting patina chips and scratches strip paint on flat panels.
		float cavity = command_shell || clear_lens ? 0.0 : clamp(UV2.y * 2.6, 0.0, 1.0);
		float edge = command_shell || clear_lens ? 0.0 : smoothstep(0.23, 0.39, UV2.x);
		edge *= 1.0 - cavity;
		vec4 wear = surface_sample(patina,local_pos*2.16+vec3(.22,.45,.18),surface_weights(local_normal));
		float contact = smoothstep(0.52, 0.81, patch + tooth * 0.14);
		float rub = edge * response_profile.w * contact * (0.22 + 0.50 * wear.a + 0.28 * wear.b);
		if (tube_enamel) {
			// The Rook has no UV paint sheet. Dirt lodges at the strap edges.
			// The outer paint bands get rubbed in transport, leaving the centre intact.
			float x = local_pos.x;
			float rings = min(abs(x + 0.156), min(abs(x - 0.055), abs(x - 0.276)));
			float seam = 1.0 - smoothstep(0.013, 0.038, rings);
			float ends = smoothstep(0.26, 0.39, abs(x - 0.11));
			float abrasion = max(seam * 0.7, ends) * smoothstep(0.28, 0.77, patch);
			float loss = abrasion * smoothstep(0.14, 0.68, 0.8*wear.b + wear.a + line*0.32);
			float fade = smoothstep(0.0, 0.08, local_pos.y) * wear.r;
			color *= 0.80 + 0.26*fade + 0.22*(wear.r-0.5) + 0.13*tooth;
			color *= 1.0 - 0.48*seam*(0.35 + wear.g) - 0.22*wear.g;
			color = mix(color, vec3(0.075,0.072,0.062), loss);
			finish += 0.12*wear.g - 0.14*loss;
			metallic = mix(metallic, 0.72, loss);
		}
		float soot = clear_lens ? 0.0 : deposits * (0.09 + 0.31*cavity + 0.24*patch);
		float dust = clear_lens ? 0.0 : wear.g * (0.004 + 0.043*cavity) * (1.0 - edge);
		float grain_scale = mix(0.074,0.026,metallic);
		color *= 1.0 + timber * ((fibre - 0.5) * 0.36 - line * 0.14) * detail;
		color *= 1.0 + (wear.r - 0.5)*0.05 + (patch - 0.5)*0.045 + tooth*grain_scale;
		color = mix(color,vec3(0.125,0.097,0.062),dust);
		// Polish rubber and resin without turning the substrate silver.
		vec3 exposed = mix(color * 1.17, vec3(0.21,0.22,0.23), metallic);
		ALBEDO = mix(mix(color,exposed,rub * 0.54),vec3(0.009,0.007,0.005),soot);
		METALLIC = metallic * (1.0 - dust - soot);
		ROUGHNESS = clamp(finish + dust + 0.33*soot + (patch - 0.5)*0.054
			+ tooth*grain_scale - rub*0.22 + metallic*(fibre - 0.5)*detail*0.055, 0.23, 0.94);
		vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 r = cross(dy,n), s = cross(n,dx);
		float det = dot(dx,r);
		float height = clear_lens ? 0.0 : tooth * mix(0.000043, 0.000012, metallic) - line * rub * 0.000018;
		vec3 grad = r * dFdx(height) + s * dFdy(height);
		NORMAL = normalize(n - sign(det) * grad / max(abs(det), 1e-12));
	}
	if (depth > 0.0) {
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = depth;
	}
}
