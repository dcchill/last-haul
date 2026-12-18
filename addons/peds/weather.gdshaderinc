// Shared finish. CUSTOM0 = signed distances in metres to creases, CUSTOM1 =
// floor clearance, sky exposure, reach and cavity. Never write DEPTH.
uniform sampler2D ped_relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D ped_normal : filter_linear_mipmap, repeat_enable;
uniform int ped_family;
uniform vec3 ped_weather;
uniform sampler2D ped_shapes : filter_nearest, repeat_disable;
uniform int ped_debug = 0;
instance uniform vec4 ped_a : instance_index(1);
instance uniform vec4 ped_b : instance_index(2);
instance uniform vec4 ped_c : instance_index(3);
instance uniform vec4 ped_d : instance_index(4);
instance uniform vec4 ped_e : instance_index(5);
instance uniform vec4 ped_f : instance_index(6);
instance uniform vec4 ped_state : instance_index(7);
instance uniform vec4 ped_region : instance_index(8);
instance uniform vec4 ped_hit : instance_index(9);
varying vec3 ped_p;
varying vec3 ped_n;
varying vec4 ped_edges;
varying vec4 ped_context;
varying vec4 ped_local;
varying vec4 ped_source;

float ped_min(vec4 v) { return min(min(v.x,v.y),min(v.z,v.w)); }

