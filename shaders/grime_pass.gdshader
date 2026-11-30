// Multiply pass over imported palette models (infected, survivors, weapons), set as
// their material's next_pass by Mats.grime_pass. It keeps their StandardMaterial3D
// (and skinning) intact and darkens them with object-space grime blotches. On
// infected it adds damp, sickly yellow-green and grey mottling, so the flesh does
// not rely on red alone (Art Direction Bible, Characters and infected).
shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_back, fog_disabled;

#include "res://shaders/psx.gdshaderinc"

uniform sampler2D grime_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float scale = 1.5;
uniform float amount : hint_range(0.0, 1.0) = 0.4;
uniform vec3 mottle = vec3(1.0);
uniform float mottle_amt : hint_range(0.0, 1.0) = 0.0;
uniform float darken : hint_range(0.0, 1.0) = 1.0;
// Mud and filth caked low on the body (object-space height in metres).
uniform float crust : hint_range(0.0, 1.0) = 0.0;
uniform float crust_height = 0.55;
// Dried red-brown stains (infected).
uniform vec3 stain = vec3(0.55, 0.32, 0.26);
uniform float stain_amt : hint_range(0.0, 1.0) = 0.0;

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
	// Must match model.gdshader exactly: this pass draws on the same surface.
	if (!IN_SHADOW_PASS) {
		VERTEX = psx_snap(VERTEX, MODELVIEW_MATRIX, PROJECTION_MATRIX, vec2(20.0, 50.0), 0.0);
	}
}

float tri(vec3 p, vec3 n, float s) {
	vec3 b = pow(abs(n), vec3(4.0));
	b /= max(b.x + b.y + b.z, 1e-4);
	return texture(grime_tex, vec2(p.z, -p.y) * s).r * b.x
		+ texture(grime_tex, p.xz * s).r * b.y
		+ texture(grime_tex, vec2(p.x, -p.y) * s).r * b.z;
}

void fragment() {
	float g = tri(op, on, scale);
	vec3 mult = vec3(mix(1.0, 0.55 + 0.45 * g, amount));
	float m = tri(op + vec3(13.0, 7.0, 3.0), on, scale * 2.3);
	mult *= mix(vec3(1.0), mottle, mottle_amt * smoothstep(0.7, 0.2, m));
	float low = 1.0 - smoothstep(0.0, crust_height, op.y);
	mult *= mix(1.0, 0.45 + 0.35 * g, crust * low);
	float st = tri(op + vec3(-5.0, 11.0, 2.0), on, scale * 0.8);
	mult *= mix(vec3(1.0), stain, stain_amt * smoothstep(0.35, 0.1, st));
	ALBEDO = mult * darken;
}
