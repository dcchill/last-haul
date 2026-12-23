shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One metre frame for the survey and all embedded outcrops. UV stores
// concavity and signed wet bank / dry catchment on the terrain only.
#include "res://shaders/regional_clouds.gdshaderinc"
uniform bool outcrop = false;
uniform bool has_washes = false;
uniform float runoff = 0.;
uniform vec2 low_points[8];
uniform float bed_heights[8];
varying float bed_level;
uniform sampler2D footpaths : filter_linear_mipmap_anisotropic, repeat_disable;
varying float low_bank;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D bed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bed_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bed_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D split : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D split_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D split_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D bar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bar_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bar_orm : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	low_bank = 0.;
	bed_level = 0.;
	if (has_washes) {
		float nearest = 729.;
		for(int i=0; i<8; i++) {
			vec2 v=p.xz-low_points[i];
			if (dot(v,v)<nearest) {
				nearest=dot(v,v);
				bed_level=bed_heights[i];
			}
		}
		low_bank=1.-smoothstep(16.,580.,nearest);
	}
}

float hash(vec2 cell) {
	vec3 f=fract(cell.xyx*vec3(.1031,.11369,.13787));
	f+=dot(f,f.yzx+19.19);
	return fract((f.x+f.y)*f.z);
}

float grain(vec2 xy) {
	vec2 i=floor(xy), f=fract(xy);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}

// Texture V increases down the cliff and south across its cap. Project
// each normal into the same world frame before mixing at a corner.
vec3 deposit(sampler2D sheet, vec2 x, vec2 y, vec2 z, vec3 w) {
	return texture(sheet,x).rgb*w.x+texture(sheet,y).rgb*w.y+texture(sheet,z).rgb*w.z;
}

// Godot requires a separate sampler function for linear ARM maps.
vec2 channels(sampler2D sheet, vec2 x, vec2 y, vec2 z, vec3 w) {
	return texture(sheet,x).rg*w.x+texture(sheet,y).rg*w.y+texture(sheet,z).rg*w.z;
}

vec3 relief(sampler2D sheet, vec2 x, vec2 y, vec2 z, vec3 w) {
	vec2 u=texture(sheet,x).rg-.5;
	vec2 v=texture(sheet,y).rg-.5;
	vec2 s=texture(sheet,z).rg-.5;
	return vec3(0.,u.y,u.x)*w.x+vec3(v.x,0.,-v.y)*w.y+vec3(s.x,s.y,0.)*w.z;
}

