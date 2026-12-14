shader_type spatial;
// Continuous wet margin across the original grass, sand and bed triangles.
uniform sampler2D sward : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sward_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sward_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D duff_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth_orm : filter_linear_mipmap, repeat_enable;
uniform float rain;
uniform bool beach;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p = pos.xz;
	vec2 uv = p * 0.36;
	vec2 litter = vec2(p.x+p.y,p.y-p.x)*0.26;
	vec2 soil = p*0.45;
	float patch = texture(duff_orm,p*0.026).r + texture(earth_orm,p*0.061).g;
	float leaf = smoothstep(0.28,0.76,texture(sward,p*0.042).g*3.0 + 0.19*sin(p.x*0.54+sin(p.y)));
	float wet = 1.0-smoothstep(-0.29,0.02,pos.y+0.025*(patch-1.3));
	float bank = 1.0-smoothstep(-0.17,0.01,pos.y-0.04*leaf);
	vec3 weight = vec3((1.0-bank)*vec2(1.0-leaf,leaf),bank);
	float sand = beach ? smoothstep(0.02,0.93,COLOR.r*(0.64+patch*0.33)) : 0.0;
	weight = mix(weight,vec3(0.0,0.0,1.0),sand);
	vec3 base = mat3(texture(sward,uv).rgb,texture(duff,litter).rgb,texture(earth,soil).rgb)*weight;
	vec3 orm = mat3(texture(sward_orm,uv).rgb,texture(duff_orm,litter).rgb,texture(earth_orm,soil).rgb)*weight;
	vec2 n = texture(duff_n,litter).rg-0.5;
	vec2 bump = (texture(sward_n,uv).rg-0.5)*weight.x + vec2(n.x-n.y,n.x+n.y)*0.707*weight.y + (texture(earth_n,soil).rg-0.5)*weight.z;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(bump.x,0.0,-bump.y)*1.22);
	ALBEDO = base * (0.72+patch*0.2) * (1.0-0.46*wet-0.14*rain)
		* mix(vec3(1.0),vec3(1.38,1.28,1.13),sand);
	ROUGHNESS = mix(orm.g,0.23,max(wet,rain*0.64));
	AO = orm.r;
}
