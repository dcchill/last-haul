shader_type spatial;

// The metal retains its original UVs. Each instance gets one column of the
// occlusion map, with the stock on each tier occupying a separate row.
uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D contact : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 enamel : source_color;
uniform float first_bay;
uniform bool sheltered = false;
varying float sky_occlusion;
varying vec2 shelf_uv;
varying float top;

void vertex() {
	float level = round((VERTEX.y - .165) / .36);
	vec2 bay = vec2(first_bay + float(INSTANCE_ID), level);
	shelf_uv = (bay + (VERTEX.xz + vec2(.64, .055)) / vec2(1.28, .64)) / vec2(18., 5.);
	top = step(.98, NORMAL.y);
	// Folded trays project 467 mm. The shelf above covers the back
	// of the tray, while its outer lip sees part of the window.
	float lip = smoothstep(.08,.47,VERTEX.z);
	float exposed = top*lip*mix(.12,.36,step(1.21,VERTEX.y));
	sky_occlusion = sheltered ? .94-exposed : 0.;
}

void fragment() {
	vec3 finish = texture(orm, UV).rgb;
	ALBEDO = texture(base, UV).rgb * enamel;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = .65;
	ROUGHNESS = finish.g;
	AO = finish.r * mix(1., texture(contact, shelf_uv).r, top);
	AO_LIGHT_AFFECT = .82;
	// Attenuate environment reflections only. Direct light, including
	// the player's lamp, still uses the finish and the surface normal.
	RADIANCE = vec4(vec3(0.), sky_occlusion);
}
