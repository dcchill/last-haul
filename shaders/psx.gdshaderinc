// PSX effects for the game's own shaders, driven by the shader globals of the
// psx_visuals addon (addons/psx). ScreenFx sets them from the player's settings;
// 0 turns an effect off. The addon's own material cannot be used here: it drops
// shadows (sunlight would fill interiors) and needs UVs, which MeshKit has none of.
global uniform float psx_precision_xy;
global uniform float psx_precision_uv;
global uniform float psx_affine_strength;

// The addon's vertex snap, on a screen-aligned grid in view space. It differs in:
// - rounds instead of truncating, so geometry does not shrink toward the screen centre
// - no depth snap, which makes stacked surfaces fight
// - fades out between fade.x and fade.y metres, so long floors and walls stay put.
// pull moves thin overlays this fraction toward the camera, so a snapped surface
// behind them cannot cover them.
vec3 psx_snap(vec3 v, mat4 modelview, mat4 projection, vec2 fade, float pull) {
	// Orthographic passes include the one that voxelises the world for SDFGI, which
	// must see the geometry where it really is.
	if (psx_precision_xy <= 0.0 || projection[3][3] != 0.0) {
		return v;
	}
	vec4 p = modelview * vec4(v, 1.0);
	float depth = -p.z;
	// Behind the camera there is no screen position to snap to.
	if (depth > 0.01) {
		float cell = depth * 2.0 * atan(1.0 / abs(projection[1][1])) / psx_precision_xy;
		float k = 1.0 - smoothstep(fade.x, fade.y, depth);
		p.xy = mix(p.xy, round(p.xy / cell) * cell, k);
		p.xyz *= 1.0 - pull * k;
	}
	return (inverse(modelview) * p).xyz;
}

// Fragment: the albedo to output. SDFGI voxelises materials at 5-6 bits per channel,
// rounding down, so the game's dark surfaces would store black and bounce no light. In
// that pass only (orthographic and at least 20 m wide; icon cameras are far narrower)
// the albedo is lifted clear of the rounding. The visible surface is unchanged.
vec3 gi_albedo(vec3 albedo, mat4 projection) {
	if (projection[3][3] != 0.0 && min(abs(projection[0][0]), abs(projection[1][1])) < 0.1) {
		return min(albedo * 1.6 + 0.04, vec3(0.9));
	}
	return albedo;
}
