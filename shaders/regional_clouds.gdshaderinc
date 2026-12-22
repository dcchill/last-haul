// Camera position in metres and wind gain. Sun projection XZ, cloud cover
// and shadow gain share the sky's coordinates with terrain and road shaders.
global uniform vec4 lh_air;
global uniform vec4 lh_cloud_ray;
global uniform float lh_sky_time;
uniform sampler2D cloud_field : repeat_enable, filter_linear_mipmap;
const float DECK = 1580.0;

vec2 deck_uv(vec3 p, vec2 slope, float t) {
	return (p.xz + (DECK - p.y) * slope - vec2(4.0, -1.05) * t) / 12300.0;
}

float deck_mass(vec2 uv) {
	vec2 n = textureLod(cloud_field,uv,0.).rg;
	float bank = textureLod(cloud_field,uv*.39 + .04*n,0.).r;
	return dot(n,vec2(.66,.14)) + .20*bank;
}

float cloud_shadow(vec3 point) {
	if (lh_cloud_ray.w <= .001) { return 1.0; }
	float mass = deck_mass(deck_uv(point, lh_cloud_ray.xy, lh_sky_time));
	float edge = .69 - lh_cloud_ray.z * .39;
	return 1.0 - smoothstep(edge - .115, edge + .15, mass) * lh_cloud_ray.w;
}
