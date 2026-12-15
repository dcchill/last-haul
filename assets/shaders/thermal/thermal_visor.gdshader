// The HAHA reads the opaque scene before tonemapping. HUD and tablet keep their own colours.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float ambient_c = 15.0;
uniform float floor_c = 12.0;
uniform float span_c = 16.0;
uniform float bloom = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec3 sample_rgb = textureLod(scene, SCREEN_UV, 0.0).rgb;
	// Same HDR encoding as thermal_proxy and the thermal lens.
	float heat = max(sample_rgb.r, max(sample_rgb.g, sample_rgb.b));
	float light = dot(sample_rgb, vec3(0.2126, 0.7152, 0.0722));
	float background = ambient_c + clamp(log2(light + 0.02) + 2.0, -4.0, 4.0) * 0.9;
	float temp = heat > 120.0 ? heat - 200.0 : background;
	float level = clamp((temp - floor_c) / (span_c * (1.0 + 3.0 * bloom)), 0.0, 1.0);
	ALBEDO = vec3(pow(level, 2.2));
	ALPHA = 1.0;
}
