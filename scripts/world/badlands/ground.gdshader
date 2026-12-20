shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All tiles use the same world-space coordinates, including both sides of the rim.
uniform sampler2D coverage : filter_linear_mipmap, repeat_disable;
uniform vec3 region;
uniform vec4 strip_a;
uniform float half_width;
uniform vec2 command_site;
uniform vec2 quarry_site;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D hardpan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hardpan_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hardpan_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_orm : filter_linear_mipmap, repeat_enable;

varying vec3 p;
varying vec3 up;

void vertex() {
	p = VERTEX;
	up = NORMAL;
}

float hash(vec2 cell) {
	vec3 f = fract(cell.xyx * vec3(0.1031, 0.11369, 0.13787));
	f += dot(f, f.yzx+19.19);
	return fract((f.x+f.y)*f.z);
}

float dust(vec2 pos) {
	vec2 i=floor(pos);
	vec2 f=fract(pos);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}

// Northbound 36, southbound 18. Anti-aliased stencil in metres on the
// same weathered concrete as the threshold, with no additional geometry.
float designation(vec2 pos, bool first, float aa) {
	bool left=pos.x<0.;
	vec2 digit=pos+vec2(left ? 4.5 : -4.5,0.);
	vec2 d=abs(digit);
	float bars=max(d.x-3.5,min(d.y,abs(d.y-8.))-.86);
	float right=max(abs(digit.x-2.66)-.84,d.y-8.);
	float spine=max(abs(digit.x+2.66)-.84,d.y-8.);
	float sdf=min(bars,right);
	if (first && !left) {
		sdf=min(bars,min(spine,max(right,digit.y)));
	} else if (!first && left) {
		sdf=max(abs(digit.x)-.94,d.y-8.86);
		sdf=min(sdf,max(abs(digit.x-.55*digit.y+4.4)-1.,abs(digit.y-6.4)-1.6));
	} else if (!first) {
		sdf=min(sdf,spine);
	}
	return 1.-smoothstep(-aa,aa,sdf);
}

// White edge paint, aiming points and broken lines clipped to the actual runway.
float paint(vec4 ends, float radius, vec2 xz, float aa) {
	vec2 d=ends.zw-ends.xy;
	vec2 uv=xz-ends.xy;
	vec2 along=normalize(d);
	float across=dot(uv,vec2(-along.y,along.x));
	float x=abs(across);
	float z=dot(uv,along);
	float end=min(z,length(d)-z);
	if (end<0. || x>radius) return 0.;
	float bar=1.0-smoothstep(0.38,0.38+aa,x);
	float edge=1.0-smoothstep(0.18,0.18+aa,abs(x-radius+1.8));
	float dash=step(24.0,mod(z,54.0));
	float threshold=step(5.0,end)*step(end,33.0)*step(x,radius-4.0)*step(1.9,mod(x,3.7));
	float aim=(1.-smoothstep(2.9,2.9+aa,abs(x-12.)))*step(abs(end-305.),22.);
	float number=0.;
	if (abs(end-53.)<11. && x<9.) {
		bool first=z<length(d)*.5;
		number=designation(vec2(first ? across : -across,end-53.),first,aa);
	}
	return max(max(aim,number),max(threshold,max(edge,bar*dash*step(72.,end))));
}

// Local lane markings on the paved West JCC approach and command court.
// The stripes follow the road into the bend beyond the west blast wall.
vec2 checkpoint(vec2 xz, float aa) {
	vec2 gate=xz-command_site+vec2(225.,0.);
	float white=0.;
	float yellow=0.;
	if (gate.x>-126. && gate.x<172. && abs(gate.y)<52.) {
		float crossroad=abs(gate.y+.42*min(gate.x+25.,0.));
		float shoulder=1.-smoothstep(.06,.06+aa,abs(crossroad-5.1));
		float centre=1.-smoothstep(.065,.065+aa,abs(crossroad-.135));
		float length_mask=smoothstep(-126.,-105.,gate.x)*(1.-smoothstep(155.,172.,gate.x));
		white=shoulder*length_mask;
		yellow=centre*length_mask;
		// Gaps at the two interior junctions.
		if ((gate.x>9. && gate.x<18. && gate.y<0.) ||
				(gate.x>31. && gate.x<41. && gate.y>0.)) white=0.;
		if (gate.y>.4 && gate.y<5. && abs(gate.x+7.)<.26) white=1.;
	}
	vec2 court=xz-command_site+vec2(0.,37.);
	if (court.y>1. && court.y<25. && abs(court.x)<19.) {
		float lane=abs(court.x);
		white=max(white,1.-smoothstep(.083,.083+aa,abs(lane-3.48)));
		if (court.y<14. && lane>4.5 && lane<7.2) {
			float hatch=abs(fract((court.y-lane)*.79)-.5);
			yellow=1.-smoothstep(.085,.085+aa,hatch);
		}
		if (court.y>17. && court.y<22. && lane<6.) {
			white=max(white,1.-smoothstep(.24,.24+aa,abs(fract(lane)-.5)));
		}
	}
	return vec2(white,yellow);
}

