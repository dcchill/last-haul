shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D drifts : filter_linear_mipmap, repeat_disable;
uniform sampler2D features : filter_linear_mipmap, repeat_disable;
uniform sampler2D sweep : filter_linear_mipmap, repeat_disable;
uniform sampler2D bed_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bed_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D bed_arm : filter_linear_mipmap;
uniform sampler2D crust_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D crust_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D crust_roughness : filter_linear_mipmap;
uniform sampler2D salt_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D salt_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D salt_arm : filter_linear_mipmap;
uniform sampler2D tarmac_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tarmac_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tarmac_arm : filter_linear_mipmap;
uniform sampler2D tread_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tread_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tread_arm : filter_linear_mipmap;
uniform sampler2D lake_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lake_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D lake_roughness : filter_linear_mipmap;
uniform sampler2D ridge_diffuse : source_color, filter_linear_mipmap;
uniform sampler2D ridge_nor_gl : hint_normal, filter_linear_mipmap;
uniform sampler2D ridge_arm : filter_linear_mipmap;
uniform bool backdrop = false;
uniform float accumulation = .28;
varying vec3 world;
varying vec3 surface;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface = NORMAL;
}

float mono(vec3 c) {return dot(c,vec3(.31,.55,.14));}
vec3 unpack_snow(vec2 rg) {return vec3(rg.x*2.-1.,0.,1.-2.*rg.y);}

