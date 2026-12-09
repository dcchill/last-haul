shader_type spatial;
// Flat footprint marker: filled outline of the object's contact patch, a front arrow and the
// clearance strip that must stay free. Quad lies in local XZ; +Z is the object's front.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.55, 0.7, 0.4, 1.0);
uniform vec2 size = vec2(1.0, 1.0);
uniform vec2 centre = vec2(0.0, 0.0);
uniform vec2 quad_size = vec2(4.0, 4.0);
uniform float clear_depth = 0.0;
uniform float arrow = 1.0;
uniform float fill = 0.20;

varying vec2 lp;

void vertex() {
	VERTEX.xz *= quad_size;
	lp = VERTEX.xz;
}

float box_sd(vec2 p, vec2 c, vec2 s) {
	vec2 d = abs(p - c) - s * 0.5;
	return max(d.x, d.y);
}

void fragment() {
	float fw = max(fwidth(lp.x) + fwidth(lp.y), 0.0005) * 0.5;
	float d = box_sd(lp, centre, size);
	float inside = 1.0 - smoothstep(-fw, fw, d);
	float border = (1.0 - smoothstep(0.0, fw * 1.2, abs(d + 0.006))) ;
	float a = inside * fill + border * 0.95;
	// Corner ticks stay bright, the rest of the border is calmer.
	vec2 q = abs(lp - centre) - size * 0.5;
	// Front arrow
	if (arrow > 0.5) {
		float fz = centre.y + size.y * 0.5;
		float t = (fz + 0.17) - lp.y;
		float ar = step(0.0, t) * step(t, 0.17) * step(abs(lp.x - centre.x), t * 0.65);
		a = max(a, ar * 0.9);
	}
	// Clearance strip in front of the object, dashed.
	if (clear_depth > 0.0) {
		vec2 cc = vec2(centre.x, centre.y + size.y * 0.5 + clear_depth * 0.5);
		float cd = box_sd(lp, cc, vec2(size.x, clear_depth));
		float dash = step(0.5, fract((lp.x + lp.y) * 9.0));
		float cb = (1.0 - smoothstep(0.0, fw * 1.2, abs(cd + 0.004))) * dash;
		float ci = (1.0 - smoothstep(-fw, fw, cd)) * 0.08;
		a = max(a, max(cb * 0.6, ci));
	}
	ALBEDO = color.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * color.a;
}
