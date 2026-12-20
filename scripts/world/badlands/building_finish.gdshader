// Local metres keep masonry beds level around each opening, including
// wedges above the lintels. Shared source maps use the PbrLib packing.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/psx.gdshaderinc"

uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 paint : source_color;
uniform vec4 accent : source_color;
uniform int finish;
uniform float repeats;

const int EARTH = 0;
const int LAP = 1;
const int BATTEN = 2;
const int BRICK = 3;
const int BLOCK = 4;
const int ENAMEL = 5;
const int SHEET = 6;
const int PLASTER = 7;
const int SHINGLE = 8;
const int SEAM = 9;
const int FLOORBOARDS = 10;
const int TILE = 11;
const int SCREED = 12;
const int FELT = 13;
const int BEADBOARD = 14;
const int WALLPAPER = 15;

varying vec3 pos;
varying vec3 face;
varying flat vec2 offset;
varying mat3 to_view;

void vertex() {
	pos = VERTEX;
	face = NORMAL;
	to_view = mat3(MODELVIEW_MATRIX);
	offset = fract(MODEL_MATRIX[3].xz * vec2(.3791, .7117));
}

float random_unit(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1321, .1649, .1257));
	a += dot(a, a.zxy + 19.19);
	return fract((a.x + a.y) * a.z);
}

// Widths are specified in metres. Filter both sides of every lap, bead
// and joint over the pixel footprint before fading unresolved courses.
float band(float x, float width, float px) {
	return smoothstep(-width-px, -width+px, x) - smoothstep(width-px, width+px, x);
}

float joint(float x, float pitch) {
	return (fract(x / pitch + .5) - .5) * pitch;
}

