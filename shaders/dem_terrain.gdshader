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
uniform sampler2D duff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D sward : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sward_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sward_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D shale : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shale_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shale_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D creek : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D creek_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D creek_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trackbed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trackbed_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trackbed_orm : filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec3 col = mix(vec3(.107,.119,.076),vec3(.028,.05,.037),forest) * (.51+macro);
	vec2 tangent_n = vec2(0.0);
	vec2 ar = vec2(1.0,.88);
	if (dist < 430.0) {
		vec2 q = p*.34;
		vec2 side = q;
		vec3 soil = texture(earth,side).rgb;
		vec3 litter = texture(duff,q*.87).rgb;
		vec3 meadow = texture(sward,q*.67).rgb;
		float mulch = smoothstep(.27,.62,macro+.18*forest+soil.r*.86-.09);
		float worn = max(smoothstep(.23,.49,yard),max(1.0-smoothstep(.1,1.95,edge+macro*.76),wet));
		// On the forest floor water collects in the low patches of
		// duff. Break up the repeated 3 m leaf print with smaller mattes
		// of dry litter and let gravel show in the drainage slots.
		float hollow = smoothstep(.28,.71,noise(p*.16)+.23*wet);
		float leaves = smoothstep(.28,.68,mulch+litter.g*.56-.17*hollow);
		vec2 sweep = vec2(-p.y,p.x)*.49;
		float windrow = forest*smoothstep(.39,.74,macro+.42*litter.r-.24*hollow);
		litter = mix(litter,texture(duff,sweep).rgb*vec3(1.29,1.13,.94),windrow);
		vec3 base = mix(meadow*vec3(.49,.78,.54),litter*vec3(.63,.76,.71),forest);
		vec3 land = mix(soil*1.06,base,leaves*(1.0-worn));
		vec2 nm = mix(texture(sward_n,q*.67).xy,texture(duff_n,q*.87).xy,forest);
		vec2 orm = mix(texture(sward_orm,q*.67).rg,texture(duff_orm,q*.87).rg,forest);
		vec2 turned = texture(duff_n,sweep).xy;
		nm = mix(nm,vec2(1.-turned.y,turned.x),windrow);
		orm = mix(orm,texture(duff_orm,sweep).rg,windrow);
		nm = mix(texture(earth_n,side).xy,nm,leaves*(1.0-worn));
		orm = mix(texture(earth_orm,side).rg,orm,leaves*(1.0-worn));
		float deposits = 1.-smoothstep(1.45,4.1,bank+(macro-.4)*1.93);
		float shingle = 1.-smoothstep(.04,1.67,edge+(macro-.46)*1.56);
		float ruts = smoothstep(.4,.6,yard)*(.54+.32*grain+.45*(noise(p*.27)-.5));
		shingle = max(shingle,ruts);
		vec3 stone = texture(gravel,side*1.48).rgb * vec3(.54,.53,.48);
		if (rock>0.0){
			// Project each bank on its bedding plane. Never sample world Y
			// with a varying scale, which stretches the flanks of ridges.
			vec2 face = abs(n.x)>abs(n.z) ? vec2(p.y,-world.y) : vec2(p.x,-world.y);
			face *= .32;
			land = mix(land,texture(shale,face).rgb*.63,rock);
			nm = mix(nm,texture(shale_n,face).xy,rock);
			orm = mix(orm,texture(shale_orm,face).rg,rock);
		}
		if (deposits>0.0){
			vec2 bed = p*.61;
			land = mix(land,texture(creek,bed).rgb*vec3(1.33,1.22,1.1),deposits);
			nm = mix(nm,texture(creek_n,bed).xy,deposits);
			orm = mix(orm,texture(creek_orm,bed).rg,deposits);
		}
		land = mix(land,stone,shingle);
		nm = mix(nm,texture(gravel_n,side*1.48).xy,shingle);
		orm = mix(orm,texture(gravel_orm,side*1.48).rg,shingle);
		if(yard>.27) {
			float clay = smoothstep(.25,.61,yard)*smoothstep(.23,.69,macro+grain*.22);
			float rut = 1.-smoothstep(.013,.061,abs(yard-.64));
			float wear = smoothstep(.26,.62,yard+grain*.09);
			land = mix(land,texture(trackbed,p*.29).rgb*vec3(.67,.92,1.24),wear);
			nm = mix(nm,texture(trackbed_n,p*.29).xy,wear);
			orm = mix(orm,texture(trackbed_orm,p*.29).rg,wear);
			land *= .93+noise(p*.092)*.23-clay*.19-rut*.26;
		}
		col = mix(land,col,canopy);
		ar = mix(orm,ar,canopy);
		tangent_n = (nm*2.0-1.0)*.76;
	}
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
	if(pave>.0){
		vec2 q = p*.333;
		vec3 color = texture(asphalt,q).rgb*vec3(.81,.81,.804);
		vec2 norm = texture(asphalt_n,q).xy;
		vec2 orm = texture(asphalt_orm,q).rg;
		float track = abs(abs(UV.x-.5)-.26);
		if(sealed<1.){
			vec2 fines = p*.51;
			float tire = ribbon==2 ? 1.-smoothstep(.029,.131,track+.035*(grain-.5)) : 0.;
			float loose = clamp(.47+.68*(macro-.5)+.38*(grain-.5)-.44*tire+
				.28*smoothstep(-.79,.18,edge),.02,.95);
			vec3 dirt = texture(trackbed,q).rgb*vec3(.386,.603,.769);
			vec3 aggregate = texture(gravel,fines).rgb*vec3(.47,.459,.422);
			vec2 rut_n = mix(texture(trackbed_n,q).xy,texture(gravel_n,fines).xy,loose);
			vec2 rut_arm = mix(texture(trackbed_orm,q).rg,texture(gravel_orm,fines).rg,loose);
			color = mix(mix(dirt,aggregate,loose)*(1.-.22*tire),color,sealed);
			norm = mix(rut_n,norm,sealed);
			orm = mix(vec2(rut_arm.x,max(.76-.09*tire,rut_arm.y)),orm,sealed);
		}
		float stripe = (1.0-smoothstep(.005,.0085,abs(UV.x-.5)))*smoothstep(.34,.74,grain+macro*.19);
		if(ribbon==1) {
			float cracks = texture(frost,p*.119).r * smoothstep(.23,.54,macro);
			float grit = texture(gravel,p*.51).r;
			float worn = smoothstep(.30,.54,abs(UV.x-.5)+grit*.12);
			float tar = smoothstep(.45,.61,grain*.21+macro*.7+grit*.18);
			color *= (.57+.46*tar+grit*.35);
			color = mix(color,vec3(.44,.32,.11),stripe*.62);
			color = mix(color,texture(earth,p*.52).rgb*1.1,worn*(.22+grain*.74));
			color *= (1.-cracks*.87);
			orm.y *= 1.-tar*.31;
		}
		if(ribbon>0) color *= .77+.23*smoothstep(.02,.09,track);
		col = mix(col,color,pave);
		tangent_n = mix(tangent_n,(norm*2.0-1.0)*.68,pave);
		ar = mix(ar,orm,pave);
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
