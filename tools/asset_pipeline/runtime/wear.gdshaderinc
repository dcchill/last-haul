// Inserted at the end of the existing loot fragment in the isolated pilot only.
	float damage = smoothstep(0.0,1.0,1.0-item_condition);
	vec2 mask = surface_sample(wear_map,local*2.38+vec3(.47,.36,.21),w).rg;
	float radius = length(local.xz / vec2(.106,.120));
	float rim = smoothstep(.88,1.02,radius);
	float crown = smoothstep(.66,.97,local_normal.y);
	float handling = clamp(.15+.81*rim+.43*crown,0.0,1.0);
	float score = handling*(mask.r*1.28+mask.g*.49);
	float primer = damage*smoothstep(.64-.42*damage,1.0-.37*damage,score);
	float chip = damage*smoothstep(.79-.36*damage,1.1-.33*damage,score);
	vec3 worn_paint = mix(ALBEDO,vec3(.145,.097,.066),primer);
	ALBEDO = mix(worn_paint,vec3(.32,.303,.276),chip);
	ROUGHNESS = clamp(mix(mix(ROUGHNESS,.68,primer),.34,chip)-damage*.14*mask.g*handling,.12,.97);
	METALLIC = mix(METALLIC,.89,chip);