void fragment() {
	bool flat_face = abs(face.y) > .62;
	vec3 u = flat_face || abs(face.z) > .55 ? vec3(1.,0.,0.) : vec3(0.,0.,1.);
	vec3 v = flat_face ? vec3(0.,0.,-1.) : vec3(0.,1.,0.);
	vec2 p = vec2(dot(pos,u), dot(pos,v));
	vec2 px = max(.56 * fwidth(p), vec2(.0002));
	vec2 uv = p * vec2(1.,-1.) * repeats + offset;
	bool upright = finish == BATTEN || finish == BEADBOARD;
	if (upright) {
		uv = vec2(-uv.y,uv.x);
	}
	if (finish == BRICK || finish == TILE || finish == ENAMEL) {
		uv.y -= offset.y;
	}
	vec3 grain = 2. * texture(albedo_tex, uv).rgb;
	vec3 orm = texture(orm_tex, uv).rgb;
	vec2 bump = texture(normal_tex, uv).rg * 2. - 1.;
	if (upright) {
		bump = vec2(-bump.y,bump.x);
	}
	vec3 worn = texture(wear_tex,p * .81 + offset).rgb;
	float stains = texture(wear_tex,p * vec2(.225,.143) - offset).b;
	float run = texture(wear_tex,p * vec2(.58,.065) + offset.yx).b;
	float foot = 1.-smoothstep(.28,1.17,pos.y + (stains-.5)*.56);
	float fade = .028 + .105 * smoothstep(.27,.91,stains);
	vec3 col = paint.rgb;
	float rough = orm.g;
	float metal = 0.;
	float ao = orm.r;
	float shade = 1.;

	if (finish == BEADBOARD || finish == WALLPAPER) {
		// Keep paper clear of ceilings. On the lower timber panels,
		// the grain, tongue joint and rubbed bead all run vertically.
		if (flat_face) {
			grain = mix(vec3(1.),grain,.16);
			bump *= .14;
		} else if (finish == BEADBOARD) {
			float board = 1.-smoothstep(.983-px.y,.983+px.y,p.y);
			float cap = band(p.y-.966,.033,px.y);
			float line = joint(p.x,.107);
			float groove = band(line,.003,px.x);
			float id = random_unit(vec2(floor(p.x/.107),offset.y));
			col = mix(col,accent.rgb*(.91+id*.18),board);
			shade -= board*(.43*groove+.2*cap);
			bump = bump*board*.47 + vec2(sign(line)*groove*board,sign(p.y-.966)*cap)*.31;
			grain = mix(vec3(1.),grain,.1+.9*board);
			grain *= 1.-foot*worn.r*.24;
		} else {
			float dx = abs(joint(p.x,.184));
			float dy = abs(joint(p.y,.234));
			float stripe = band(dx-.067,.006,px.x)+band(dx-.081,.0016,px.x);
			float diamond = band(dx+dy*.49-.044,.004,px.x+px.y*.49);
			float print_mask = .37*stripe+.43*diamond+.29*band(dx+dy*.49,.023,px.x+px.y*.49);
			col = mix(col,accent.rgb,print_mask*(.7+.29*stains)*(1.-smoothstep(.012,.04,px.x)));
			shade -= .14*band(joint(p.x,.552),.0018,px.x)+.11*foot*worn.r;
			bump *= .36;
		}
		rough = finish==BEADBOARD ? .62+.24*stains : .89;
	} else if (finish == EARTH || finish == PLASTER) {
		// Hand floated lime over local earth. At the water table the
		// thin coat powders off and exposes a rough, darker substrate.
		float erosion = .53 * stains + .34 * worn.b + .13 * run;
		float clay = 1.-smoothstep(.09,.24,erosion - foot*.14);
		if (finish == EARTH) {
			col = mix(col, accent.rgb, clay*.87);
			col *= .78 + .34*stains + .10*run;
			bump *= .66 + .36*clay;
			rough = .93;
		} else {
			bump *= .48;
			rough = .83;
			if (!flat_face) {
				// Hand grime at the dado and abrasion just above the skirting.
				float scuff = max(.82*foot,.43*band(pos.y-1.03,.15,px.y));
				col *= .97+.059*stains;
				float dado = 1.-smoothstep(1.07-px.y,1.07+px.y,p.y);
				col = mix(col,accent.rgb,dado);
				shade -= .22*band(p.y-1.073,.013,px.y) * step(.01,length(paint.rgb-accent.rgb));
				shade -= scuff*(.33*worn.r+.13*(1.-stains))+.07*(1.-run);
			}
		}
	} else if (finish == LAP || finish == BATTEN || finish == FLOORBOARDS) {
		bool floorboard = finish == FLOORBOARDS;
		float pitch = upright ? .303 : (floorboard ? .149 : .177);
		float axis = upright ? p.x : p.y;
		float along = upright ? p.y : p.x;
		float span = upright ? px.x : px.y;
		float row = floor(axis/pitch);
		float step_y = joint(axis,pitch);
		float id = random_unit(vec2(row,offset.x));
		float end = joint(along + 7.3*id, floorboard ? 1.92 : 3.66);
		float near = 1.-smoothstep(.028,.092,span);
		float nails = band(joint(along,.608),.0035,px.x)*band(step_y-.025,.0035,span);
		float gap = band(step_y,.0026,span);
		float rim = band(step_y-.003,.0018,span)-band(step_y+.003,.0018,span);
		float bevel = .2*rim;
		if (upright) {
			float batten = band(step_y,.028,span);
			shade -= .45*band(step_y-.033,.006,span);
			bevel = .36*(band(step_y-.027,.004,span)-band(step_y+.027,.004,span));
			col = mix(col,col*.72,batten);
		} else {
			shade -= .67*gap + .52*band(end,.002,px.x);
			if (!floorboard) {
				shade -= .31*band(step_y+.009,.009,span) + .55*nails;
				bevel = -.052 + rim*.42;
			}
		}
		bump *= .55;
		bump += (upright ? vec2(bevel,0.) : vec2(0.,bevel)) * near;
		float chip = worn.r * (.48 + foot*.36 + gap*.37) * (1.-stains);
		col = mix(col,accent.rgb,smoothstep(.24,.51,chip));
		col *= 1.+(id-.5)*.36*near;
		rough = floorboard ? .49 + .22*worn.b : .74 + .15*chip;
	} else if (finish == BRICK) {
		// Bricks071 is six stretchers by twelve courses. Let the pale
		// lime joints keep their own colour when the face brick darkens.
		float mortar = smoothstep(1.12,1.48,grain.r);
		float row = floor(uv.y*12.);
		float fired = random_unit(vec2(floor(uv.x*6.+mod(row,2.)*.5),row));
		float show = 1.-smoothstep(.032,.102,max(px.x,px.y));
		col *= 1.+(fired-.5)*show*vec3(.43,.61,.58);
		col = mix(col,accent.rgb,mortar*.76);
		col *= .81+.25*stains;
		bump *= .83;
		rough = .82+.12*mortar;
	} else if (finish == BLOCK || finish == SHINGLE) {
		bool roofing = finish == SHINGLE;
		vec2 q = roofing ? p.yx : p;
		vec2 width = roofing ? px.yx : px;
		vec2 module = roofing ? vec2(.334,.154) : vec2(.408,.204);
		float row = floor(q.y/module.y);
		q.x += mod(row,2.)*.5*module.x;
		float id = random_unit(vec2(floor(q.x/module.x),row)+offset);
		vec2 d = (fract(q/module+.5)-.5)*module;
		float show = 1.-smoothstep(.04,.105,max(width.x,width.y));
		float bed = band(d.y,.005,width.y);
		float seam = max(bed,band(d.x,.004,width.x));
		col *= 1.+.34*show*(id-.5);
		if (roofing) {
			shade -= .37*bed + .28*seam;
			bump.x += .15*sign(d.y)*bed*show;
		} else {
			if (!flat_face) {
				float skirt = 1.-smoothstep(1.224-px.y,1.224+px.y,p.y);
				col = mix(col,accent.rgb,max(skirt,band(p.y-1.53,.043,px.y)));
			}
			shade -= .45*seam;
			bump += .31*sign(d)*vec2(band(d.x,.009,width.x),band(d.y,.009,width.y))*show;
		}
		rough = .88;
	} else if (finish == ENAMEL || finish == TILE) {
		// Vitreous tile. A two-course border at the shop window,
		// worn checker tile by the counter and a duller grout line.
		vec2 cell = floor(uv * 8.);
		float border = max(band(pos.y-1.14,.075,px.y),band(pos.y-2.79,.085,px.y));
		float pattern = finish == TILE ? mod(cell.x+cell.y,2.) : border;
		col *= 1.+.13*(random_unit(cell)-.5)*(1.-smoothstep(.03,.09,max(px.x,px.y)));
		col = mix(col,accent.rgb,pattern*(1.-smoothstep(.04,.11,max(px.x,px.y))));
		rough = .26+.21*worn.b+.21*(1.-smoothstep(.65,.91,grain.r));
	} else if (finish == SHEET || finish == SEAM) {
		// Punched wall ribs and folded roof seams. The ridge runs along
		// local Z so the seams and rust runs fall toward the eaves.
		bool roof = finish == SEAM;
		vec2 q = roof ? p.yx : p;
		float dx = roof ? px.y : px.x;
		float pitch = roof ? .472 : .194;
		float d = joint(q.x,pitch);
		float fold = roof ? .009 : .018;
		float show = 1.-smoothstep(.026,.083,dx);
		float lip = band(d,fold,dx);
		float bevel = band(d-fold,.008,dx)-band(d+fold,.008,dx);
		float fixing = band(d,.008,dx)*band(joint(q.y,.912),.008,roof ? px.x : px.y);
		float rust = (1.-run)*(.24+.65*worn.r+.22*foot)*(.68+.58*lip);
		if (!roof && !flat_face) {
			float stripe = (1.-smoothstep(1.94-px.y,1.94+px.y,p.y)) + band(p.y-2.19,.084,px.y);
			col = mix(col,accent.rgb,min(stripe,1.));
		}
		col *= 1.+.22*show*(random_unit(vec2(floor(q.x/(pitch*5.)),offset.x))-.5);
		shade -= .36*band(d+fold+.006,.007,dx)+.79*fixing;
		bump = bump*.43 + (roof ? vec2(0.,bevel) : vec2(bevel,0.)) * .64*show;
		float patina = smoothstep(.40,.69,rust);
		col = mix(col,vec3(.198,.063,.021),patina);
		rough = .41 + .19*stains + patina*.29;
		metal = .18*(1.-patina);
	} else if (finish == SCREED || finish == FELT) {
		float cut = max(band(joint(p.x,3.6),.006,px.x),band(joint(p.y,3.6),.006,px.y));
		shade -= .54*cut;
		float oil = 1.-smoothstep(.17,.51,stains*.68+worn.b*.32);
		col = mix(col,accent.rgb,.71*oil);
		rough = finish == FELT ? .93 : .72-.26*oil;
	}
	if (!flat_face && finish != PLASTER && finish != BEADBOARD && finish != WALLPAPER) {
		float dirt = clamp(foot*(.21+.38*(1.-worn.b)) + .21*(1.-run),0.,.85);
		col *= mix(vec3(1.),vec3(.46,.32,.21),dirt);
		col = mix(col,col*.88+vec3(.098,.083,.061),fade);
		rough = mix(rough,.93,dirt);
	}
	if (flat_face && pos.y < .1) {
		shade *= .89+.18*stains;
	}
	// Project bump along the actual surface, including pitched sheets.
	vec3 relief = u*bump.x + v*bump.y;
	NORMAL = normalize(to_view*(face + relief - face*dot(face,relief)));
	ALBEDO = gi_albedo(max(col*grain*max(shade,.18),vec3(.002)),PROJECTION_MATRIX);
	ROUGHNESS = clamp(rough,.16,.98);
	METALLIC = metal;
	AO = ao*clamp(shade,.58,1.);
	AO_LIGHT_AFFECT = .42;
}
