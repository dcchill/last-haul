shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// World, inspection, inventory bake and wearable instances share this shader.
// Vertex paint stores sRGB, UV2 stores linear roughness and conductor fraction.
uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool legacy_gear = false;
uniform bool shell = false;
uniform vec4 kit_color : source_color = vec4(0.);
uniform int print_index = 0;
uniform bool cover = false;
uniform bool dyed = false;
uniform bool leather = false;
uniform sampler2D dye : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#include "res://shaders/loot_wear.gdshaderinc"
uniform sampler2D fibre : filter_linear_mipmap, repeat_enable;
uniform sampler2D sewing : filter_linear_mipmap, repeat_disable;
uniform bool tailored = false;
uniform bool cut_panels = false;
uniform bool coated = false;
uniform bool chemlight = false;
uniform bool issued = false;
uniform int helmet = 0;
uniform vec3 drift = vec3(0.0);
instance uniform float layer_depth = 0.0;
varying vec3 local;
varying vec3 local_normal;

void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
	if (layer_depth > 0.) {
		VERTEX.z += layer_depth * (2.*smoothstep(-.084,.084,local.z)-1.);
	}
}

void fragment() {
	float code = legacy_gear ? (shell ? 0.0 : 1.0) : floor(COLOR.a * 8.0 + 0.5);
	float material = mod(code, 4.0);
	vec3 albedo = legacy_gear ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	if (dyed) {
		albedo = texture(dye,UV).rgb * COLOR.rgb;
	}
	if (code >= 4.0) {
		albedo = texture(artwork, UV).rgb;
		if (issued) {
			albedo *= pow(COLOR.rgb, vec3(2.2));
		}
	}
	vec3 w = surface_weights(local_normal);
	vec3 p = local * (material == 3.0 ? vec3(1.2,10.0,10.0) : vec3(6.0));
	vec4 stain = surface_sample(patina,local*2.02+drift,w);
	float metal = legacy_gear ? 0.0 : UV2.y;
	float rough = legacy_gear ? (shell || leather ? .53 : .79) : UV2.x;
	float ink = float(code>=4.0);
	float cloth = float(material==1.0);
	// Tint only woven stock and the outer H-series composite under its cover.
	// Exclude printed marks, hardware, rubber, lenses, the lining and retention.
	if (kit_color.a > .5 && code < 4. && (cover ?
			(material == 0. && metal < .01 && abs(rough-.64)<.008 && local.y > .105) :
			(cloth > .5 && COLOR.r > .25))) {
		vec3 fabric = kit_color.rgb;
		if (print_index > 0) {
			vec3 q = local * (print_index == 2 ? vec3(3.1,1.7,2.3) : vec3(1.9,3.6,2.7));
			if (print_index == 4) { q = floor(q*15.)/15.; }
			float c = surface_sample(patina,q,w).r;
			float edge = max(.015,fwidth(c));
			fabric *= mix(.42,1.,smoothstep(.44-edge,.44+edge,c));
			fabric *= mix(vec3(1.),vec3(1.65,1.43,1.26),smoothstep(.59-edge,.59+edge,c));
		}
		albedo = fabric * clamp(dot(albedo,vec3(.21,.72,.07))*6.3,.34,1.54);
		cloth = 1.;
		rough = .84;
	}
	float shell_cloth = cloth * float(helmet==0);
	float textile = shell_cloth * float(!leather && !coated);
	float wood = float(material==3.0);
	float polished = 1.0-smoothstep(.18,.31,rough);
	float weathering = (1.0-ink*.65)*(1.0-.60*polished);
	// The issue kit is still in service. Keep fine grit off wiped lenses and controls.
	if (issued) {
		weathering *= mix(.39,.68,cloth)*(1.0-.66*polished);
	}
	// Use a hemisphere test and the chart depth to exclude hidden layers and insides.
	vec3 panel = vec3(0.0);
	if (cut_panels) {
		// Fabric cuts have their own UV islands. Printed surfaces keep the artwork UVs.
		panel = (texture(sewing, UV).rgb-vec3(.5,.5,0.0)) * (1.0-ink) * cloth;
	} else if (tailored) {
		float span = float(textureSize(sewing,0).x)*.000625;
		float back = float(local_normal.z<0.0);
		vec2 coords = (local.xy+vec2(span*.5,.010))/span;
		vec4 map = texture(sewing,vec2(coords.x,(coords.y+back)*.5));
		float offset = abs((map.a-.5)*.64-local.z*(1.0-2.0*back));
		float mask = (1.0-smoothstep(.005,.018,offset))*smoothstep(.24,.8,abs(local_normal.z));
		panel = (map.rgb-vec3(.5,.5,0.0))*mask*(1.0-ink);
	}
	vec3 micro;
	float nap = 0.0;
	float wrinkle = 0.0;
	if (issued ? cloth > .5 : (tailored || legacy_gear)) {
		vec4 yarn = surface_sample(fibre,local*4.6+drift,w)-.5;
		nap = leather ? yarn.a : mix(yarn.r,yarn.g,.58);
		wrinkle = yarn.b;
		micro = yarn.arg;
	} else {
		micro = surface_sample(grain,p+drift,w).rgb - .5;
		if (issued) {
			panel = vec3(0.0);
		}
	}
	// Disturb the finish around changes in curvature, panel seams and the lower hem.
	float pixel = max(length(dFdx(local)),length(dFdy(local)));
	float bend = max(length(dFdx(local_normal)),length(dFdy(local_normal))) / max(.0001,pixel);
	float edge = smoothstep(12.0,135.0,bend)*(1.0-smoothstep(.002,.009,pixel));
	float hem = 1.0-smoothstep(.0,.092,local.y+(.5-stain.r)*.038);
	float contact = clamp(.11+hem*.56+edge*.46+panel.b*.65,0.0,1.0);
	float variation = stain.r-.5;
	float salt = stain.g;
	float chips = stain.b;
	float scratch = stain.a;
	float dust = clamp(salt*(.20+.73*contact)+chips*(.10+.37*contact)+.17*contact,0.0,.79)*weathering;
	float rub = (scratch*(.8-.60*cloth) + chips*(.12+.68*edge) + edge*max(0.0,variation)*.47)*weathering;
	float tooth = micro.r + micro.b*.45;
	float relief = tooth*mix(.265,.58,wood) + textile*(nap*.97+wrinkle*.32+micro.g*.34);
	if (issued) {
		relief *= 1.0-.76*polished;
		albedo *= mix(.8,1.04,cloth) * (1.0+.23*variation);
	}
	relief += float(leather)*nap*.68;
	albedo *= max(.17,1.0+relief+variation*(.47+.12*shell_cloth)*weathering
		+panel.r*1.89+wrinkle*.30*shell_cloth);
	albedo += vec3(.15,.122,.09)*smoothstep(.10,.34,panel.r);
	// Lower edges gather dried soil. Upper faces bleach, scuffed leather polishes.
	vec3 earth = mix(vec3(.095,.057,.029),vec3(.245,.184,.112),stain.r);
	albedo = mix(albedo,earth,dust*.83);
	albedo *= 1.0 - weathering*salt*(.13+.18*cloth);
	vec3 rubbed = mix(albedo*1.4+vec3(.09,.075,.06),vec3(.43,.41,.36),metal);
	rubbed = mix(rubbed,vec3(.31,.235,.145),cloth*.6);
	if (helmet!=0) {
		// Paint wears away in a broken strip around the rolled rim and at crown impacts.
		float radius = length(local.xz/vec2(.106,.120));
		float rim = smoothstep(.973,1.037,radius);
		float exposed = (stain.b*.77+scratch+max(0.0,stain.r-.51)*.6)
			*(.34+1.9*rim+.35*edge);
		float loss = smoothstep(.15,.56,exposed);
		vec3 substrate = helmet==2 ? mix(vec3(.078,.042,.021),vec3(.36,.344,.31),stain.r)
			: vec3(.063,.057,.047);
		albedo *= .90+.17*tooth+.10*stain.r;
		albedo = mix(albedo,substrate,loss);
		albedo += vec3(.125,.104,.08)*scratch*.65;
		rough = mix(rough,helmet==2 ? .37 : .82,loss);
		if (helmet==2) { metal = max(metal,loss*.82); }
		rub *= .24;
	}
	ALBEDO = mix(albedo,rubbed,clamp(rub,0.0,.84));
	if (chemlight && UV2.x < .075) {
		EMISSION = albedo * 1.35;
	}
	METALLIC = metal*(1.0-dust);
	ROUGHNESS = clamp(rough + .39*relief + variation*.19 + dust*.33 - rub*.24
		- edge*(.04+.09*float(leather)) + .08*panel.b,.09,.97);
	// Surface gradient in view space. The source is linear height, never sRGB.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy,NORMAL);
	vec3 b = cross(NORMAL,dx);
	float det = dot(dx,a);
	float height = relief * mix(.00016,.00049,cloth) + panel.g*.00135
		+ (stain.g*.00018-scratch*.00021-chips*.000115)*weathering + wrinkle*.00026*shell_cloth;
	NORMAL = normalize(NORMAL - sign(det) * (dFdx(height)*a+dFdy(height)*b) / max(abs(det),1e-12));
}
