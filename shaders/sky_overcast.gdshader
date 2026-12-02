// Heavy overcast sky for the outdoor zone (ZonePerimeter._environment, SKY_LOOKS).
// Two drifting cloud layers on a flat cloud plane, a visible sun disc veiled by cloud,
// and a horizon that is exactly the fog colour, so fully fogged geometry disappears
// into it. Needs fog_sky_affect = 0: this shader does the fogging.
// The horizon colour and drift time are globals set by ZoneGrade. Don't use TIME or
// set material parameters per frame: both rebuild the sky's ambient map.
shader_type sky;

global uniform vec4 lh_sky_horizon;
global uniform float lh_sky_time;

// R: broad cloud mass. G: broken detail. Seamless.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap, hint_default_white;

uniform vec3 cloud_color : source_color = vec3(0.52, 0.54, 0.54);
uniform vec3 belly_color : source_color = vec3(0.32, 0.34, 0.36);
uniform vec3 gap_color : source_color = vec3(0.68, 0.70, 0.69);
uniform vec3 ground_color : source_color = vec3(0.12, 0.12, 0.11);
// Horizon colour for the ambient map, which must not follow the camera's district.
uniform vec3 ambient_horizon : source_color = vec3(0.55, 0.58, 0.55);
// Brightness of the ambient map only. This, not Environment.ambient_light_energy,
// sets how much light the sky gives, indoors too.
uniform float ambient_gain = 1.0;
// Elevation (as EYEDIR.y) where cloud starts to show through the fog, and where it is clear.
uniform float veil_start = 0.05;
uniform float veil_end = 0.34;
// How much cloud shows at the zenith; below 1 the whole sky washes toward the fog.
uniform float cloud_strength : hint_range(0.0, 1.0) = 1.0;

uniform vec3 glow_color : source_color = vec3(0.86, 0.85, 0.78);
uniform float glow_strength = 0.3;
// Low band of light toward the sun, for dusk.
uniform vec3 band_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float band_strength = 0.0;
// Matches Environment.fog_sun_scatter outdoors.
uniform float sun_scatter = 0.0;

// The visible sun disc, veiled by the cloud above; never fully erased.
uniform vec3 sun_disc_color : source_color = vec3(1.0, 0.93, 0.76);
uniform float sun_disc_strength = 1.0;
// Angular radius in degrees.
uniform float sun_disc_radius = 1.4;

void sky() {
	vec3 dir = EYEDIR;
	vec3 horizon = AT_CUBEMAP_PASS ? ambient_horizon : lh_sky_horizon.rgb;
	float t = AT_CUBEMAP_PASS ? 0.0 : lh_sky_time;
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float to_sun = max(dot(dir, sun), 0.0);

	// Project onto a flat cloud ceiling; the offset stops the horizon stretching to infinity.
	vec2 plane = dir.xz / (max(dir.y, 0.0) + 0.16);
	vec2 mass_uv = plane * 0.17 + vec2(1.0, 0.35) * t * 0.0022;
	float mass = texture(noise, mass_uv).r;
	// The detail layer is lower, so it drifts faster; the mass warps it to hide the tiling.
	vec2 detail_uv = plane * 0.43 + vec2(0.8, 0.6) * t * 0.0075 + vec2(mass) * 0.07;
	float detail = texture(noise, detail_uv).g;
	float wisp = texture(noise, detail_uv * 2.7 + vec2(0.37, 0.11)).r;

	float thick = smoothstep(0.30, 0.74, mass * 0.62 + detail * 0.28 + wisp * 0.10);
	float belly = smoothstep(0.48, 0.80, detail * 0.70 + mass * 0.30);
	float gap = 1.0 - smoothstep(0.20, 0.46, mass * 0.65 + wisp * 0.35);

	vec3 col = mix(cloud_color, belly_color, thick * 0.75);
	col = mix(col, belly_color * 0.92, belly * 0.5);
	col = mix(col, gap_color, gap * 0.7);
	// Brighter overhead than low down: the ambient light gets its direction from this.
	col *= mix(0.9, 1.08, smoothstep(0.1, 0.9, dir.y));

	// The hidden sun: a wide soft brightening and a faint core, dimmed by thick cloud.
	float through = mix(1.0, 0.3, max(thick, belly));
	float glow = pow(to_sun, 5.0) * 0.55 + pow(to_sun, 40.0) * 0.6;
	col += glow_color * glow * through * glow_strength;

	// Dusk band: low in the sky, strongest under the sun.
	vec2 flat_dir = normalize(dir.xz + vec2(0.0001));
	float azimuth = max(dot(flat_dir, normalize(sun.xz + vec2(0.0001))), 0.0);
	float band_h = (dir.y - 0.13) / 0.11;
	float band = exp(-band_h * band_h) * pow(azimuth, 3.0) * mix(1.0, 0.35, belly);
	col += band_color * band * band_strength;

	// The same sun term Godot's fog adds to geometry, so the two still meet.
	vec3 fog = horizon;
	if (LIGHT0_ENABLED) {
		fog += LIGHT0_COLOR * LIGHT0_ENERGY * pow(to_sun, 8.0) * sun_scatter;
	}
	float clear = smoothstep(veil_start, veil_end, dir.y) * cloud_strength;
	col = mix(fog, col, clear);
	// The sun disc: drawn after the fog mix so the horizon haze can't wash it out,
	// and before the ground mix so it never shows below the horizon. HDR-bright so
	// the existing bloom catches it; cloud dims it but never erases it.
	if (LIGHT0_ENABLED && !AT_CUBEMAP_PASS) {
		float r = radians(sun_disc_radius);
		float angle = acos(clamp(dot(dir, sun), -1.0, 1.0));
		float disc = 1.0 - smoothstep(r * 0.85, r * 1.15, angle);
		float corona = exp(-angle / (r * 3.0));
		float veil = mix(1.0, 0.35, max(thick, belly));
		col += sun_disc_color * sun_disc_strength * veil * (disc * 3.5 + corona * 0.25);
	}
	col = mix(col, ground_color, smoothstep(0.06, 0.4, -dir.y));

	// Half a step of noise against banding in the long dark gradients.
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	COLOR = max(col + grain / 255.0, vec3(0.0));
	if (AT_CUBEMAP_PASS) {
		COLOR *= ambient_gain;
	}
}
