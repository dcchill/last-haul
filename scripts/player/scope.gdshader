shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_test_disabled;
#include "res://scripts/player/reticle.gdshaderinc"

uniform sampler2D scope_tex : filter_linear;
uniform bool magnified_dot = false;
uniform float half_angle_tan = 0.1;
uniform vec2 eye_offset = vec2(0.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float px = max(fwidth(p.y), 0.00001);
	float r = length(p);
	float light = illuminated_mark(p * half_angle_tan);
	vec3 picture = texture(scope_tex, UV).rgb;
	if (r > 0.94) discard;
	if (magnified_dot) {
		picture = mix(picture, vec3(3.2, 0.012, 0.003), light);
	} else {
		// Etched duplex with fine central wires and three tapered posts.
		float horizontal = abs(p.y) - smoothstep(0.28, 0.35, abs(p.x)) * 0.014;
		float vertical = abs(p.x) - smoothstep(0.28, 0.35, p.y) * 0.014;
		float wire = max(0.003, px * 0.60);
		float ink = 1.0 - smoothstep(wire - px * 0.5, wire + px * 0.5, min(horizontal, vertical));
		picture *= 1.0 - ink;
	}
	// The exit pupil overlaps the fixed bore only when the eye is aligned.
	float pupil = length(p + eye_offset);
	float transmission = (1.0 - smoothstep(0.81, 0.94, r)) * (1.0 - smoothstep(0.78, 1.04, pupil));
	ALBEDO = picture * transmission;
	ALPHA = 1.0;
}
