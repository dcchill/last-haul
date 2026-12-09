// Tree needles (scripts/art/tree_models.gd). Flat, opaque blades drawn from both
// sides. Vertex colour holds the baked shade: dark at the twig, light at the tips.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

#include "res://shaders/psx.gdshaderinc"
#include "res://shaders/plant_motion.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.3, 0.35, 0.1, 1.0);
uniform float backlight : hint_range(0.0, 1.0) = 0.5;
uniform bool tree_wind = false;

varying flat float vary;

void vertex() {
	// Each instance gets its own slight brightness and warmth, from where it stands.
	vec3 o = MODEL_MATRIX[3].xyz;
	vary = fract(sin(dot(floor(o.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	if (plant_height > 0.0) {
		VERTEX = bend_ground_plant(VERTEX, MODEL_MATRIX, TIME);
	} else if (tree_wind) {
		vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		// Keep foliage near the branch attachment steadier than the outer crown.
		float flex = smoothstep(0.08, 1.3, length(VERTEX.xz)) * COLOR.a;
		vec2 sway = foliage_wind(world_pos, TIME) * flex * 0.14;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(sway.x, 0.0, sway.y);
	}
	if (!IN_SHADOW_PASS) {
		VERTEX = psx_snap(VERTEX, MODELVIEW_MATRIX, PROJECTION_MATRIX, vec2(8.0, 25.0), 0.0);
	}
}

void fragment() {
	vec3 col = tint.rgb * COLOR.rgb * 1.5;
	col *= 1.0 + vary * vec3(0.30, 0.20, 0.10);
	ALBEDO = gi_albedo(col, PROJECTION_MATRIX);
	BACKLIGHT = col * backlight;
	ROUGHNESS = 1.0;
}