void fragment() {
	vec3 n = normalize(surface);
	vec2 p = world.xz;
	float distance_m = length(CAMERA_POSITION_WORLD-world);
	float near_weight = 1.-smoothstep(62.,219.,distance_m);
	// At the outer bands project the same aerial scan at two bearings to
	// break up slope-sized repeats. Keep high scoured ribs free of growth.
	mat2 drift_axis = mat2(vec2(.832,.555),vec2(-.555,.832));
	vec2 lee = p*drift_axis;
	vec2 mass_uv = lee/80.;
	vec3 aerial = texture(ridge_diffuse,mass_uv).rgb;
	float hollows = texture(ridge_diffuse,p/47.).r;
	vec2 terrain_arm = texture(ridge_arm,mass_uv).rg;
	float dunes = mono(aerial)*.74+hollows*.26;
	if (!backdrop) {
		float glaze = mix(textureLod(ridge_diffuse,mass_uv,3.2).r,dunes,smoothstep(34.,108.,distance_m));
		dunes = dunes*.2+.8*glaze;
	}
	float wind = .13*n.x-.089*n.z;
	float bank = smoothstep(.77,.945,n.y+wind*.45+(dunes-.29)*.42+accumulation*.08);
	vec3 color;
	vec3 bump;
	float gloss;
	float occlusion;
	if (backdrop) {
		float timber = (1.-smoothstep(133.,225.,world.y))*smoothstep(.65,.93,n.y);
		vec3 steep = vec3(.077,.081,.093)*(.38+2.*hollows);
		vec3 snow = mix(vec3(.58,.67,.77)*(.65+dunes),aerial*vec3(.83,.98,1.18),timber);
		color = mix(steep,snow,bank);
		bump = unpack_snow(texture(ridge_nor_gl,mass_uv).rg);
		occlusion = terrain_arm.r;
		gloss = max(.68,terrain_arm.g);
	} else {
		vec2 survey = (p+601.)/1202.;
		vec3 mask = texture(features,survey).rgb;
		// Use exactly the same seed, amplitude and drift as Snow.contact.
		float depth = (texture(drifts,survey).r*2.-1.)*.69+accumulation*.52;
		float pillow = smoothstep(.04,.49,depth);
		float bare = 1.-smoothstep(-.19,.098,depth);
		vec2 drift = lee*vec2(.11,.48)+dunes*.22;
		vec2 ridge = texture(crust_nor_gl,drift).rg*2.-1.;
		vec2 grain = p/2.5;
		vec3 snow = texture(crust_diffuse,grain).rgb;
		vec3 frost = unpack_snow(texture(crust_nor_gl,grain).rg);
		frost.xz += drift_axis*(ridge*vec2(.34,-1.14));
		snow *= vec3(.79,.87,.97)*(.68+dunes*.48+wind+.19*pillow);
		float softness = texture(crust_roughness,grain).r;
		vec3 w = pow(abs(n),vec3(5.));
		w /= max(.001,w.x+w.y+w.z);
		vec3 stone_uv = world/2.7;
		vec3 ledge = texture(bed_diffuse,stone_uv.zy).rgb*w.x + texture(bed_diffuse,stone_uv.xz).rgb*w.y + texture(bed_diffuse,stone_uv.xy).rgb*w.z;
		vec2 yz = texture(bed_nor_gl,stone_uv.zy).rg*2.-1.;
		vec2 xz = texture(bed_nor_gl,stone_uv.xz).rg*2.-1.;
		vec2 xy = texture(bed_nor_gl,stone_uv.xy).rg*2.-1.;
		vec3 seams = vec3(0.,-yz.y,yz.x)*w.x+vec3(xz.x,0.,-xz.y)*w.y+vec3(xy.x,-xy.y,0.)*w.z;
		vec2 rock_arm = texture(bed_arm,stone_uv.xz).rg;
		vec3 stone = vec3(.49,.51,.56)*mono(ledge)*(.66+hollows);
		float scour = bare*(.59+wind);
		float cover = smoothstep(.29,.78,bank+.29*pillow+(mono(ledge)-.2)*.86-.56*scour);
		color = mix(stone,snow,cover);
		bump = mix(.87*seams,1.27*frost,cover);
		gloss = mix(rock_arm.g,clamp(softness,.69,.96),cover);
		occlusion = mix(rock_arm.r,terrain_arm.r*.22+.78,cover);
		if (mask.r+mask.b>.001) {
			// Road and footway distances come from distinct surveyed splines.
			// Signed-off widths retain the two outer rows of traffic wands.
			vec3 track = texture(sweep,(p+600.)/1200.).rgb;
			vec2 aggregate = p*.50;
			vec2 ballast = p*.37;
			vec3 grit = texture(salt_diffuse,ballast).rgb;
			vec3 gravel = unpack_snow(texture(salt_nor_gl,ballast).rg);
			vec2 gravel_arm = texture(salt_arm,ballast).rg;
			vec3 road = texture(tarmac_diffuse,aggregate).rgb;
			vec3 chips = unpack_snow(texture(tarmac_nor_gl,aggregate).rg);
			vec2 road_arm = texture(tarmac_arm,aggregate).rg;
			float drift_in = smoothstep(.20,.64,dunes+(mono(grit)-.22)*.53+.31*accumulation);
			float edge = (dunes-.32)*1.16 + .71*(mono(grit)-.22) + .054*chips.x;
			float side = track.r*8.;
			float route = (1.-smoothstep(3.21,3.88,side+edge))*smoothstep(.14,.83,mask.r);
			float path = (1.-smoothstep(1.02,1.73,track.g*8.+edge))*(1.-route);
			float yard = smoothstep(.77,1.,mask.b)*(1.-path);
			// Unfold the two three-metre lanes. The Snow 05 tread scan has
			// paired chevrons 1.6 m apart. Break the lines near turns and fills.
			float bearing = track.b*PI;
			vec2 along = vec2(sin(bearing),cos(bearing));
			vec2 across = vec2(along.y,-along.x);
			vec2 run = vec2(side+.088*sin(dot(p,along)*.116)+.057*edge,dot(p,along))/3.;
			vec3 tread = texture(tread_diffuse,run).rgb;
			vec2 cut = texture(tread_nor_gl,run).rg*2.-1.;
			vec2 tread_channels = texture(tread_arm,run).rg;
			vec2 cuts = across*cut.x-along*cut.y;
			float ground_snow = smoothstep(.06,.47,mono(tread));
			float ice_cover = mix(.28,.86,drift_in)+.13*accumulation;
			float pack = clamp(ground_snow*ice_cover+.18*drift_in,0.,1.);
			float verge = smoothstep(2.84,3.53,side);
			vec3 dark = road*vec3(.64,.72,.77);
			vec3 shingle = grit*vec3(.73,.87,1.);
			vec3 lane = mix(mix(dark,shingle,verge*.69),snow*.94,pack);
			vec3 surface_chip = mix(chips,gravel,verge*.66);
			vec3 track_n = mix(surface_chip,frost,pack) + vec3(cuts.x,0.,cuts.y)*.67;
			float yard_ice = clamp(.49*drift_in+accumulation*.34+.26,.15,.94);
			vec3 apron = mix(shingle*.68,snow,yard_ice);
			color = mix(color,apron,yard);
			bump = mix(bump,mix(gravel,frost,yard_ice),yard);
			gloss = mix(gloss,mix(gravel_arm.g,.89,yard_ice),yard);
			vec3 walk = mix(shingle*.86,snow*.85,drift_in*.66);
			color = mix(color,walk,path);
			bump = mix(bump,mix(gravel,frost,drift_in*.7),path);
			gloss = mix(gloss,gravel_arm.g,path);
			color = mix(color,lane,route);
			bump = mix(bump,track_n,route);
			occlusion = mix(occlusion,gravel_arm.r,path);
			occlusion = mix(occlusion,road_arm.r*tread_channels.r,route);
			gloss = mix(gloss,mix(road_arm.g,tread_channels.g,pack),route);
		}
		if (mask.g>.01) {
			// Trapped bubbles and pressure plates below a scoured top. Preserve
			// continuous load-bearing ice wherever contact lowers traction.
			vec2 lake_uv = (lee+.53*sin(lee.yx*.15))/9.;
			vec3 plate = texture(lake_diffuse,lake_uv).rgb;
			vec2 n_ice = texture(lake_nor_gl,lake_uv).rg*2.-1.;
			float rough = texture(lake_roughness,lake_uv).r;
			float edge = smoothstep(.32,.8,mask.g);
			float spindrift = smoothstep(.31,.57,dunes*.61+.27*depth+.19*accumulation+.068*ridge.y+.105*sin(lee.y*.82+.22*lee.x+dunes*6.));
			vec3 water = mix(plate*vec3(.49,.68,.81)+vec3(.013,.039,.072),snow*.84,spindrift);
			vec2 slope = drift_axis*(n_ice*vec2(.62,-.62));
			color = mix(color,water,edge);
			bump = mix(bump,mix(vec3(slope.x,0.,slope.y),frost,spindrift),edge);
			gloss = mix(gloss,mix(.145+rough*.41,.86,spindrift),edge);
		}
	}
	bump -= n*dot(bump,n);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*bump*(backdrop ? .31 : .33+.64*near_weight));
	ROUGHNESS = clamp(gloss,.105,.97);
	AO = occlusion;
	ALBEDO = color;
}