void ped_finish(vec3 ray, mat3 camera, inout vec3 base, inout float gloss,
		inout float conductor, inout float occlusion, inout vec3 normal_v) {
	float dist = length(ray);
	float fade_out = 1.0-smoothstep(120.,350.,dist);
	float mask = fade_out;
	vec4 history = vec4(0.);
	float flood = 0.;
	for(int i=0;i<int(ped_region.y);i++) {
		int row = int(ped_region.x)+i;
		vec4 lo = texelFetch(ped_shapes,ivec2(0,row),0);
		vec4 hi = texelFetch(ped_shapes,ivec2(1,row),0);
		if (all(greaterThanEqual(ped_local.xyz,lo.xyz)) && all(lessThanEqual(ped_local.xyz,hi.xyz))) {
			int mode = int(lo.w);
			if (mode==0) {mask=fade_out*hi.w;}
			if (mode==1) {return;}
			if (mode>=2 && mode<=5) {history[mode-2]=hi.w;}
			if (mode==6) {flood=hi.w;}
			if (mode==7) {mask+=fade_out*hi.w;}
			if (mode==8) {mask=max(0.,mask-fade_out*hi.w);}
		}
	}
	if (mask<0.001) {return;}
	vec3 gn = normalize(ped_n);
	float sky = ped_context.y;
	float up = smoothstep(.52,.94,gn.y);
	float wall = 1.-smoothstep(.25,.82,abs(gn.y));
	float y = ped_context.x;
	float damp = ped_weather.x * sky;
	float seed = ped_state.x;
	int use_id = int(ped_state.y+.5);
	int room_id = ped_local.w<-.5 ? use_id : int(ped_local.w+.5);
	bool indoors = ped_source.w>.5;
	bool dry_zone = ped_state.z>2.5;
	float solar = sky*clamp(up+.72*max(0.,gn.z)+.24*max(0.,gn.x),0.,1.);
	float bleaching = solar*ped_a.x*(dry_zone?.58:.23);
	float macro = texture(ped_relief,(ped_p.xz+ped_p.yy*.26)*.094+seed).r;
	float far_mix = smoothstep(40.,90.,dist);
	vec3 sunbleached = mix(base,vec3(dot(base,vec3(.33))+.067),bleaching*(.43+macro));
	if (dist>90.) {
		base = mix(base,sunbleached,min(1.,mask));
		return;
	}
	bool steel = ped_family==2;
	bool wood = ped_family==3;
	bool porous = !steel && !wood;
	#ifdef PEDS_LOW
	// Two reads for the entire finish. Keep silhouette, history, substrate
	// and weather response without the close-view parallax and normal work.
	vec2 fast_projected = abs(gn.y)>.7 ? ped_p.xz : vec2(abs(gn.x)>abs(gn.z)?ped_p.z:ped_p.x,ped_p.y);
	vec4 fast_grain = texture(ped_relief,fast_projected*.625+seed);
	float fast_edge = 1.-smoothstep(.0,.035,ped_min(abs(ped_edges)));
	float fast_foot = wall*(1.-smoothstep(.02,.66,y+.18*(macro-.5)));
	float fast_wet = clamp((fast_foot+ped_source.x+ped_context.w)*ped_b.w,0.,1.);
	float fast_touch = ped_e.y*ped_context.z*(1.-smoothstep(.06,.45,abs(y-1.1)));
	float fast_worn = max(history.x,max(fast_edge*ped_a.x,fast_touch)*fast_grain.b+ped_a.y*smoothstep(.65,.8,fast_grain.r)*sky);
	float fast_impact = ped_hit.w*(1.-smoothstep(.01,.032,distance(ped_hit.xyz,ped_p)));
	fast_worn = clamp(fast_worn+fast_impact,0.,1.)*(1.-history.z);
	float fast_bio = smoothstep(.37,.68,fast_grain.r)*max(fast_foot*ped_c.y,ped_context.w*ped_d.x);
	float fast_dusting = (up*ped_d.z+fast_foot*ped_d.w)*macro;
	float fast_rust = steel ? ped_b.y*fast_grain.r*min(1.,fast_worn+fast_wet) : 0.;
	float fast_cold = sky*clamp((ped_f.y+ped_weather.y)*up+(ped_weather.z+.5*ped_f.x)*fast_grain.b,0.,1.);
	float fast_stain = max(max(history.y,ped_e.x)*wall,fast_wet*.58+damp*.29);
	fast_stain += porous ? fast_grain.g*ped_a.z : 0.;
	vec3 c = mix(sunbleached,wood?vec3(.18,.11,.055):vec3(.19,.17,.15),fast_worn);
	c = mix(c,vec3(.17,.059,.02),fast_rust);
	c = mix(c,vec3(.057,.079,.029),max(fast_bio,history.w));
	c = mix(c,vec3(.24,.19,.14),fast_dusting);
	c *= 1.-clamp(fast_stain+.68*fast_impact,0.,.88);
	c = mix(c,vec3(.66,.72,.78),fast_cold);
	mask = min(mask,1.)*(1.-far_mix);
	base = mix(sunbleached,c,mask);
	gloss = mix(gloss,mix(.89,.25,damp),mask*clamp(damp+fast_worn+fast_dusting+fast_bio+fast_cold,0.,1.));
	conductor *= 1.-mask*clamp(fast_cold+fast_rust+fast_dusting,0.,1.);
	occlusion *= 1.-mask*.24*fast_worn;
	#else
	vec3 t = normalize(mix(vec3(1.,0.,0.),vec3(gn.z+.0001,0.,-gn.x),wall));
	vec3 bit = normalize(cross(gn,t));
	t = cross(bit,gn);
	vec2 uv = vec2(dot(t,ped_p),dot(bit,ped_p))*(wood?.75:.625) + vec2(seed,seed*.79);
	vec4 coarse = texture(ped_relief,uv*.231);
	vec2 stagger = vec2(.29,.73)*floor(macro*4.);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float blend = smoothstep(.05,.95,fract(macro*4.));
	float mottling = mix(textureGrad(ped_relief,uv+stagger,dx,dy).b,
		textureGrad(ped_relief,uv+stagger+vec2(.29,.73),dx,dy).b,blend);
	coarse.r = mix(coarse.r,mottling,.18);
	if (length(ray)<7. && porous) {
		vec3 v = normalize(camera*(-ray));
		uv += vec2(dot(t,v),dot(bit,v)) * (.0028*(texture(ped_relief,uv).r-.5)/max(.36,abs(dot(v,gn))));
	}
	vec4 relief_sample = texture(ped_relief,uv+.067*coarse.r);
	float patchiness = coarse.r*.62+relief_sample.r*.38;
	float impact = ped_hit.w*(1.-smoothstep(.007,.033,distance(ped_hit.xyz,ped_p)+.011*(patchiness-.5)));
	float recess = 1.-smoothstep(.0,.105,ped_min(mix(abs(ped_edges),vec4(90.),step(vec4(0.),ped_edges))));
	float corner = 1.-smoothstep(.001,.014+.029*relief_sample.r,ped_min(mix(vec4(90.),ped_edges,step(vec4(0.),ped_edges))));
	float foot_line = wall*(1.-smoothstep(.02,.64,y+.39*(patchiness-.5)));
	float touched = ped_e.y*ped_context.z*(wall*(1.-smoothstep(.04,.46,abs(y-1.09)))+up*.63);
	if (indoors && (room_id==1 || room_id==4)) {
		touched += up*ped_e.y*(.25+.31*macro);
	}
	float erosion = smoothstep(.42,.72,relief_sample.r*.57+relief_sample.b*.43+corner*.18);
	float climate_load = min(1.,.11+sky*.68+ped_source.x*.73+foot_line*.76+ped_context.z*.29);
	float edge_loss = ped_a.x*corner*erosion*smoothstep(.22,.63,coarse.r)*(.27+.73*climate_load);
	float peel = ped_a.y*smoothstep(.67,.78,patchiness+.13*foot_line+.085*recess)*climate_load;
	float crack = porous ? ped_a.z*max(relief_sample.g,coarse.g*.87)*smoothstep(.28,.65,coarse.b) : 0.;
	float loss = max(impact,max(edge_loss,max(peel,touched*erosion)));
	loss = max(loss,history.x*smoothstep(.22,.55,patchiness));
	if (wood) {
		float split = texture(ped_relief,uv*vec2(2.7,.31)).g;
		crack = split*ped_f.w*erosion;
	}
	if (ped_family==0) {
		loss = max(loss,ped_a.w*smoothstep(.69,.81,patchiness+.24*corner+.15*foot_line));
	}
	if (ped_family==1) {
		vec2 course = vec2(uv.x*6.7,uv.y*20.);
		course.x += .5*mod(floor(course.y),2.);
		float fired = fract(sin(dot(floor(course),vec2(37.24,13.67)))*521.6);
		loss = max(loss,ped_b.x*smoothstep(.74,1.,fired)*erosion);
		float joint = 1.-smoothstep(.018,.063,ped_min(abs(fract(course.xyxy+.5)-.5)));
		crack = max(crack,ped_b.x*joint*erosion*(1.-smoothstep(4.,10.,length(ray))));
	}
	float runs = wall*smoothstep(.47,.82,relief_sample.a+.24*coarse.r)*min(1.,.27*sky+ped_source.x+corner*.25);
	float tide = max(flood,use_id==6?1.:0.)*wall*(1.-smoothstep(.73,.82,y+.14*(macro-.5)));
	float soak = ped_b.w*clamp(foot_line*.95+recess*.58+runs+tide+loss*.21,0.,1.);
	float rusting = steel ? ped_b.y*smoothstep(.46,.79,patchiness+loss*.37+soak*.27) : 0.;
	float oxide = steel ? max(rusting,ped_b.z*ped_b.y*runs*coarse.a) : 0.;
	float salt = porous ? ped_c.x*soak*smoothstep(.48,.7,relief_sample.b) : 0.;
	float moss = ped_c.y*foot_line*smoothstep(.29,.59,patchiness)*(1.-solar*.68);
	float algae = ped_c.z*max(runs*foot_line,tide*.67*patchiness);
	float lichen = ped_c.w*smoothstep(.61,.71,patchiness)*sky;
	float mould = ped_d.x*(recess+ped_context.w+foot_line*ped_source.w)*smoothstep(.42,.64,relief_sample.b);
	float bio = clamp(max(moss,algae)+lichen+mould,0.,1.)*(steel?.37:1.);
	float rot = wood ? ped_d.y*soak*smoothstep(.28,.57,relief_sample.b)*(.54+crack) : 0.;
	float drift = .55+.45*dot(gn.xz,vec2(cos(ped_state.w),sin(ped_state.w)));
	float dusting = (1.-damp)*clamp((up*(1.-.34*sky)+recess*.33)*ped_d.z+ped_d.w*(foot_line*drift+up*.44),0.,1.)*(.56+.56*patchiness);
	float soot = max(ped_e.x,history.y)*wall*smoothstep(.32,.61,coarse.r)*smoothstep(.26,2.25,y);
	float frost = sky*clamp(ped_f.x*.62+ped_weather.z,0.,1.)*smoothstep(.38,.74,patchiness+.17*corner);
	float snow = sky*up*clamp(ped_f.y+ped_weather.y,0.,1.)*smoothstep(.13,.56,patchiness);
	float residue = max(ped_f.z*foot_line*max(recess,ped_context.w),history.w)*smoothstep(.37,.66,patchiness);
	float repair = max(history.z,ped_e.z*wall*step(.82,fract(uv.x*.43))*step(.77,fract(uv.y*.53))*smoothstep(.27,.58,coarse.g+.49*coarse.r));
	repair *= 1.-history.x;
	loss *= 1.-repair;
	vec3 under = steel ? vec3(.146,.151,.14) : (wood ? vec3(.184,.112,.056) : vec3(.255,.231,.205));
	if (ped_family==4) {under = mix(vec3(.42,.39,.31),vec3(.135,.092,.065),smoothstep(.31,.72,loss));}
	vec3 c = mix(sunbleached,under*(.52+.98*relief_sample.b),loss);
	if (indoors) {
		float stains = smoothstep(.48,.71,macro+.13*ped_source.y+.04*ped_source.z)*ped_d.z;
		if (room_id==0 && ped_family==4) {c *= 1.-.46*stains*max(foot_line,peel);}
		if (room_id==2) {c *= 1.-up*stains*.83; gloss = mix(gloss,.21,up*stains);}
		if (room_id==3) {c = mix(c,vec3(.48,.51,.51),.21*touched);}
	}
	c = mix(c,vec3(.16,.118,.063),tide*soak*.53);
	c = mix(c,vec3(.16,.053,.018)*(.44+relief_sample.b),oxide);
	c *= 1.-clamp(crack*.74+soak*.54+rot*.46+soot*.86+recess*ped_b.w*.16+impact*.68,0.,.94);
	c = mix(c,vec3(.38,.355,.287),salt*.44);
	c = mix(c,mix(vec3(.024,.04,.014),vec3(.103,.118,.049),relief_sample.b),bio*.91);
	c = mix(c,vec3(.205,.161,.116),dusting*(indoors?.36:.68));
	c = mix(c,vec3(.025,.04,.017),residue);
	c = mix(c,base*.87+vec3(.034,.03,.025),repair);
	// Fade the original painted marking. Never invent new wayfinding.
	if (ped_family==5) {c = mix(base,vec3(dot(base,vec3(.37))),ped_e.w*sky*erosion);}
	c = mix(c,vec3(.66,.72,.78),clamp(frost*.46+snow,0.,1.));
	c *= 1.-damp*(porous?.37:.19);
	float cover = clamp(oxide+dusting+bio+snow+frost*.46,0.,1.);
	float rough = mix(gloss,steel?.43:.89,loss);
	rough = mix(rough,.89,cover);
	rough = mix(rough,.23,clamp(damp*.78+residue*.34+touched*.32,0.,1.));
	mask = min(mask,1.55);
	base = max(vec3(0.),mix(base,mix(c,sunbleached,far_mix),mask));
	if (ped_debug>0) {
		float channel = ped_debug==1 ? corner : (ped_debug==2 ? recess : (ped_debug==3 ? sky : (ped_debug==4 ? soak : (ped_debug==5 ? touched : (ped_debug==6 ? ped_context.w : loss)))));
		base = vec3(channel);
	}
	mask = min(1.,mask)*(1.-far_mix);
	gloss = mix(gloss,rough,mask);
	conductor = mix(conductor,mix(conductor,steel?.78:0.,loss)*(1.-cover),mask);
	occlusion *= 1.-mask*clamp(crack*.53+recess*.29*ped_a.x+rot*.37+loss*.21+ped_context.w*.17,0.,.66);
	float strength = mask*clamp(loss+crack+bio*.46+rot+.41*oxide,0.,1.)*(1.-smoothstep(6.,16.,length(ray)));
	if (strength>.005) {
		vec3 bump = texture(ped_normal,uv+.067*coarse.r).rgb*2.-1.;
		mat3 frame = transpose(camera)*mat3(t,bit,gn);
		vec3 r = transpose(frame)*normal_v+vec3(0.,0.,1.);
		vec3 b = normalize(mix(vec3(0.,0.,1.),bump,strength))*vec3(-1.,-1.,1.);
		normal_v = normalize(frame*(r*dot(r,b)/max(r.z,.01)-b));
	}
#endif
}