void fragment() {
	vec3 face=normalize(n);
	vec3 a=pow(abs(face),vec3(5.));
	a/=max(.001,a.x+a.y+a.z);
	float dist=distance(p,CAMERA_POSITION_WORLD);
	vec2 fan=vec2(p.x+.24*p.z,p.z-.24*p.x);
	float large=grain(fan*.0041)+.43*grain(fan*.015);
	float mottled=grain(fan*.081)+.58*grain(p.xz*.49)+.28*grain(fan*1.64);
	float binder=grain(p.xz*.14)+.54*grain(p.xz*1.27);
	float wash=outcrop ? 0. : clamp(-UV.y,0.,1.);
	float dunes=outcrop ? 0. : smoothstep(1.03,2.59,-UV.y+.13*(mottled-.9));
	float shoal=outcrop ? 0. : clamp(UV.y,0.,1.);
	float fill=outcrop ? 0. : smoothstep(14.2,26.,UV.x+2.3*(mottled-1.));
	float grade=1.-max(0.,face.y);
	float rock=outcrop ? 1. : smoothstep(.015,.18,grade+.06*(mottled-.94)+.026*(large-.7)-.07*wash)*(1.-fill);
	vec3 base=vec3(0.);
	vec3 perturb=vec3(0.);
	vec2 ar=vec2(1.,.86);
	if (rock>0.) {
		// Layers dip across the basin. Cut faces show long ferric
		// streaks beneath ledges, split along joints at a second scale.
		vec2 run=vec2(dot(p.xz,vec2(.78,.63)),p.y);
		float fault=grain(run*.034)+.53*grain(run*.24);
		float tilt=p.y+.024*p.x-.012*p.z+4.3*large+.56*fault;
		float bed_age=grain(vec2(tilt*.081,.3))*.72+grain(vec2(tilt*.49,.3))*.28;
		float streak=grain(run*vec2(.18,.019))+.43*grain(run*vec2(.81,.066));
		float patina=smoothstep(.54,1.04,streak+.23*fault-.39*bed_age)*(1.-a.y);
		vec2 u=vec2(p.z,-p.y),v=p.xz,w=vec2(p.x,-p.y);
		vec2 dip=vec2(.11*large,.15*fault);
		vec2 xu=u*vec2(.061,.117)+dip, xv=v*.083+dip, xw=w*vec2(.061,.117)+dip;
		vec3 crag=deposit(split,xu,xv,xw,a);
		vec3 joint=deposit(bed,u*.119+dip,v*.14+dip,w*.119+dip,a);
		float breaks=smoothstep(.23,.72,crag.g*2.2+.36*fault-.24*patina);
		vec3 iron=crag*vec3(1.04,.74,.72);
		vec3 limestone=joint*vec3(.56,.55,.59);
		vec3 stone=mix(iron,limestone,breaks*smoothstep(.34,.81,bed_age+.14*fault));
		stone*=mix(vec3(.74,.64,.65),vec3(1.15,1.19,1.13),bed_age);
		stone*=mix(vec3(1.),vec3(.45,.48,.55),patina);
		vec3 crag_n=relief(split_n,xu,xv,xw,a);
		vec2 coarse=channels(split_orm,xu,xv,xw,a);
		vec3 skin=deposit(bed,u*.5,v*.5,w*.5,a);
		float skin_luma=dot(skin,vec3(.71,1.28,.43));
		stone*=clamp(.36+.64*skin_luma,.19,1.34);
		vec3 fine=relief(bed_n,u*.5,v*.5,w*.5,a);
		base=stone;
		ar=mix(coarse,channels(bed_orm,u*.5,v*.5,w*.5,a),.53)-vec2(0.,.09*patina);
		perturb=1.62*crag_n+1.44*fine;
	}
	if (rock<1.) {
		// Fines drift into low spots. Gravel fans out below the bluffs
		// and along the two half-metre survey pages of pedestrian tracks.
		float track=0.;
		if(has_washes) {
			vec2 page=p.z<800. ? p.xz-vec2(-192.,160.) : p.xz-vec2(960.,1200.);
			if(page.x>=0. && page.x<512. && page.y>=0. && page.y<256.) {
				float marked=texture(footpaths,page/512.+vec2(0.,p.z<800. ? 0. : .5)).r;
				track=smoothstep(.41,.89,marked+.26*(mottled-.94)+.21*(binder-.77));
			}
		}
		vec2 uv=p.xz/2.53, fine=p.xz/3., chips=p.xz/2.17;
		vec3 gravel=texture(earth,uv).rgb*vec3(.79,.87,1.04);
		vec3 dust=texture(bar,fine).rgb*vec3(1.17,1.35,1.41);
		vec3 coarse=texture(grit,chips).rgb*vec3(2.2,2.45,2.95);
		float wet=smoothstep(.1,.89,shoal);
		float bar_mix=smoothstep(.67,1.39,mottled+.3*wash+.36*shoal-.2*binder);
		float drift=mix(bar_mix,1.,dunes)*(1.-fill);
		float pockets=grain(fan*.027)+.63*grain(p.xz*.29)+.47*grain(fan*1.75);
		float rubble=smoothstep(.94,1.57,pockets+4.*grade+.31*wash+.29*fill+.42*coarse.r);
		rubble=mix(rubble*(1.-dunes),.86,track);
		vec3 soil=mix(mix(gravel,dust,drift),coarse,rubble);
		vec2 slope=mix(texture(earth_n,uv).rg,texture(bar_n,fine).rg,drift);
		slope=mix(slope,texture(grit_n,chips).rg,rubble)-.5;
		vec2 soil_ar=mix(texture(earth_orm,uv).rg,texture(bar_orm,fine).rg,drift);
		soil_ar=mix(soil_ar,texture(grit_orm,chips).rg,rubble);
		if (dunes>0.) {
			vec2 wind=vec2(.886,.464);
			float u=dot(p.xz,wind)+.18*grain(p.xz*.51)+.67*grain(p.xz*.087);
			float ripple=sin(24.7*u)*(1.-smoothstep(.024,.16,fwidth(u)));
			slope+=vec2(wind.x,-wind.y)*ripple*.055*dunes;
			soil*=1.+.08*ripple*dunes;
		}
		float crust=grain(fan*.014)+.62*grain(fan*.114)+.45*grain(p.xz*.82);
		soil*=mix(vec3(.64,.55,.52),vec3(1.12,1.22,1.28),smoothstep(.31,1.61,crust));
		soil*=.73+.37*large+.23*track;
		soil*=mix(clamp(1.-.042*UV.x,.56,1.12),1.,smoothstep(13.,16.,UV.x));
		soil*=mix(vec3(1.),vec3(.43,.5,.51),wet);
		soil_ar.y=mix(soil_ar.y,.54,wet);
		if(has_washes) {
			float bank=smoothstep(.32,.93,low_bank);
			float rise=p.y-bed_level+(binder-.74)*.084;
			float tide=bank*(1.-smoothstep(.018,.091,abs(rise-.34)));
			float damp=bank*(1.-smoothstep(.04,.39,rise-runoff*.30))*(.36+.64*runoff);
			soil*=1.+.62*tide-.41*damp;
			soil_ar.y=mix(soil_ar.y,.39,damp);
		}
		base=mix(soil,base,rock);
		perturb=mix(vec3(slope.x,0.,-slope.y)*2.15,perturb,rock);
		ar=mix(soil_ar,ar,rock);
	}
	base*=cloud_shadow(p);
	float grey=smoothstep(1650.,6200.,dist)*.78;
	ALBEDO=mix(base,vec3(.82,.84,.93)*dot(base,vec3(.32,.52,.16)),grey);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(face+perturb-face*dot(face,perturb)),0.)).xyz);
	ROUGHNESS=clamp(ar.y,.33,.98);
	AO=ar.x;
	SPECULAR=.23;
}
