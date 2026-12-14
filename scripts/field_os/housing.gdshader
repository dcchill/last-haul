shader_type spatial;

// MeshKit positions in local millimetres keep the abrasion fixed to the case.
uniform vec4 base : source_color;
uniform float rough;
uniform float metal;
uniform bool lit;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec2 p = local.xy + local.z * vec2(0.37, 0.83);
	float dirt = texture(patina,p/71.0).r;
	float tooth = texture(grain,p/47.0).r;
	float edge = smoothstep(0.02, 0.37, 1.0-abs(face.z));
	float contact = smoothstep(91.0,120.0,abs(local.x)) + 0.45*smoothstep(56.0,74.0,abs(local.y));
	float mottling = clamp(0.79 + tooth*0.65 - dirt*0.86,0.44,1.22);
	float abrasion = smoothstep(0.29,0.54,dirt+0.08*contact+0.10*edge);
	float exposed = clamp(edge*0.80+contact*0.26,0.0,1.0);
	vec3 worn = mix(vec3(0.16,0.14,0.115),vec3(0.51,0.47,0.39),step(0.15,metal));
	ALBEDO = mix(base.rgb*mottling,worn,abrasion*exposed);
	ROUGHNESS = clamp(rough+0.18*dirt-0.24*abrasion,0.4,1.0);
	METALLIC = metal;
	SPECULAR = 0.29;
	EMISSION = ALBEDO * 0.07;
	if (lit) {
		EMISSION = base.rgb*1.55;
	}
}
