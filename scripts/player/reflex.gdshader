shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://scripts/player/reticle.gdshaderinc"

uniform vec3 aim_view = vec3(0.0, 0.0, -1.0);
uniform bool field_window = false;

void fragment() {
	// The housing clips the projected image as the eye moves off axis.
	vec2 ray = VERTEX.xy / max(-VERTEX.z, 0.0001);
	float mark = illuminated_mark(ray - aim_view.xy / max(-aim_view.z, 0.0001));
	if (field_window) {
		vec2 corner = abs(UV - vec2(0.5)) - vec2(0.38, 0.33);
		if (length(max(corner, vec2(0.0)) / vec2(0.12, 0.17)) > 1.0) discard;
	}
	ALBEDO = mix(vec3(0.025, 0.17, 0.16), vec3(3.2, 0.012, 0.003), mark);
	ALPHA = mix(0.045, 1.0, mark);
}
