shader_type spatial;
// UV2 stores bind-pose metres. The cloth, seam tape and cuffs follow the
// existing skin weights through every pose. UV remains the authored PBR atlas.
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic;
uniform sampler2D fibre : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color;
uniform vec3 pants : source_color;
uniform bool view_arms;
uniform bool tinted_legs;
uniform bool sleeve;
uniform bool jacket;
uniform float loft;
uniform float sheen;
uniform int top_print;
uniform int leg_print;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	p3 += dot(p3,p3.yzx + 33.33);
	return fract((p3.x + p3.y)*p3.z);
}

float dye_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),f.x),f.y);
}

float arm(vec2 p) {
	return view_arms ? 1. : smoothstep(.175,.213,abs(p.x));
}

void vertex() {
	float y = UV2.y;
	float a = arm(UV2);
	float cuff = y - .98 - (abs(UV2.x)-.425)*.65;
	// Compression travels with the sleeve in bind space. Insulation loft
	// catches at the elbow, thin shells gather into shorter creases.
	float bend = sin(cuff*68.+VERTEX.z*18.);
	float gather = sin(cuff*143.+VERTEX.z*32.+bend*1.8);
	float roll = (bend*.003+gather*.0035)*smoothstep(.0,.055,cuff);
	float fullness = mix(.3,1.,a);
	// Field trousers have a double front and a gathered cuff above the boot.
	if (!view_arms && tinted_legs && y < .94 && y > .22 && abs(UV2.x) < .22) {
		float knee = 1.-smoothstep(.082,.136,abs(y-.505));
		float gusset = smoothstep(.56,.67,y)*(1.-smoothstep(.78,.88,y));
		float hem = 1.-smoothstep(.02,.067,abs(y-.304));
		float outer = smoothstep(.095,.17,abs(UV2.x));
		VERTEX += NORMAL * (.009*knee*smoothstep(.0,.75,NORMAL.z) + .012*gusset*outer
			+ knee*.004*sin(y*115.+UV2.x*26.) + hem*(.008+.003*sin(y*142.+VERTEX.x*34.)));
	}
	if (sleeve) {
		float edge = smoothstep(.0,.045,cuff);
		float body = smoothstep(.965,1.03,y) * (1.-smoothstep(1.47,1.53,y));
		VERTEX += NORMAL * (loft * fullness + roll * a) * mix(body,edge,a);
	}
}

void fragment() {
	vec3 base = texture(base_map,UV).rgb;
	vec3 orm = texture(orm_map,UV).rgb;
	NORMAL_MAP = texture(normal_map,UV).rgb;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	SPECULAR = .26;
	ALBEDO = base;
	float x = abs(UV2.x);
	float y = UV2.y;
	float a = arm(UV2);
	float cuff = y - .98 - (x-.425)*.65;
	bool leg = !view_arms && y < .99 && y > .22 && x < .22;
	bool torso = !view_arms && y >= .99 && y < 1.515 && (x > .08 || y < 1.465 + x*.5);
	bool long_arm = sleeve && a > .5 && cuff > .0;
	if ((leg && tinted_legs) || (torso && (a < .5 || y > 1.32 || sleeve)) || long_arm) {
		vec3 tint = leg ? pants : top;
		int print_id = leg ? leg_print : top_print;
		float light = dot(base,vec3(.21,.72,.07));
		// Keep the original shadowing in the folds. Sleeves cover exposed arms.
		float value = clamp(sqrt(light) * 5.6,.28,1.75);
		if (long_arm && y < 1.32) {
			value = clamp(.6 + light*1.9,.68,1.15);
			NORMAL_MAP_DEPTH = .32;
		}
		vec2 cloth = UV*63.;
		float fade = dye_noise(cloth);
		vec3 dye = tint * (.84 + .26*fade);
		if (print_id > 0) {
			vec2 q = print_id == 1 ? cloth*vec2(.61,1.25) : cloth*vec2(1.4,.66);
			float m = dye_noise(q*.51)*.55 + dye_noise(q*1.42)*.3 + dye_noise(q*4.3)*.15;
			float edge = max(.012, fwidth(m));
			dye *= mix(vec3(.33,.39,.39),vec3(1.),smoothstep(.42-edge,.42+edge,m));
			dye = mix(dye,tint*vec3(1.89,1.52,1.16),smoothstep(.57-edge,.57+edge,m));
			dye *= 1.-.54*smoothstep(.71-edge,.71+edge,m);
		}
		if (leg) {
			float panel = abs(y-.505)-.10+.13*abs(x-.105);
			if (panel < .0) { dye *= .71; }
			float flap = abs(y-.76+.14*x);
			dye *= 1.-.28*smoothstep(.12,.16,x)*(1.-smoothstep(.019,.024,flap));
			dye *= .74+.26*smoothstep(.29,.36,y);
			dye *= 1.+.30*(1.-smoothstep(.0007,.002,abs(panel)));
			dye *= mix(.57,1.,smoothstep(.245,.282,y));
		}
		if (!leg && jacket && !view_arms) {
			// Reinforced shoulder yoke, narrow placket and worn seam edge.
			float seam = abs(y-1.405+.17*x);
			if (y > 1.405-.17*x || x<.015) { dye *= .64; }
			dye *= 1.+.32*(1.-smoothstep(.0007,.002,seam));
		}
		if (long_arm) {
			float fold = cuff*108.+4.*fade+sin(cuff*57.+x*31.)*1.9;
			float relief = sin(fold)*.65+sin(fold*1.86)*.35;
			float gathered = 1.-smoothstep(.06,.28,abs(cuff-.17));
			dye *= 1.+.22*relief*gathered;
			NORMAL_MAP.xy += vec2(.07,.17)*cos(fold)*gathered;
			float binding = abs(cuff-.30+.1*x);
			dye *= .67+.33*smoothstep(.002,.005,binding);
			if (loft>.018) {
				float quilt = abs(fract((cuff+.18*x)*10.)-.5);
				dye *= .64+.36*smoothstep(.0,.072,quilt);
			}
		}
		if (long_arm && cuff < .055) {
			dye = tint * (.46+.06*sin(cuff*780.));
			if (abs(cuff-.05) < .0016) { dye *= 1.8; }
		}
		vec3 weave = texture(fibre, UV*13.).rgb-.5;
		dye *= 1.+dot(weave,vec3(.23,.32,.14));
		NORMAL_MAP.xy += weave.rg*.18;
		ALBEDO = mix(dye*value,base,.022);
		ROUGHNESS = clamp(.89-.12*fade-(leg ? 0. : sheen),.46,.95);
		METALLIC = 0.;
	}
}
