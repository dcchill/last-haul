shader_type spatial;
// Spinning rotor as a faint disc: soft blade streaks, thicker toward the tips, a clear hub
// and a darker tip path. The disc's UVs map its plane to 0..1 across the diameter. Opacity is
// per instance so every aircraft can spin up on its own without new materials.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled;

uniform float blade_count = 4.0;
uniform vec4 blade_color : source_color = vec4(0.06, 0.065, 0.07, 1.0);
uniform vec4 tip_color : source_color = vec4(0.55, 0.53, 0.45, 1.0);
instance uniform float opacity = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	// Streaks: each blade's sweep, smeared behind its leading edge.
	float phase = fract(a / 6.28318 * blade_count);
	float streak = pow(1.0 - phase, 3.0) * 0.55 + 0.45;
	float hub = smoothstep(0.08, 0.22, r);
	float body = mix(0.08, 0.3, smoothstep(0.2, 0.95, r));
	float tip = smoothstep(0.9, 0.96, r) * (1.0 - smoothstep(0.985, 1.0, r));
	float alpha = (body * streak + tip * 0.35) * hub * opacity;
	ALBEDO = mix(blade_color.rgb, tip_color.rgb, tip);
	ROUGHNESS = 0.8;
	ALPHA = clamp(alpha, 0.0, 0.6);
}
