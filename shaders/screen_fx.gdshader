// Era post stack (Art Direction Bible, Post-processing). Driven by ScreenFx.
// Order: optional blocky upscale -> sharpen -> zone grade -> contrast curve and
// black crush -> film grain (stronger in the dark) -> vignette -> optional
// scanlines -> reduced colour depth with a 4x4 ordered dither.
// The depth is psx_bit_depth from the psx_visuals addon (5 bits = the PS1's 32 steps).
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grain : hint_range(0.0, 1.0) = 0.15;
uniform float dither : hint_range(0.0, 1.0) = 0.0;
uniform float scanlines : hint_range(0.0, 1.0) = 0.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.3;
uniform float sharpen : hint_range(0.0, 1.5) = 0.0;
// Internal 3D resolution in pixels; block > 0 snaps sampling to that grid (opt-in).
uniform vec2 internal_res = vec2(640.0, 360.0);
uniform float block : hint_range(0.0, 1.0) = 0.0;
uniform float contrast : hint_range(0.0, 1.0) = 0.2;
uniform float crush : hint_range(0.0, 0.2) = 0.006;
global uniform int psx_bit_depth;
uniform vec3 grade_tint = vec3(1.0);
uniform float grade_sat = 1.0;
uniform float grade_lift = 0.0;
// Player brightness calibration, a gamma: above 1 lifts the shadows, black stays black.
uniform float brightness : hint_range(0.5, 2.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

#include "res://rendering/dkrp/shaders/dithering.gdshaderinc"

void fragment() {
	vec2 uv = SCREEN_UV;
	// Nearest-style blocks: sample the centre of each internal pixel.
	vec2 cell = (floor(uv * internal_res) + 0.5) / internal_res;
	uv = mix(uv, cell, block);
	vec3 c = texture(screen, uv).rgb;

	// Unsharp mask one internal pixel wide: edge bite after the low-res upscale.
	vec2 o = 1.0 / internal_res;
	vec3 blur = (texture(screen, uv + vec2(o.x, 0.0)).rgb + texture(screen, uv - vec2(o.x, 0.0)).rgb
		+ texture(screen, uv + vec2(0.0, o.y)).rgb + texture(screen, uv - vec2(0.0, o.y)).rgb) * 0.25;
	c += (c - blur) * sharpen * (1.0 - block);

	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, grade_sat) * grade_tint;
	c += grade_lift * grade_tint * (1.0 - c);

	// S-curve around mid-grey, eased out in the deep shadows so dark rooms stay
	// navigable, then a light crush of the black point.
	c = clamp(c, 0.0, 1.0);
	c = pow(c, vec3(1.0 / brightness));
	vec3 sc = c * c * (3.0 - 2.0 * c);
	c = mix(c, sc, contrast * smoothstep(vec3(0.06), vec3(0.3), c));
	c = max(c - crush, 0.0) / (1.0 - crush);

	// Film grain on the internal pixel grid so it clumps; heavier in shadows.
	vec2 gp = floor(SCREEN_UV * internal_res);
	float n = hash(gp + fract(TIME * 7.13) * vec2(113.0, 71.0)) - 0.5;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float dark = 1.0 - smoothstep(0.05, 0.6, lum);
	c += n * grain * (0.045 + 0.07 * dark);

	vec2 d = SCREEN_UV - 0.5;
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	c *= 1.0 - vignette * smoothstep(0.35, 1.05, length(d) * 1.35);

	c *= 1.0 - scanlines * 0.16 * step(0.5, fract(FRAGCOORD.y * 0.5));

	// Reduced colour depth; the dither amount blends from plain rounding to ordered dither.
	if (dither > 0.0 && psx_bit_depth > 0 && psx_bit_depth < 8) {
		float levels = float((1 << psx_bit_depth) - 1);
		float t = mix(0.5, bayer4(FRAGCOORD.xy), dither);
		vec3 q = floor(c * levels + t) / levels;
		c = mix(c, q, clamp(dither * 2.0, 0.0, 1.0));
	}
	if (dkrp_enabled) {
		c = dkrp_display(clamp(c, 0.0, 1.0), SCREEN_UV, FRAGCOORD.xy);
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
