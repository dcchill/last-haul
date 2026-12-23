shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D crust_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D crust_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D salt_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D salt_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform float snow_load;
varying vec3 world;
varying vec3 n;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec2 p = world.xz+world.y*vec2(.22,.17);
	vec3 snow = texture(crust_diffuse,p*.52).rgb;
	vec3 grit = texture(salt_diffuse,p*.94).rgb;
	vec2 relief = texture(crust_nor_gl,p*.52).rg;
	vec2 chip = texture(salt_nor_gl,p*.94).rg;
	float angle = smoothstep(.06,.39,1.-n.y);
	float mud = max(0.,UV.y)*(1.-smoothstep(.09,.55,UV.x+.33*grit.g))*(1.-snow_load*.6);
	float stain = smoothstep(.09,.33,grit.g)*mud;
	if (UV.y<0.) {
		float shadow = 1.-smoothstep(.19,.58,UV.x+.24*grit.g);
		stain += shadow*smoothstep(.08,.26,grit.g);
		snow *= 1.-shadow*.76;
		grit *= vec3(.48,.39,.34);
	} else if (UV.y<.01) {
		stain += smoothstep(.43,.98,UV.x)*smoothstep(.07,.26,grit.g)*.61;
	}
	vec2 xy = (mix(relief,chip,stain)*2.-1.)*vec2(1.3,-1.3);
	vec3 bump = vec3(xy.x,0.,xy.y);
	bump -= n*dot(bump,n);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*bump);
	ALBEDO = mix(snow*vec3(.74,.81,.91)*(1.-.24*angle),grit,stain);
	ROUGHNESS = .86;
}
