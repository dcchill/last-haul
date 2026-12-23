shader_type spatial;
// The cast, open metal, lining, and flooring batches are unwrapped here in
// local metres, so a doorway or a slab cut never interrupts the grain.
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D base : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pack : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(.47,.49,.51);
uniform float pitch = 4.0;
uniform vec2 extent = vec2(8.0,8.0);
uniform float span = 2.35;
uniform float strength = .74;
uniform int stock = 0;
uniform bool photographic = false;
varying vec3 p;
varying vec3 n;
varying vec3 site;

void vertex(){
	p = VERTEX;
	n = NORMAL;
	site = NODE_POSITION_WORLD;
}

float hash2(vec2 v){
	vec3 s = fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
	s += dot(s, s.yzx + 33.33);
	return fract((s.x + s.y) * s.z);
}
void fragment(){
	bool flat_face = abs(n.y)>.69;
	bool end = abs(n.x)>.69;
	vec3 right = flat_face ? vec3(1,0,0) : (end ? vec3(0,0,1) : vec3(1,0,0));
	vec3 up = flat_face ? vec3(0,0,1) : vec3(0,1,0);
	vec2 uv = vec2(dot(p,right),dot(p,up));
	vec2 w = max(fwidth(uv),vec2(.0001));
	vec2 axis_uv = uv / span + site.xz*.157;
	vec3 scan = texture(base,axis_uv).rgb;
	vec2 normal = (texture(relief,axis_uv).rg*2.-1.)*strength;
	vec3 arm = texture(pack,axis_uv).rgb;
	vec2 patina_uv = uv + site.xz*.13;
	float patina = texture(aggregate,patina_uv*.128).g;
	float scuffs = texture(aggregate,patina_uv*vec2(.92,.67)).r;
	float abrasion = smoothstep(.31,.84,patina*.52+scuffs*.68);
	vec3 col = tint * (photographic ? scan*1.84 : mix(vec3(.04),scan,.96)*4.65);
	col *= mix(.68,1.17,abrasion);
	float rough = clamp(arm.g+.09*(scuffs-.5),.18,.92);
	float spec = .32;
	float metal = .0;
	float occlusion = arm.r;
	if(stock==0) {
		float outboard = step(.9,max(abs(p.x)/extent.x,abs(p.z)/extent.y)) * step(.1,dot(n.xz,p.xz));
		vec2 panel = uv/vec2(2.55,pitch*.5);
		vec2 f = fract(panel);
		vec2 edge = min(f,1.-f)*vec2(2.55,pitch*.5);
		vec2 joint = 1.-smoothstep(.005-w*.55,.013+w*.55,edge);
		float rain = texture(aggregate,patina_uv*vec2(.84,.065)).r;
		float runoff = smoothstep(.49,.82,1.-rain*.8+patina*.24) * (f.y*.57+.38);
		float bolt = length(abs(f-.5)*vec2(2.55,pitch*.5)-vec2(1.10,pitch*.25-.23));
		float tie = (1.-smoothstep(.013,.028+min(.022,w.x),bolt))*(1.-smoothstep(.026,.10,w.x));
		float waterline = (1.-smoothstep(0.,.96+patina*.6,p.y))*outboard;
		col *= (.83+.27*hash2(floor(panel)+site.xz))*(1.-.53*max(joint.x,joint.y)-.48*tie);
		float bleed = 1.-smoothstep(.018,.093+patina*.09,abs(edge.x-.175+.041*(scuffs-.5)));
		bleed *= outboard*smoothstep(.21,.25,(1.-f.y)*pitch*.5)*smoothstep(.12,.76,f.y)*smoothstep(.26,.65,patina+.33*rain);
		col *= (1.-.52*waterline-.45*runoff*outboard)*(vec3(1.)-bleed*vec3(.26,.41,.56));
		normal += joint*sign(f-.5)*.35;
		rough = .91-.23*runoff;
	} else if(stock==1 && flat_face) {
		// Trowelled screed, worn sealer and physical expansion cuts.
		vec2 joint = fract(uv / vec2(3.64,2.8));
		vec2 d = min(joint,1.-joint)*vec2(3.64,2.8);
		vec2 saw = 1.-smoothstep(.003-w*.45,.008+w*.65,d);
		col *= (.92+.14*hash2(floor(uv/vec2(3.64,2.8))))*(1.-.54*max(saw.x,saw.y));
		if(photographic){
			col *= 1.97;
		}
		rough = mix(.44,.84,abrasion);
		normal += saw*sign(joint-.5)*.41;
	} else if(stock==3 || stock==4){
		bool panel = stock==4;
		vec2 size = panel ? vec2(1.24,4.) : vec2(3.9,.186);
		vec2 f = fract(uv/size);
		vec2 edge = min(f,1.-f)*size;
		vec2 seal = 1.-smoothstep(.0015-w*.48,.0048+w*.52,edge);
		col *= (1.-.53*max(seal.x,seal.y))*(.91+.15*hash2(floor(uv/size)));
		normal += .29*seal*sign(f-.5);
		if(panel){
			float top = 1.-smoothstep(.95,1.,abs(f.y-.5)*2.);
			col *= .64+.36*top;
			rough = .64;
		}
	} else if(stock==5) {
		vec2 thread = floor(uv*64.);
		col *= .9+.18*hash2(thread);
		rough = .89;
	} else if(stock==6) {
		rough = .36+.28*abrasion;
	} else if(stock==7) {
		metal = min(.71,arm.b*.45+.08+smoothstep(.65,.89,scuffs)*.32);
		rough = clamp(.71*arm.g+.12+.11*patina,.27,.76);
		spec = .46;
	}
	vec3 perturbed = right*normal.x+up*normal.y;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX*MODEL_MATRIX)*(perturbed-n*dot(perturbed,n)));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	AO = occlusion;
	ALBEDO = col;
}
