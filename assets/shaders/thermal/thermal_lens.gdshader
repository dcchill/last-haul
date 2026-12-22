// The M-77 Parallax's scope display, drawn on the eyepiece (ThermalScope). It reads the scope
// SubViewport, which while imaging also renders ThermalSignature proxies whose pixels carry an
// encoded temperature. Only this lens shows the result: the rest of the screen is untouched.
// Output is linear HDR and is tonemapped once with the rest of the frame.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_test_disabled, fog_disabled;

uniform sampler2D scope_tex : filter_linear;
// 0 passive backup glass, 1 digital, 2 white hot, 3 black hot, 4 heat gradient, 5 night vision
uniform int mode = 1;
uniform float ambient_c = 15.0;
uniform float floor_c = 12.0;
uniform float span_c = 16.0;
// A fire in view: gain backs off and hot pixels bloom.
uniform float bloom = 0.0;
// Optic damage: grain, lost clarity, imaging dropout.
uniform float noise = 0.0;
uniform float blur = 0.0;
// Thermal only: patches of the background that read warmer than they are.
uniform float clutter = 0.0;
// The mode marks belong to the M-77's four-mode optic.
uniform float mode_marks = 1.0;
uniform float dropout = 0.0;
// 0 -> 1 while the display starts up.
uniform float startup = 1.0;
uniform float battery = 1.0;
// 1 while a low battery's gauge blinks off.
uniform float low_battery = 0.0;
uniform float seed = 0.0;
uniform vec2 texel = vec2(0.001953125);

const float HEAT_BASE = 200.0;
const float HEAT_MIN = 120.0;
const float FIRE_C = 120.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Temperature behind one pixel: a signature's encoded heat, or the surroundings, a touch warmer
// where the sun lands.
float temp_at(vec2 uv) {
	vec3 v = texture(scope_tex, uv).rgb;
	float m = max(v.r, max(v.g, v.b));
	if (m > HEAT_MIN) {
		return m - HEAT_BASE;
	}
	float lum = dot(v, vec3(0.2126, 0.7152, 0.0722));
	return ambient_c + clamp(log2(lum + 0.02) + 2.0, -4.0, 4.0) * 0.9;
}

// Simplified heat palette, muted on purpose: slate, dull violet, rust, amber, bone.
vec3 gradient(float x) {
	vec3 c0 = vec3(0.03, 0.035, 0.05);
	vec3 c1 = vec3(0.16, 0.10, 0.22);
	vec3 c2 = vec3(0.50, 0.17, 0.10);
	vec3 c3 = vec3(0.80, 0.52, 0.16);
	vec3 c4 = vec3(0.94, 0.91, 0.80);
	if (x < 0.25) return mix(c0, c1, x / 0.25);
	if (x < 0.5) return mix(c1, c2, (x - 0.25) / 0.25);
	if (x < 0.75) return mix(c2, c3, (x - 0.5) / 0.25);
	return mix(c3, c4, (x - 0.75) / 0.25);
}

