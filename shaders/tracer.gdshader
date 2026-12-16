shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

instance uniform float intensity = 1.0;
varying vec2 along;

void vertex() {
	// Project each end separately so a nearby tail never widens into a slab.
	mat4 mvp = PROJECTION_MATRIX * MODELVIEW_MATRIX;
	vec4 tail = mvp * vec4(0.0, 0.0, 0.5, 1.0);
	vec4 head = mvp * vec4(0.0, 0.0, -0.5, 1.0);
	vec2 delta = (head.xy * tail.w - tail.xy * head.w) * VIEWPORT_SIZE;
	vec2 dir = length(delta) > 0.00001 ? normalize(delta) : vec2(0.0, 1.0);
	vec2 side = vec2(-dir.y, dir.x);
	vec4 point = mix(tail, head, UV.y);
	// A small cap keeps a nearly end-on streak visible.
	float radius = max(3.5, VIEWPORT_SIZE.y * 0.0045);
	point.xy += (side * (UV.x * 2.0 - 1.0) * radius + dir * (UV.y - 0.5) * 4.0)
		* 2.0 * point.w / VIEWPORT_SIZE;
	POSITION = point;
	// Keep the taper linear in screen space even when the muzzle is close.
	along = vec2(UV.y, 1.0) * point.w;
}

void fragment() {
	float t = clamp(along.x / max(along.y, 0.00001), 0.0, 1.0);
	float x = (UV.x * 2.0 - 1.0) / mix(0.45, 1.0, t);
	float core = exp(-32.0 * x * x);
	float halo = exp(-4.5 * x * x);
	ALBEDO = vec3(3.8, 2.4, 1.05) * core + vec3(0.6, 0.21, 0.04) * halo;
	ALPHA = intensity * t * (1.0 - smoothstep(0.94, 1.0, t));
}
