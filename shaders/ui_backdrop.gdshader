shader_type canvas_item;
// Dark menu background on the UI's 2 px art grid: a soft cold glow broken up by an
// ordered dither, with faint scanlines.
uniform float alpha = 1.0;
varying vec2 px;

void vertex() {
	px = VERTEX;
}

void fragment() {
	ivec2 c = ivec2(floor(px * 0.5));
	const int BAYER[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	float d = (float(BAYER[(c.x & 3) + (c.y & 3) * 4]) + 0.5) / 16.0;
	float glow = max(0.0, 1.0 - length((UV - vec2(0.5, 0.45)) * vec2(1.0, 1.3)) * 1.6);
	float lvl = floor(glow * 4.0 + d) / 4.0;
	vec3 col = mix(vec3(0.008, 0.01, 0.01), vec3(0.045, 0.06, 0.06), lvl);
	if ((c.y & 1) == 0) {
		col *= 0.85;
	}
	COLOR = vec4(col, alpha);
}