float box(vec2 p, vec2 lo, vec2 hi) {
	return step(lo.x, p.x) * step(p.x, hi.x) * step(lo.y, p.y) * step(p.y, hi.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 footprint = max(fwidth(UV), vec2(0.00001));
	float r = length((UV - vec2(0.5)) * 2.0);
	if (r > 0.94) discard;
	float grain = hash(floor(uv * 256.0) + vec2(seed * 13.1, seed * 7.7)) - 0.5;
	// A failing sensor tears: rows slip sideways.
	if (dropout > 0.0) {
		uv.x += (hash(vec2(floor(uv.y * 40.0), seed)) - 0.5) * 0.08 * dropout;
	}
	vec3 col;
	if (mode <= 1) {
		vec3 v = texture(scope_tex, uv).rgb;
		float l = dot(v, vec3(0.2126, 0.7152, 0.0722));
		if (mode == 0) {
			// Unpowered: the dim backup glass channel.
			col = mix(v, vec3(l), 0.35) * 0.5;
		} else {
			// Digital day channel: a little sensor gain, slightly flat colour, faint grain.
			col = mix(v, vec3(l), 0.18) * 1.3 + vec3(grain) * (0.015 + noise * 0.4) * (l + 0.05);
		}
	} else if (mode == 5) {
		// Night vision: amplified light in one tone. A bright source blooms and washes the frame.
		float l = dot(texture(scope_tex, uv).rgb, vec3(0.2126, 0.7152, 0.0722));
		float glare = 0.0;
		for (int i = 0; i < 9; i++) {
			vec2 at = vec2(0.5) + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) * 0.18;
			glare += smoothstep(0.25, 1.2, dot(texture(scope_tex, at).rgb, vec3(0.2126, 0.7152, 0.0722)));
		}
		glare /= 9.0;
		float lit = 1.0 - exp(-l * 14.0);
		float halo = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			halo += smoothstep(0.6, 2.0, dot(texture(scope_tex, uv + vec2(cos(a), sin(a)) * texel * 10.0).rgb, vec3(0.333)));
		}
		lit = clamp(lit + halo * 0.12 + glare * 0.8 + grain * (0.16 - lit * 0.08), 0.0, 1.0);
		col = vec3(0.12, 1.0, 0.28) * lit * lit * 0.8 + vec3(0.9) * glare * 0.35;
	} else {
		float t = temp_at(uv);
		if (blur > 0.0) {
			vec2 o = texel * (1.0 + 3.0 * blur);
			t = mix(t, (temp_at(uv + vec2(o.x, 0)) + temp_at(uv - vec2(o.x, 0)) + temp_at(uv + vec2(0, o.y)) + temp_at(uv - vec2(0, o.y))) * 0.25, blur);
		}
		float span = span_c * (1.0 + 3.0 * bloom) * (1.0 + blur * 0.6);
		float lvl = clamp((t - floor_c) / span, 0.0, 1.0);
		if (bloom > 0.0) {
			// Fire halos: hot pixels nearby flare the sensor.
			float halo = 0.0;
			for (int i = 0; i < 8; i++) {
				float a = float(i) * 0.785398;
				halo += step(FIRE_C, temp_at(uv + vec2(cos(a), sin(a)) * texel * 9.0));
			}
			lvl = max(lvl, halo / 8.0 * bloom);
		}
		if (clutter > 0.0) {
			// Soft-edged blobs: value noise, so they read as warm ground and not as dead pixels.
			vec2 p = uv * 14.0;
			vec2 cell = floor(p);
			vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
			float n = mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
					mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
			lvl = max(lvl, smoothstep(0.55, 0.85, n) * 0.4 * clutter * 8.0);
		}
		lvl = clamp(lvl + grain * (0.035 + noise), 0.0, 1.0);
		if (mode == 2) col = vec3(lvl);
		else if (mode == 3) col = vec3(1.0 - lvl);
		else col = gradient(lvl);
		// Display levels to linear light, at screen brightness.
		col = pow(col, vec3(2.2)) * 0.85;
	}
	// Imaging failure: the picture drops to a dark, snowing frame.
	col = mix(col, vec3(0.02 + abs(grain) * 0.08), clamp(dropout, 0.0, 1.0));
	// Startup: dark, then the picture fades in through noise.
	if (mode > 0) {
		col = mix(vec3(abs(grain) * 0.05), col, smoothstep(0.0, 1.0, startup));
	}
	// Darkens toward the tube wall.
	col *= 1.0 - smoothstep(0.72, 0.94, r);
	// Reticle: a fine cross with a centre gap and stadia ticks.
	vec2 d = abs(UV - vec2(0.5));
	// Keep both lines visible when the eye moves between pixels. Preserve
	// the authored gap and ticks, with a fine edge against dark backgrounds.
	vec2 width = max(vec2(0.0022) / footprint, vec2(0.75));
	vec2 dist = d / footprint - width;
	vec2 cross_mask = step(vec2(0.02), d.yx);
	vec2 core = (1.0 - smoothstep(vec2(-0.5), vec2(0.5), dist)) * cross_mask;
	vec2 edge = (1.0 - smoothstep(vec2(0.2), vec2(1.2), dist)) * cross_mask;
	float ret = max(core.x, core.y);
	for (int i = 1; i <= 3; i++) {
		float k = float(i) * 0.08;
		float line = abs(UV.y - 0.5 - k) / footprint.y - width.y;
		ret = max(ret, (1.0 - smoothstep(-0.5, 0.5, line)) * step(d.x, 0.012 - float(i) * 0.002));
	}
	col = mix(col, vec3(0.18), max(edge.x, edge.y) * 0.45);
	col = mix(col, vec3(0.0), ret * 0.9);
	if (mode > 0 && mode_marks > 0.5) {
		// Mode marks along the top: the selected one is solid.
		for (int i = 0; i < 4; i++) {
			vec2 c = vec2(0.455 + float(i) * 0.03, 0.15);
			float sq = box(UV, c - vec2(0.008), c + vec2(0.008));
			float on = (i == mode - 1) ? 0.85 : 0.3;
			col = mix(col, vec3(0.55, 0.55, 0.52), sq * on);
		}
	}
	ALBEDO = col;
	ALPHA = 1.0;
}
