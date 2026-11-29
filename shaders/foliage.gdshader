// Tree needles (scripts/art/tree_models.gd). Flat, opaque blades drawn from both
// sides. Vertex colour holds the baked shade: dark at the twig, light at the tips.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform vec4 tint : source_color = vec4(0.3, 0.35, 0.1, 1.0);
uniform float backlight : hint_range(0.0, 1.0) = 0.5;

varying flat float vary;

void vertex() {
	// Each instance gets its own slight brightness and warmth, from where it stands.
	vec3 o = MODEL_MATRIX[3].xyz;
	vary = fract(sin(dot(floor(o.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

void fragment() {
	vec3 col = tint.rgb * COLOR.rgb * 1.5;
	col *= 1.0 + vary * vec3(0.30, 0.20, 0.10);
	ALBEDO = col;
	BACKLIGHT = col * backlight;
	ROUGHNESS = 1.0;
}
