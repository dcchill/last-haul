// Woodlands. Ground tiles and road ribbons share world projection and the surveyed feature mask.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/regional_clouds.gdshaderinc"

uniform sampler2D features : filter_linear_mipmap, repeat_disable;
uniform sampler2D frost : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 feature_origin;
uniform vec2 feature_size;
uniform int ribbon = 0; // 1 paved, 2 gravel
uniform float rain = 0.0;
uniform sampler2D creek : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D creek_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D creek_orm : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying vec3 up;

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}

#include "res://shaders/cove_market_ground.gdshaderinc"
#include "res://shaders/cove_recovery.gdshaderinc"

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	up = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment(){
	vec2 p = world.xz;
	vec3 n = normalize(up);
	float dist = length(world - CAMERA_POSITION_WORLD);
	float macro = noise(p*.044)*.54+noise(p*.19)*.31+noise(p*.65)*.15;
	float grain = noise(p*2.1);
	vec3 mask = texture(features,(p-feature_origin)/feature_size).rgb;
	float edge = (.5-mask.r)*32.0 + (grain-.5)*.41;
	float bank = (.5-mask.g)*32.0;
	float wet = 1.0-smoothstep(-.4,3.4,bank + macro*1.4);
	float rock = smoothstep(.08,.27,1.0-n.y+(macro-.5)*.21);
	float forest = COLOR.r;
	float yard = ribbon == 0 ? COLOR.g + (macro-.5)*.15 + (grain-.5)*.028 : 0.;
	float canopy = smoothstep(172.0,430.0,dist);
	vec3 col = mix(vec3(.073,.094,.041),vec3(.033,.046,.025),forest) * (.51+macro);
	vec2 tangent_n = vec2(0.0);
	vec2 ar = vec2(1.0,.88);
	col = mix(col,vec3(.106,.103,.088)*(.57+macro),rock);
	// Edge erosion uses across-ribbon coordinates. The mask continues beyond streamed solids.
	col = mix(col,vec3(.18,.147,.108),canopy*smoothstep(.38,.65,yard));
	// Blue measures the signed distance to paved edges alone. A logging
	// road must never reveal asphalt beneath its broken outside course.
	float sealed = ribbon==0 ? smoothstep(.43,.53,mask.b) : float(ribbon==1);
	float pave = 1.0-smoothstep(-.93,.23,edge);
	if(ribbon>0){
		float shoulder = abs(UV.x*2.0-1.0);
		pave = 1.0-smoothstep(.88,1.01,shoulder+(grain-.5)*.12);
		if (shoulder > .978+grain*.044) discard;
	}
	col = mix(col,mix(vec3(.17,.141,.098),vec3(.065,.071,.08),sealed),pave*canopy);
	if(dist<430.){
		field_surface(world,n,UV,edge,yard,forest,wet,macro,grain,sealed,dist,col,tangent_n,ar,pave);
	}
	market_ground(p,col,tangent_n,ar);
	float moisture = clamp(wet*.71+rain*(.44+.42*macro)+smoothstep(.56,.81,macro)*.36+.12*forest*(1.-pave),0.0,1.0);
	col *= (.70+macro*.57)*(.78+.4*noise(p*.009));
	ALBEDO = col*(1.0-moisture*.42)*cloud_shadow(world);
	ROUGHNESS = mix(clamp(ar.y,.48,.99),mix(.52,.28,max(wet,pave)),moisture);
	AO = ar.x;
	SPECULAR = mix(.115,.34,max(pave*sealed,moisture));
	vec3 bump = vec3(tangent_n.x,0.0,-tangent_n.y);
	NORMAL = normalize(mat3(VIEW_MATRIX)*(n+(bump-n*dot(n,bump))*(1.0-smoothstep(25.,110.,dist))));
}
