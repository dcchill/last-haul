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
uniform bool use_color;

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
	vec2 response = texture(orm, UV).gb;
	float metallic = metal * response.y;
	float finish = rough * response.x;
	float timber = wood ? 1.0 : 0.0;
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
	float cavity = command_shell ? 0.0 : UV2.y;
	float edge = command_shell ? 0.0 : smoothstep(0.14, 0.38, UV2.x);
	edge *= 1.0 - 0.8 * cavity;
	vec4 wear = surface_sample(patina,local_pos*2.16+vec3(.22,.45,.18),surface_weights(local_normal));
	float contact = smoothstep(0.28, 0.78, patch + tooth * 0.45);
	float rub = edge * (0.08 + 0.32 * contact + 0.28 * wear.a + 0.12 * wear.b);
	float dust = wear.g * (0.04 + 0.22 * cavity) * (1.0 - edge);
	color *= 1.0 + timber * ((fibre - 0.5) * 0.48 - line * 0.26) * detail;
	color += vec3(0.045, 0.043, 0.04) * line * metallic * rub;
	color *= (1.0 - 0.32*cavity) * (0.95 + 0.10 * wear.r);
	color = mix(color,vec3(.16,.114,.074),dust);
	finish += 0.34 * dust + 0.06 * (wear.r - 0.5);
	metallic *= 1.0-dust;
	vec3 exposed = mix(mix(color * 1.65, vec3(0.32,0.33,0.33), metallic), vec3(0.34,0.17,0.065), timber);
	ALBEDO = mix(color * (0.96 + 0.08 * patch + 0.16 * tooth), exposed, rub * 0.65);
	METALLIC = mix(metallic, sqrt(metallic), rub);
	ROUGHNESS = clamp(finish + (patch - 0.5) * 0.08 + tooth * 0.14 - rub * 0.30, 0.2, 0.95);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 r = cross(dy,n), s = cross(n,dx);
	float det = dot(dx,r);
	float height = tooth * mix(0.00011, 0.00004, metallic) - line * rub * 0.00004;
	vec3 grad = r * dFdx(height) + s * dFdy(height);
	NORMAL = normalize(n - sign(det) * grad / max(abs(det), 1e-12));
	if (depth > 0.0) {
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = depth;
	}
}
