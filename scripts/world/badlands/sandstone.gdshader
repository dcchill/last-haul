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

// Fade thin seams to a mean when the footprint traverses a whole bed.
float seam(float h, float scale, float width) {
	float aa = max(fwidth(h)/scale,.002);
	float gap = abs(fract(h/scale)-.5);
	return (1.-smoothstep(width-aa*.5,width+aa*.5,gap))*(1.-smoothstep(.18,.8,aa));
}

void fragment() {
	vec3 face=normalize(n);
	vec3 a=pow(abs(face),vec3(5.));
	a/=max(.001,a.x+a.y+a.z);
	float dist=distance(p,CAMERA_POSITION_WORLD);
	float detail=1.-smoothstep(80.,310.,dist);
	vec2 strike=vec2(dot(p.xz,vec2(.73,.82)),p.y);
	float large=grain(p.xz*.0041)+.43*grain(strike*.014);
	float stain=grain(vec2(p.x*.096+p.z*.063,p.y*.012))+grain(vec2(p.x*.29-p.z*.16,p.y*.031))*.5;
	stain=mix(stain,.28,a.y);
	float mottled=mix(grain(strike*.13),grain(p.xz*.093),a.y)+.55*grain(p.xz*.61)+.24*grain(strike*1.82);
	float h=p.y+.024*p.x-.012*p.z + large*4.3 + .31*mottled;
	float bedding=grain(vec2(h*.094,.3))*.64 + grain(vec2(h*.41,.3))*.36;
	float cap=smoothstep(.76,.91,bedding+.069*large+.057*mottled);
	float ledge=seam(h,7.4,.054)+seam(h+large*.24,1.71,.041)*.63;
	float crossbed=seam(h+.22*strike.x, .38,.077);
	float streak=grain(vec2(p.z*.34+p.x*.61,p.y*.047));
	float varnish=smoothstep(.73,1.31,stain+.21*mottled-.19*bedding+.19*streak)*(1.-a.y);
	float grade=1.-max(0.,face.y);
	float shoal=outcrop ? 0. : max(0.,UV.y);
	float dunes=outcrop ? 0. : smoothstep(1.03,2.59,-UV.y+.13*(mottled-.9));
	float wash=outcrop ? 0. : clamp(-UV.y,0.,1.);
	float rock=outcrop ? 1. : smoothstep(.008,.15,grade+.066*(mottled-.96)+.026*(large-.7)-.045*wash);
	// Persistent iron-red beds, cream caprock and dark desert varnish.
	vec3 rock_color=mix(vec3(.161,.062,.037),vec3(.383,.177,.098),bedding);
	rock_color=mix(rock_color,vec3(.433,.304,.203),cap*.69);
	rock_color=mix(rock_color,vec3(.061,.032,.030),varnish*.86);
	rock_color*=clamp(.86+.26*(mottled-.65)-.084*ledge-.12*crossbed,.34,1.29);
	vec3 soil=mix(vec3(.125,.068,.042),vec3(.30,.185,.112),clamp(large*.49+wash*.55+.14*mottled,0.,1.));
	float wet=smoothstep(.1,.9,shoal);
	soil=mix(soil,vec3(.122,.074,.039),wet);
	float brush=grain(p.xz*.048)+grain(p.xz*.41)*.42+.38*grain(p.xz*.73);
	float cane=smoothstep(.27,.72,shoal)*smoothstep(.67,1.43,brush)*smoothstep(90.,420.,dist);
	soil=mix(soil,vec3(.042,.069,.025),cane);
	vec3 perturb=vec3(0.);
	float ao=1.;
	float rough=mix(.9,.53,wet);
	vec2 uvx=vec2(p.z,-p.y)/1.8;
	vec2 uvz=vec2(p.x,-p.y)/1.8;
	vec2 uvy=p.xz/1.4;
	// Broken stone on tops and split bedding on walls, oriented in world
	// space. Transform OpenGL tangent slopes independently for each axis.
	vec2 aspect=vec2(.046,.021);
	vec2 tilt=.042*vec2(mottled,large)+.19*vec2(grain(strike*.058),grain(strike*.027));
	vec2 rx=vec2(p.z,-p.y)*aspect+tilt, rz=vec2(p.x,-p.y)*aspect+tilt;
	vec3 fissure=texture(split,rx).rgb*a.x+texture(split,rz).rgb*a.z+texture(split,p.xz*.045+tilt).rgb*a.y;
	vec3 broken=texture(bed,rx*3.17).rgb*a.x+texture(bed,rz*3.17).rgb*a.z+texture(bed,p.xz*.105+tilt).rgb*a.y;
	float dark=clamp(dot(fissure,vec3(.63,1.9,.76)),.16,1.42);
	rock_color*=mix(1.,dark,.73)*clamp(.50+dot(broken,vec3(1.38,3.02,.63)),.27,1.41);
	vec2 mx=texture(split_n,rx).rg-.5, mz=texture(split_n,rz).rg-.5;
	vec3 cliff_normal=(vec3(0.,mx.y,mx.x)*a.x+vec3(mz.x,mz.y,0.)*a.z);
	vec2 fan=vec2(p.x+.24*p.z,p.z-.24*p.x);
	float scatter=grain(fan*.38)+grain(p.xz*.035)*.67+grain(fan*.009)*.56;
	float silt_patch=grain(p.xz*.081)+grain(p.xz*.015)*.74;
	soil=mix(soil,vec3(.113,.098,.049),smoothstep(.78,1.67,silt_patch)*.68);
	soil*=clamp(.37+.39*scatter+.19*grain(p.xz*3.6),.39,1.38)*(.65+.30*dark);
	// Gravel pockets at the toes of bluffs, coarse flakes on high benches.
	float talus=smoothstep(.77,1.5,.44*scatter+grade*6.+.48*grain(p.xz*.18));
	float fragments=dot(texture(split,p.xz*.29).rgb,vec3(.92,1.9,.78));
	soil*=mix(1.,clamp(fragments,.33,1.48),talus);
	soil=mix(soil,vec3(.095,.072,.036),smoothstep(.77,1.28,scatter)*smoothstep(80.,440.,dist)*.59);
	if (dist<310.) {
		vec3 layer=texture(bed,uvx).rgb*a.x + texture(bed,uvz).rgb*a.z;
		vec3 fracture=texture(split,uvy).rgb*a.y;
		float luminance=dot(layer*7.6+fracture*2.58,vec3(.32,.52,.16));
		rock_color*=mix(1.,clamp(.28+.86*luminance,.22,1.95),detail);
		vec2 nx=texture(bed_n,uvx).rg-.5;
		vec2 nz=texture(bed_n,uvz).rg-.5;
		vec2 ny=texture(split_n,uvy).rg-.5;
		vec3 rn=vec3(0.,nx.y,nx.x)*a.x+vec3(nz.x,nz.y,0.)*a.z+vec3(ny.x,0.,-ny.y)*a.y;
		vec2 ro=texture(bed_orm,uvx).rg*a.x+texture(bed_orm,uvz).rg*a.z+texture(split_orm,uvy).rg*a.y;
		vec2 uv=p.xz/1.5;
		float silt=clamp(wash*.85+wet+.56*grain(p.xz*.048),0.,1.);
		float dirt=dot(texture(earth,uv).rgb,vec3(.35,.51,.14))*8.7;
		float sand=dot(texture(bar,p.xz*.5).rgb,vec3(.35,.51,.14))*7.25;
		soil*=mix(1.,clamp(mix(dirt,sand,silt*.65),.22,1.89),detail);
		vec2 soil_n=mix(texture(earth_n,uv).rg,texture(bar_n,p.xz*.5).rg,silt)-.5;
		soil_n=mix(soil_n,texture(split_n,p.xz*.29).rg-.5,.38*talus);
		float gravel=clamp(.15+talus*.41+.33*grain(p.xz*.33),0.,.91)*detail;
		vec2 st=p.xz*.46;
		soil_n=mix(soil_n,texture(grit_n,st).rg-.5,gravel);
		soil*=mix(1.,clamp(dot(texture(grit,st).rgb,vec3(1.56,2.58,1.23)),.23,1.65),gravel);
		vec2 so=mix(texture(earth_orm,uv).rg,texture(bar_orm,p.xz*.5).rg,silt);
		perturb=mix(vec3(soil_n.x,0.,-soil_n.y),rn,rock)*detail*1.46;
		vec2 or_values=mix(so,ro,rock);
		rough=mix(rough,or_values.y,detail*.84);
		ao=mix(1.,or_values.x,detail);
	}
	perturb+=cliff_normal*1.11*rock;
	vec3 base=mix(soil,rock_color,rock);
	// Sand ripples crest across the prevailing wind. Fade subpixel
	// striations to a fine, pale aggregate on the far side of the trough.
	if(dunes>0.) {
		vec2 wind=vec2(.886,.464);
		float u=dot(p.xz,wind)+.18*grain(p.xz*.51)+.67*grain(p.xz*.087);
		float ripple=sin(24.7*u)*(1.-smoothstep(.024,.16,fwidth(u)));
		float fine=dot(texture(bar,p.xz*.71).rgb,vec3(1.83,3.64,1.28));
		vec3 sand=mix(vec3(.207,.122,.066),vec3(.422,.273,.154),clamp(.51*large+.33*mottled,0.,1.));
		sand*=.61+.32*grain(fan*.13)+.13*clamp(fine,.28,1.41)+.034*ripple;
		sand*=.77+.35*grain(p.xz*.038)+.105*grain(p.xz*.61);
		base=mix(base,sand,dunes);
		perturb=mix(perturb,vec3(wind.x,0.,wind.y)*ripple*.103,dunes);
		rough=mix(rough,.89,dunes);
	}
	float convex=outcrop ? 0. : UV.x;
	float fill=smoothstep(14.2,26.,convex+2.3*(mottled-1.));
	// Rolled hardpan scatters pale gravel into red dust at the edge.
	float binder=grain(p.xz*.14)+.54*grain(p.xz*1.27);
	vec2 rolled_uv=p.xz*.43+.26*vec2(grain(p.xz*.28),grain(p.zx*.37));
	float grit_level=dot(texture(grit,rolled_uv).rgb,vec3(1.35,2.86,1.27));
	grit_level=mix(grit_level,clamp(.71+.33*scatter,.55,1.21),smoothstep(14.,85.,dist));
	vec3 rolled=vec3(.185,.131,.089)*(.64+.38*binder)*clamp(grit_level,.49,1.58);
	base=mix(base,rolled,fill*.76);
	float exposure=mix(clamp(1.-.045*convex,.45,1.12),1.,smoothstep(13.,16.,convex));
	base*=exposure*(.92+.16*large);
	if (has_washes) {
		// Two independently surveyed trail pages, half-metre samples.
		vec2 page = p.z < 800. ? p.xz-vec2(-192.,160.) : p.xz-vec2(960.,1200.);
		float track=0.;
		if(page.x>=0. && page.x<512. && page.y>=0. && page.y<256.) {
			vec2 sample_at=page/512. + vec2(0.,p.z<800. ? 0. : .5);
			float marked=texture(footpaths,sample_at).r;
			track=smoothstep(.41,.89,marked+.26*(mottled-.94)+.21*(binder-.77));
		}
		float rill=smoothstep(.12,.68,wash+.2*(binder-.73))* (1.-dunes);
		float gravel=clamp(.53*rill+.91*track,0.,1.);
		float shade=clamp(.77+.55*(binder-.57),.54,1.39);
		base=mix(base,rolled*vec3(1.27,1.26,1.1)*shade,gravel*.79);
		if (gravel>.005 && dist<310.) {
			vec2 patch=fan*.58;
			vec2 grit_detail=texture(grit_n,patch).rg-.5;
			float flakes=dot(texture(grit,patch).rgb,vec3(1.24,3.24,1.25));
			base*=mix(1.,clamp(flakes,.49,1.76),gravel*detail);
			perturb=mix(perturb,vec3(grit_detail.x,0.,-grit_detail.y)*1.24,gravel*detail*.74);
		}
		// A pale evaporite line follows the last full stage above the
		// darker mud fringe. Use the surveyed low point for each basin.
		float bank = smoothstep(.32,.93,low_bank);
		float rise = p.y-bed_level+(binder-.74)*.084;
		float tide = bank*(1.-smoothstep(.018,.091,abs(rise-.34)));
		float stain_wet = bank*(1.-smoothstep(.04,.39,rise-runoff*.30))*(.36+.64*runoff);
		base = mix(base,vec3(.34,.25,.17)*clamp(grit_level,.45,1.41),tide*.64);
		base*=1.-.41*stain_wet;
		rough=mix(rough,.39,stain_wet);
	}
	base *= cloud_shadow(p);
	// Distant grey scarps retain the same change of bedding in clear air.
	float grey=smoothstep(1650.,6200.,dist)*.78;
	ALBEDO=mix(base,vec3(.82,.84,.93)*dot(base,vec3(.32,.52,.16)),grey);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(face+perturb-face*dot(face,perturb)),0.)).xyz);
	ROUGHNESS=clamp(rough-.12*varnish+.05*ledge,.33,.98);
	AO=ao;
	SPECULAR=.23;
}
