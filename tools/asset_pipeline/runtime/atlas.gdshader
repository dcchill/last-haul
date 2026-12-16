shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D packed : filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : filter_linear_mipmap_anisotropic;
void fragment() {
	vec3 atlas = texture(artwork,UV).rgb;
	vec3 response = texture(packed,UV).rgb;
	vec3 mask = texture(wear,UV).rgb;
	// Break long edge lines with the original atlas grain. Most abrasion is satin.
	float exposed = smoothstep(.28,.86,response.r);
	float chroma = max(atlas.r,max(atlas.g,atlas.b))-min(atlas.r,min(atlas.g,atlas.b));
	float artwork_weight = 1.0-smoothstep(.04,.16,chroma);
	float contact = mask.g*exposed*artwork_weight;
	float rubbed = .36*smoothstep(.58,.98,mask.r) * contact * (.42+.58*smoothstep(.24,.6,response.g));
	float dust = mask.b*artwork_weight;
	ALBEDO = mix(mix(atlas,vec3(.45,.455,.44),rubbed),vec3(.12,.09,.055),dust*.48);
	AO = response.r;
	ROUGHNESS = clamp(response.g+(.22*dust-.075*contact-.08*rubbed),.14,.96);
	METALLIC = mix(response.b,.94,rubbed)*(1.0-dust);
	NORMAL_MAP = texture(relief,UV).rgb;
}
