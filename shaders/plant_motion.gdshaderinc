global uniform vec4 lh_foliage_player; // Interpolated world-space feet, active in w.
uniform float plant_height = 0.0;

vec2 foliage_wind(vec3 world_pos, float time) {
	float gust = time * 0.9 + dot(world_pos.xz, vec2(0.15, 0.10));
	float ripple = time * 1.6 + dot(world_pos, vec3(0.6, 0.45, 0.5));
	return vec2(1.0, 0.45) * sin(gust) + vec2(-0.35, 0.65) * sin(ripple) * 0.25;
}

vec3 bend_ground_plant(vec3 vertex, mat4 model, float time) {
	vec3 world_pos = (model * vec4(vertex, 1.0)).xyz;
	float flex = smoothstep(0.0, plant_height, vertex.y);
	float size = min(plant_height * length(model[1].xyz), 1.0);
	vec3 offset = vec3(0.0);
	offset.xz = foliage_wind(world_pos, time) * 0.11;

	if (lh_foliage_player.w > 0.0) {
		vec3 delta = world_pos - lh_foliage_player.xyz;
		float distance_to_player = length(delta.xz);
		float contact = (1.0 - smoothstep(0.18, 0.9, distance_to_player))
				* smoothstep(-0.65, -0.2, delta.y) * (1.0 - smoothstep(1.2, 1.9, delta.y));
		offset.xz += delta.xz / max(distance_to_player, 0.12) * contact * 0.52;
		offset.y -= contact * 0.27;
	}
	return vertex + inverse(mat3(model)) * offset * flex * size;
}
