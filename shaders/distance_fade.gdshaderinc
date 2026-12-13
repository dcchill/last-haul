// Distance fade per object: every plant, prop and tree comes and goes by its own distance
// from the player's camera, not by that of the batch it is drawn in. scripts/art/
// distance_fade.gd builds the fading variant of a shader and sets these; the plain
// shaders leave it out, because discard would cost every wall its early depth test.
uniform vec2 fade_near = vec2(0.0); // appears between x and y metres; 0 for always there
uniform vec2 fade_far = vec2(0.0);  // gone between x and y metres; 0 for never
uniform float fade_grow = 0.0;      // 1 grows out of the ground instead of dissolving

varying flat float fade_shown;

float fade_ramp(vec2 range, float dist, float offset) {
	// Each object takes its own part of the range, so there is no visible ring.
	float start = range.x + (range.y - range.x) * 0.4 * offset;
	return smoothstep(start, start + (range.y - range.x) * 0.6, dist);
}

// How much of an object shows, 0 to 1. `eye` is the main camera in every pass, so a
// shadow goes with the thing that casts it.
float fade_amount(mat4 model, vec3 eye, mat4 projection, bool shadow_pass) {
	// Orthographic views are plans and the pass that voxelises the world for SDFGI.
	if (projection[3][3] != 0.0 && !shadow_pass) {
		return 1.0;
	}
	vec3 origin = model[3].xyz;
	float offset = fract(sin(dot(floor(origin.xz * 8.0), vec2(12.9898, 78.233))) * 43758.5453);
	float dist = distance(origin, eye);
	float shown = 1.0;
	if (fade_near.y > 0.0) {
		shown *= fade_ramp(fade_near, dist, offset);
	}
	if (fade_far.y > 0.0) {
		shown *= 1.0 - fade_ramp(fade_far, dist, offset);
	}
	return shown;
}

// Call first in vertex(): the shape of a plant that is growing.
vec3 fade_shape(vec3 v, float shown) {
	return fade_grow > 0.5 ? v * vec3(mix(0.5, 1.0, shown), shown, mix(0.5, 1.0, shown)) : v;
}

// Call last in vertex(): an object that does not show is drawn as nothing at all.
vec3 fade_collapse(vec3 v, float shown) {
	return shown <= 0.001 ? vec3(0.0) : v;
}

// Whether fragment() should discard this pixel (interleaved gradient noise).
bool fade_hides(vec2 pixel, float shown) {
	return fade_grow < 0.5 && shown < 0.999
			&& fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715)))) >= shown;
}
