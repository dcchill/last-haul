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
uniform vec3 boots : source_color;
uniform bool tinted_boots;
uniform bool high_boot;
uniform bool workwear;
uniform vec4 yoke_color : source_color;
uniform int yoke_print;
uniform bool sleeve;
uniform bool jacket;
uniform bool harness;
uniform bool pack;
uniform bool gloved;
uniform bool pile;
varying float depth_m;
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

// The calf extends to 248 mm in the A pose. Hands start beyond 380 mm.
bool trousers(vec2 p) {
	return !view_arms && p.y > .22 && p.y < .99 && abs(p.x) < .30;
}

float wrist(vec2 p) {
	return p.y - (gloved ? .974 : 1.008) - (abs(p.x)-.425)*.65;
}

float baffle(vec2 p) {
	return (p.y-1.028+.22*p.x*p.x)*9.5;
}

void vertex() {
	depth_m = CUSTOM0.x;
	float y = UV2.y;
	float a = arm(UV2);
	float cuff = wrist(UV2);
	// Compression travels with the sleeve in bind space. Insulation loft
	// catches at the elbow, thin shells gather into shorter creases.
	float bend = sin(cuff*68.+CUSTOM0.x*18.);
	float gather = sin(cuff*143.+CUSTOM0.x*32.+bend*1.8);
	float roll = (bend*.003+gather*.0035)*smoothstep(.0,.055,cuff);
	float fullness = mix(.4,1.,a) * (1.-.68*smoothstep(1.34,1.52,y));
	// Fill the inset below the short sleeve, tapering back toward the glove.
	fullness += a*.40*smoothstep(.12,.28,cuff)*(1.-smoothstep(.35,.46,cuff));
	// Field trousers have a double front and a gathered cuff above the boot.
	if (!view_arms && high_boot && y < .224) {
		VERTEX += NORMAL * .006*smoothstep(.09,.18,y);
	}
	if (trousers(UV2) && y < .94) {
		if (workwear) { VERTEX += NORMAL*.005*smoothstep(.24,.35,y); }
		float knee = 1.-smoothstep(.082,.136,abs(y-.505));
		float gusset = smoothstep(.56,.67,y)*(1.-smoothstep(.78,.88,y));
		float hem = 1.-smoothstep(.02,.067,abs(y-.304));
		float outer = smoothstep(.095,.17,abs(UV2.x));
		VERTEX += NORMAL * (.009*knee*smoothstep(.0,.75,NORMAL.z) + .004*gusset*outer
			+ knee*.004*sin(y*115.+UV2.x*26.) + hem*(.008+.003*sin(y*142.+VERTEX.x*34.)));
	}
	if (sleeve) {
		float edge = smoothstep(-.006,.012,cuff);
		float rib = 1.-smoothstep(.047,.06,cuff);
		fullness *= 1.-.46*rib*a;
		float pressure = harness ? 1. : (pack ? 1.-smoothstep(-.04,.01,depth_m) : 0.);
		float chest = smoothstep(1.07,1.18,y)*(1.-smoothstep(.15,.216,abs(UV2.x)));
		fullness *= 1.-pressure*chest*.68;
		// A turned hem and a raised, padded storm flap on the parka.
		if (jacket && !view_arms) {
			fullness += .27*(1.-smoothstep(.002,.014,abs(y-1.027)))*(1.-a);
			if (loft > .018) {
				float puff = .5-.5*cos(baffle(UV2)*6.283185);
				fullness += puff*.32*(1.-a)*smoothstep(.022,.046,abs(UV2.x))*(1.-pressure*chest);
			}
			fullness += .22*smoothstep(.035,.08,depth_m)*(1.-smoothstep(.018,.024,abs(UV2.x)));
		}
		float body = smoothstep(.965,1.03,y) * (1.-smoothstep(1.47,1.53,y));
		// Bridge the short shirt lip with a continuous radial sleeve normal.
		float bridge = view_arms ? 0. : smoothstep(1.16,1.25,y)*(1.-smoothstep(1.32,1.39,y))*a;
		vec3 radial = vec3(sign(UV2.x),.69,0.)*(abs(UV2.x)-.284+.69*(y-1.29));
		radial.z = depth_m+.036;
		radial /= max(.001,length(radial));
		vec3 out_dir = mix(NORMAL,radial,bridge);
		NORMAL = normalize(mix(NORMAL,radial,.84*bridge));
		VERTEX += out_dir * (loft * fullness + roll * a * .55 + .008*bridge) * mix(body,edge,a);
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
	float cuff = wrist(UV2);
	// Follow the scoop of the undershirt instead of a straight cut through the neck.
	float neck = 1.465 + .082 * smoothstep(.0,.143,x);
	bool leg = trousers(UV2);
	if (tinted_boots && !view_arms && y < .22 && y > .04) {
		float upper = smoothstep(.04,.073,y)*(1.-smoothstep(.208,.22,y));
		float leather = clamp(dot(base,vec3(.22,.7,.08))*18.,.23,1.52);
		float grain = dye_noise(UV*113.);
		float collar = high_boot ? .183 : .144;
		float welt = 1.-smoothstep(.001,.004,abs(y-collar));
		ALBEDO = mix(base,boots*leather*(.79+.31*grain+.18*welt),upper*(1.-smoothstep(.1,.33,orm.b)));
	}
	bool torso = !view_arms && y >= .99 && y < neck;
	bool long_arm = sleeve && a > .5 && cuff > .0;
	if ((leg && tinted_legs) || (torso && (a < .5 || y > 1.32)) || long_arm) {
		vec3 tint = leg ? pants : top;
		int print_id = leg ? leg_print : top_print;
		if (!leg && jacket && yoke_color.a > .5 && (y > 1.405-.17*x || (long_arm && cuff>.30))) {
			tint = yoke_color.rgb;
			print_id = yoke_print;
		}
		float light = dot(base,vec3(.21,.72,.07));
		// Keep the original shadowing in the folds. Sleeves cover exposed arms.
		float value = clamp(sqrt(light) * 5.6,.28,1.75);
		if (long_arm) {
			// The underlying skin and short sleeve have different exposure.
			float cover = view_arms ? 1. : smoothstep(.183,.22,x)*(1.-smoothstep(1.36,1.44,y));
			value = mix(value,.93+.13*smoothstep(.0,.35,light),cover);
			NORMAL_MAP_DEPTH = mix(1.,.18,cover);
		}
		vec2 cloth = UV*63.;
		float fade = dye_noise(cloth);
		vec3 dye = tint * (.84 + .26*fade);
		if (print_id > 0) {
			vec2 q = print_id == 1 ? cloth*vec2(.61,1.25) : cloth*vec2(1.4,.66);
			if (print_id == 4) { q = floor(q*2.8)/2.8; }
			if (print_id == 3 || print_id == 5) { q *= vec2(1.7,.73); }
			float m = dye_noise(q*.51)*.55 + dye_noise(q*1.42)*.3 + dye_noise(q*4.3)*.15;
			float edge = max(.012, fwidth(m));
			dye *= mix(vec3(.33,.39,.39),vec3(1.),smoothstep(.42-edge,.42+edge,m));
			dye = mix(dye,tint*vec3(1.89,1.52,1.16),smoothstep(.57-edge,.57+edge,m));
			dye *= 1.-.54*smoothstep(.71-edge,.71+edge,m);
		}
		if (leg) {
			float panel = max(abs(y-.505)-.10+.13*abs(x-.105),-.044-depth_m);
			dye *= mix(.84,1.,smoothstep(-.002,.002,panel));
			// Follow the pocket mouth and taper the ends toward the bellows.
			float flap = abs(y-.752+.14*depth_m);
			float side = smoothstep(.168,.202,x)*(1.-smoothstep(.055,.081,abs(depth_m-.012)));
			float welt = abs(flap-.018);
			dye *= 1.+side*(.21*(1.-smoothstep(.0006,.0018,welt))-.18*(1.-smoothstep(.002,.006,welt)));
			float grain = dye_noise(vec2(depth_m*38.,y*74.));
			dye *= 1.-(.14+.18*grain)*(1.-smoothstep(.23,.35,y));
			dye *= 1.-.13*side*(1.-smoothstep(.019,.024,flap));
			dye *= .74+.26*smoothstep(.29,.36,y);
			dye *= 1.+.30*(1.-smoothstep(.0007,.002,abs(panel)));
			dye *= mix(.57,1.,smoothstep(.245,.282,y));
		}
		if (!leg && jacket && !view_arms) {
			// Reinforced shoulder yoke, narrow placket and worn seam edge.
			float seam = abs(y-1.405+.17*x);
			float yoke = smoothstep(-.003,.003,y-1.405+.17*x);
			yoke = max(yoke, smoothstep(.18,.22,x)*smoothstep(.17,.43,cuff));
			float front = smoothstep(.02,.06,depth_m);
			float width = loft>.018 ? .021 : .012;
			float placket = front*(1.-smoothstep(width,width+.003,x));
			dye *= 1.-.28*max(yoke,placket);
			dye *= 1.-front*.52*(1.-smoothstep(.001,.003,x));
			dye *= 1.+.32*(1.-smoothstep(.0007,.002,seam));
			if (loft > .018 && !long_arm) {
				float row = fract(baffle(UV2));
				float stitch = min(row,1.-row);
				float exposed = (1.-placket)*(1.-yoke);
				dye *= 1.-.32*exposed*(1.-smoothstep(.005,.046,stitch));
				NORMAL_MAP.y += .12*exposed*sin(row*6.283185);
			} else if (!long_arm && !pile) {
				// Slanted, taped hand warmer opening with a raised outer lip.
				float slit = x-.115+.24*(y-1.17);
				float tape = front*(1.-smoothstep(.071,.076,abs(y-1.17)));
				dye *= 1.-tape*(.26*(1.-smoothstep(.009,.012,abs(slit)))+.45*(1.-smoothstep(.001,.003,abs(slit))));
				dye *= 1.+.25*tape*(1.-smoothstep(.0008,.002,abs(slit-.008)));
			}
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
			float rib = sin(depth_m*980.+x*475.);
			dye = tint * (.49+.045*rib);
			NORMAL_MAP.xy += vec2(.035,-.017)*rib;
			dye *= .75+.25*smoothstep(.001,.005,abs(cuff-.043));
			if (abs(cuff-.05) < .0016) { dye *= 1.8; }
		}
		vec3 weave = texture(fibre, UV*(view_arms ? 6. : 13.)).rgb-.5;
		if (pile && !leg) {
			dye *= .97+.15*weave.r;
			SPECULAR = .16;
		}
		dye *= 1.+dot(weave,vec3(.23,.32,.14));
		NORMAL_MAP.xy += weave.rg*.18;
		float mask = (leg || view_arms || long_arm) ? 1. : smoothstep(.99,1.002,y)*(1.-smoothstep(neck-.006,neck,y));
		ALBEDO = mix(base,dye*value,.985*mask);
		ROUGHNESS = clamp(.89-.12*fade-(leg ? 0. : sheen),.46,.95);
		METALLIC = 0.;
	}
}
