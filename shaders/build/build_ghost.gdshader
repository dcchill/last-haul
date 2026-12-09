shader_type spatial;
// Translucent furniture ghost: the model's own colour, a state tint and a rim light.
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;

uniform vec4 base : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 tint : source_color = vec4(0.55, 0.7, 0.4, 1.0);
uniform float tint_mix = 0.35;
uniform float alpha = 0.50;
uniform float rim_power = 2.2;
uniform float rim_strength = 0.85;
uniform float hatch = 0.0;
uniform float pulse = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float fres = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), rim_power);
	float shade = 0.62 + 0.38 * clamp(dot(n, normalize(vec3(0.25, 0.75, 0.6))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(base.rgb, tint.rgb, tint_mix) * shade;
	if (hatch > 0.0) {
		float h = step(0.5, fract((wpos.x + wpos.y * 1.3 + wpos.z) * 7.0));
		col = mix(col, tint.rgb, h * hatch);
	}
	col += tint.rgb * fres * rim_strength;
	float a = alpha + fres * 0.35;
	a *= 1.0 - pulse * (0.5 + 0.5 * sin(TIME * 3.2)) * 0.35;
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 0.95);
}