void fragment() {
	vec2 xz=p.xz;
	vec4 mask=texture(coverage,(xz-region.xy)*region.z);
	float dist=length(VERTEX);
	float aa=clamp(length(fwidth(xz))*.55,.02,1.0);
	float wash=max(mask.b,COLOR.b*.56);
	float rock=COLOR.r;
	float macro=COLOR.g;
	float asphalt=smoothstep(.18,.77,mask.r);
	float pad=smoothstep(.18,.77,mask.g);
	float sealed=max(pad,asphalt);
	vec3 normal=normalize(up);
	vec3 col=mix(vec3(.296,.227,.159),vec3(.138,.113,.105),rock);
	col=mix(col,vec3(.355,.299,.236),wash);
	vec3 pavement=mix(vec3(.084,.079,.069),vec3(.197,.187,.161),pad);
	float rough=.86;
	float ao=1.0;
	if (dist<460.0 || (sealed>0.0 && dist<1150.0)) {
		float near=1.0-smoothstep(85.0,460.0,dist);
		float n=dust(xz*.14)*.54+dust(xz*.023)*.30+dust(xz*.82)*.16;
		vec2 base=xz+vec2(n,dust(xz*.092+32.0))*.28;
		base+=vec2(dust(xz*.052),dust(xz*.067+5.1))*1.6;
		vec2 a=base/2.48;
		vec2 b=mat2(vec2(.8,.6),vec2(-.6,.8))*base/4.0;
		vec2 c=(base+vec2(.11,.27)*p.y)/2.7;
		// Heavy fragments collect along the shoulder and wash banks. The
		// sandier channel and centre of the pavement keep their own normals.
		float margin=smoothstep(.017,.26,mask.r)*(1.-smoothstep(.42,.85,mask.r));
		float spill=margin+.68*wash*(1.-smoothstep(.54,.94,wash));
		float grit=spill*smoothstep(.17,.94,dust(xz*2.4)+n*.28);
		float compact=smoothstep(.27,.67,n-.33*wash+.34*margin);
		float stone=smoothstep(.03,.88,rock+n*.52-.25+.77*grit);
		sealed=mix(sealed,max(pad,smoothstep(.18,.77,mask.r+.22*margin*(.66-grit*1.45))),near);
		vec3 soil=mix(texture(sand,a).rgb*vec3(1.02,1.36,1.78),
			texture(hardpan,b).rgb*vec3(.9,1.02,1.14),compact);
		soil=mix(soil,texture(cliff,c).rgb*vec3(.74,.81,.97),stone);
		soil*=mix(.64,1.33,n)*(1.0+.27*wash);
		col=mix(col,soil,near);
		vec2 slope=mix(texture(sand_n,a).rg-.5,
			mat2(vec2(.8,-.6),vec2(.6,.8))*(texture(hardpan_n,b).rg-.5),compact);
		slope=mix(slope,texture(cliff_n,c).rg-.5,stone);
		vec2 orm=mix(mix(texture(sand_orm,a).rg,texture(hardpan_orm,b).rg,compact),
			texture(cliff_orm,c).rg,stone);
		if (sealed>0.0) {
			vec2 road=xz/3.8;
			vec3 grain=texture(paving,road).rgb;
			vec2 axis=normalize(strip_a.zw-strip_a.xy);
			vec2 slab_uv=vec2(dot(axis,xz),dot(vec2(axis.y,-axis.x),xz));
			vec2 joint=abs(fract(slab_uv/5.5)-.5)*5.5;
			float seam=1.0-smoothstep(.012,.012+aa,min(joint.x,joint.y));
			float stripe=paint(strip_a,half_width,xz,aa);
			float wear=hash(floor(slab_uv/5.5+.5));
			vec3 slab=(grain*.51+vec3(.099,.093,.078))*(1.0-.38*seam*(1.0-smoothstep(20.,85.,dist)));
			slab*=mix(.88,1.09,wear);
			slab=mix(slab,vec3(.68,.66,.59),stripe*.86*(1.0-smoothstep(440.,1120.,dist))*(.78+.22*n));
			vec3 tar=grain*vec3(.44,.416,.393)+vec3(.011);
			pavement=mix(pavement,mix(tar,slab,pad)*(.83+.32*n),1.0-smoothstep(690.,1150.,dist));
			if (dist<205. && xz.x<command_site.x+25. && xz.x>command_site.x-355. && abs(xz.y-command_site.y)<52.) {
				vec2 ink=checkpoint(xz,aa);
				float coverage_ink=max(ink.x,ink.y)*(.47+.34*n)*(1.-smoothstep(117.,205.,dist));
				vec3 mark=mix(vec3(.66,.62,.51),vec3(.63,.37,.047),ink.y);
				pavement=mix(pavement,mark*(.78+.57*grain.r),coverage_ink);
			}
			slope=mix(slope,(texture(paving_n,road).rg-.5)*(.6-.3*pad),sealed);
			orm=mix(orm,texture(paving_orm,road).rg,sealed);
		}
		vec3 east=normalize(vec3(normal.y,-normal.x,0.));
		normal=normalize(normal+near*1.79*(east*slope.x+cross(normal,east)*slope.y));
		rough=mix(rough,clamp(orm.g,.41,.99),near);
		ao=mix(1.0,orm.r,.52*near);
	}
	// Broad beds of pale stone and rusty scree remain legible past the last
	// detail mip. Perturb the bedding planes with the local erosion pattern.
	float rubble=dust(xz*.13)*.55+dust(xz*.034)*.45;
	float bed=p.y*.098+dot(xz,vec2(.011,-.006))+rubble*.73;
	float strata=dust(vec2(bed*.58,1.21))*.60+dust(vec2(bed*2.48,.5))*.40;
	float exposure=clamp(rock*1.25+(1.-up.y)*4.,0.,1.);
	col*=mix(vec3(1.),mix(vec3(.57,.50,.47),vec3(1.43,1.48,1.55),strata)*(.6+.8*rubble),exposure);
	// Wind-scoured fans and pale bench cuts interrupt long-distance tiling.
	float fan=dust(xz*vec2(.017,.033)+dust(xz*.008)*1.8);
	col*=mix(.82,1.17,fan);
	vec2 pit=xz-quarry_site-vec2(31.,310.);
	float cut=length(pit*vec2(.82,1.0));
	if(cut<290.0) {
		// Project the four blasted faces using the same cut radii as the
		// earthworks. Leave the haul ramp open on the northwest side.
		float r=cut+7.*sin(xz.x*.046)+6.*cos(xz.y*.025);
		float ramp=smoothstep(24.,94.,abs(pit.x+82.)+max(pit.y,0.));
		float lip=min(min(abs(r-238.),abs(r-175.)),min(abs(r-115.),abs(r-56.)));
		float exposed=ramp*(1.-smoothstep(6.,15.,lip));
		float ore=dust(xz*.037)*.46+dust(xz*.36)*.24+dust(xz*.011)*.3;
		float spoil=(1.-smoothstep(223.,268.,r))*ramp;
		col=mix(col,col*vec3(.60,.72,.79)*(.6+.85*ore),spoil);
		col=mix(col,vec3(.18,.141,.105)*(.27+ore)*(.75+.5*strata),exposed*.82);
	}
	col=mix(col*clamp(macro*1.27,.35,1.29),pavement,sealed);
	float pool=smoothstep(.08,.63,mask.a);
	ALBEDO=mix(col,vec3(.041,.109,.12),pool);
	NORMAL=mat3(VIEW_MATRIX)*normal;
	ROUGHNESS=mix(rough,.17,pool);
	AO=ao;
	SPECULAR=.29+.16*pool;
}
