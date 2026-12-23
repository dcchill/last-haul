uniform sampler2D pavement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pavement_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pavement_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_orm : filter_linear_mipmap, repeat_enable;

// Carry the same loose substrate across the toe of the engineered fill.
vec3 shoulder_mix(vec2 p, float chip, out vec2 slope, out vec2 ar) {
	vec2 uv=p/2.53, flakes=p/2.17;
	vec3 fine=texture(earth,uv).rgb*vec3(.79,.87,1.04);
	vec3 rock=texture(grit,flakes).rgb*vec3(2.2,2.45,2.95);
	slope=mix(texture(earth_n,uv).rg,texture(grit_n,flakes).rg,chip)-.5;
	ar=mix(texture(earth_orm,uv).rg,texture(grit_orm,flakes).rg,chip);
	return mix(fine,rock,chip);
}
