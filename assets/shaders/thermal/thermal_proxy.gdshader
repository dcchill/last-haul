// Thermal stand-in for an actor's mesh (ThermalSignature). Only a thermal scope camera renders its
// layer. It writes the apparent temperature offset by HEAT_BASE, far above anything the lit world
// produces, so the lens shader can tell heat from background in the same image. Being ordinary
// geometry, it is hidden by walls exactly as the actor is.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

const float HEAT_BASE = 200.0;

instance uniform float heat_c = 30.0;
instance uniform float ambient_c = 15.0;
instance uniform float irregular = 0.0;
instance uniform float seed = 0.0;

varying vec3 local_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local_pos = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// A hair in front of the actor's own surface (reversed depth: larger is nearer). Proportional, so
	// it stays a few centimetres at range and never reaches through a wall.
	POSITION.z *= 1.0006;
}

void fragment() {
	float t = heat_c;
	if (irregular > 0.0) {
		// Patchy, slowly shifting heat: hot glands and cold scar plates.
		float n = noise3(local_pos * 5.0 + vec3(seed, TIME * 0.12, seed * 0.5));
		t += (n - 0.45) * irregular * 16.0;
	}
	// Surfaces seen edge-on radiate less toward the sensor, which rounds the silhouette.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	t = mix(ambient_c, t, 0.6 + 0.4 * facing);
	ALBEDO = vec3(HEAT_BASE + t);
}
