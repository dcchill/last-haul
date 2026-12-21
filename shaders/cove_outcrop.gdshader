shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D coarse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pits : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable;
uniform float rain;
varying vec3 p;
varying vec3 up;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	up = MODEL_NORMAL_MATRIX*NORMAL;
}

vec3 triplanar(sampler2D tex, vec3 weights, vec3 q) {
	return texture(tex,q.zy).rgb*weights.x +
		texture(tex,q.xz).rgb*weights.y +
		texture(tex,q.xy).rgb*weights.z;
}

void fragment() {
	// Inclined fracture bands and fully local moisture. Weight each axis
	// separately to keep granular detail on near-vertical rock faces.
	vec3 n = normalize(up);
	vec3 weights = pow(abs(n),vec3(4.0));
	weights /= dot(weights,vec3(1.0));
	vec3 strata = vec3(p.x,p.y-0.14*p.x+0.27*p.z,p.z);
	vec3 fines = triplanar(coarse,weights,p*0.51);
	vec3 vein = triplanar(rock,weights,strata*vec3(0.61,1.9,0.72)+fines*0.11);
	vec3 grit = triplanar(coarse,weights,strata*0.15);
	vec2 surface = texture(orm,p.zy*0.43).rg*weights.x +
		texture(orm,p.xz*0.43).rg*weights.y +
		texture(orm,p.xy*0.43).rg*weights.z;
	float wet = clamp(COLOR.a*0.8+rain*0.65,0.,1.);
	float joint = smoothstep(0.10,0.23,vein.r*0.86 + 0.4*fines.r);
	float growth = smoothstep(0.29,0.51,grit.g + fines.g*0.48 + wet*0.06)*smoothstep(-0.05,0.65,n.y);
	vec3 stone = COLOR.rgb * (vein*0.85+fines*0.39+grit*0.45) * (0.67+joint*0.45);
	ALBEDO = mix(stone,stone*vec3(0.48,0.64,0.22),growth)*(1.-0.3*wet);
	ROUGHNESS = clamp(surface.y+growth*0.16-wet*0.32,0.27,0.97);
	AO = surface.x;
	vec2 yz = texture(pits,p.zy*0.61).xy*2.-1.;
	vec2 xz = texture(pits,p.xz*0.61).xy*2.-1.;
	vec2 xy = texture(pits,p.xy*0.61).xy*2.-1.;
	vec3 bump = vec3(0.,yz.yx)*weights.x+vec3(xz.x,0.,xz.y)*weights.y+vec3(xy,0.)*weights.z;
	NORMAL = normalize(mat3(VIEW_MATRIX)*(n+(bump-n*dot(n,bump))*0.39));
}
