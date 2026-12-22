uniform bool holographic = false;
uniform bool dot_active = false;

// Tangent-plane distance from the sight ray. Keep fine marks legible at low render scales.
float illuminated_mark(vec2 angle) {
	float px = max(length(dFdy(angle)), 0.000001);
	float r = length(angle);
	float core = max(holographic ? 0.00035 : 0.00065, px * (holographic ? 0.95 : 1.35));
	float light = 1.0 - smoothstep(core - px * 0.6, core + px * 0.6, r);
	light += 0.16 * exp(-r * r / (core * core * 4.0));
	if (holographic) {
		float radius = max(0.00975, 5.0 * px);
		float ring = abs(r - radius);
		float ticks = max(min(abs(angle.x), abs(angle.y)), ring - radius * 0.25);
		light += 0.78 * (1.0 - smoothstep(0.15 * px, 1.25 * px, min(ring, ticks)));
	}
	return dot_active ? min(light, 1.0) : 0.0;
}
