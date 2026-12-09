shader_type spatial;
// World-space construction grid: one quad on the aimed surface, lines computed per pixel.
// Plane coordinates are the same numbers BuildGeo.snap() rounds, so lines sit exactly on snap positions.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 axis_u = vec3(1.0, 0.0, 0.0);
uniform vec3 axis_v = vec3(0.0, 0.0, 1.0);
uniform vec2 quad_size = vec2(8.0, 8.0);
uniform vec2 spacing = vec2(0.25, 0.25);
uniform vec2 major = vec2(1.0, 1.0);
uniform vec2 origin = vec2(0.0);
uniform vec2 rect_min = vec2(-1000.0);
uniform vec2 rect_max = vec2(1000.0);
uniform vec2 cursor = vec2(0.0);
uniform float cursor_on = 0.0;
uniform float snapping = 1.0;
uniform float reach = 3.2;
uniform float cam_fade_near = 3.0;
uniform float cam_fade_far = 9.0;
uniform vec4 minor_color : source_color = vec4(0.88, 0.85, 0.76, 0.16);
uniform vec4 major_color : source_color = vec4(0.95, 0.92, 0.82, 0.36);
uniform vec4 snap_color : source_color = vec4(0.62, 0.78, 0.45, 0.95);
uniform vec4 free_color : source_color = vec4(0.9, 0.7, 0.3, 0.9);

varying vec3 wpos;

void vertex() {
	VERTEX.xz *= quad_size;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float lines(float c, float s, float width) {
	float d = abs(fract(c / s + 0.5) - 0.5) * s;
	float fw = max(fwidth(c), 0.0001);
	// Fade out cells that would be denser than ~4 pixels so the grid never turns to noise.
	float density = clamp((s / fw - 3.0) / 5.0, 0.0, 1.0);
	return (1.0 - smoothstep(fw * (width - 0.5), fw * (width + 0.5), d)) * density;
}

void fragment() {
	vec2 p = vec2(dot(wpos, axis_u), dot(wpos, axis_v));
	if (p.x < rect_min.x || p.y < rect_min.y || p.x > rect_max.x || p.y > rect_max.y) {
		discard;
	}
	vec2 q = p - origin;
	float minor_l = max(lines(q.x, spacing.x, 0.9), lines(q.y, spacing.y, 0.9));
	float major_l = max(lines(q.x, major.x, 1.3), lines(q.y, major.y, 1.3));
	float a = max(minor_l * minor_color.a, major_l * major_color.a);
	vec3 col = mix(minor_color.rgb, major_color.rgb, major_l);
	// Only the area around the aim, and not out to the horizon.
	float near_aim = 1.0 - smoothstep(reach * 0.45, reach, length(p - cursor));
	float cam = 1.0 - smoothstep(cam_fade_near, cam_fade_far, length(wpos - CAMERA_POSITION_WORLD));
	// Soft edge where the grid meets the boundary of its area.
	vec2 e = min(p - rect_min, rect_max - p);
	float edge = smoothstep(0.0, 0.12, min(e.x, e.y));
	a *= near_aim * cam * edge;
	// Snap marker: ring and cross on the grid point the object will land on.
	if (cursor_on > 0.5) {
		vec2 dc = p - cursor;
		float r = length(dc);
		float fw = max(fwidth(r), 0.0001);
		float ring = 1.0 - smoothstep(fw * 0.8, fw * 1.8, abs(r - 0.07));
		float cross_l = (1.0 - smoothstep(fw * 0.8, fw * 1.8, min(abs(dc.x), abs(dc.y)))) * (1.0 - smoothstep(0.09, 0.13, r));
		float m = max(ring, cross_l);
		vec4 mc = snapping > 0.5 ? snap_color : free_color;
		col = mix(col, mc.rgb, m);
		a = max(a, m * mc.a * cam);
	}
	ALBEDO = col;
	ALPHA = a;
}
