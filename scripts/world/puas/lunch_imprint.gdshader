shader_type spatial;
uniform sampler2D transfer : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D masthead : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	// The house menu occupies (0,768)..(512,1536) on the Cove press sheet.
	// Preserve its binding, pie print and guest slips on the same surface.
	vec2 stamp = (UV * 2048.0 - vec2(40.0,816.0)) / vec2(432.0,208.0);
	vec3 original = texture(transfer, UV).rgb;
	vec3 lettering = texture(masthead,stamp).rgb;
	ALBEDO = all(greaterThanEqual(stamp,vec2(0.0))) && all(lessThanEqual(stamp,vec2(1.0)))
		? lettering : original;
	ROUGHNESS = .62;
}
