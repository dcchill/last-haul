shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fibre : filter_linear_mipmap, repeat_enable;
uniform sampler2D hide_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D finish_map : filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform bool gloves;
uniform bool face_wrap;
instance uniform vec4 neck_turn = vec4(0.,0.,0.,1.);

vec3 rotate_neck(vec3 p) {
	return p + 2.*cross(neck_turn.xyz,cross(neck_turn.xyz,p)+neck_turn.w*p);
}
uniform bool insulated;

void vertex() {
	if (face_wrap) {
		// Same pivot and transition as the survivor's Head and Neck weights.
		float weight = 1.-smoothstep(-.057,.006,VERTEX.y);
		vec3 pivot = vec3(0.,0.,-.022);
		VERTEX = mix(VERTEX, pivot+rotate_neck(VERTEX-pivot), weight);
		NORMAL = normalize(mix(NORMAL, rotate_neck(NORMAL), weight));
	}
	// Pad only the cuff and heel of the hand. Finger contact stays authored.
	if (insulated) {
		float wrist = UV2.y - .98 - (abs(UV2.x)-.425)*.65;
		VERTEX += NORMAL*.0025*smoothstep(-.092,-.037,wrist);
	}
}

void fragment() {
	vec3 thread = texture(fibre,UV*(gloves ? 8. : 1.)).rgb-.5;
	float grain = dot(thread,vec3(.3,.45,.25));
	if (gloves) {
		vec3 hide = texture(hide_map,UV).rgb;
		float finish = texture(finish_map,UV).g;
		// The source roughness follows the rubber grips and worn hide.
		float cloth = smoothstep(.57,.81,finish);
		vec3 dye = mix(vec3(.40),tint*1.85,cloth);
		ALBEDO = hide*dye*(1.+grain*cloth*.52);
		ROUGHNESS = clamp(finish-.08*(1.-cloth)+grain*.13,.42,.95);
		NORMAL_MAP = vec3(.5+thread.rg*mix(.04,.16,cloth),1.);
	} else {
		ALBEDO = tint*COLOR.rgb*(1.+grain*.6);
		ROUGHNESS = .86+grain*.11;
	}
	SPECULAR = .25;
}
