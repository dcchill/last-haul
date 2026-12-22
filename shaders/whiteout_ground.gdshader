shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D drifts : filter_linear_mipmap, repeat_disable;
uniform sampler2D features : filter_linear_mipmap, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snowfield : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shadow : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool backdrop = false;
uniform float accumulation : hint_range(0.0,1.0) = 0.18;

varying vec3 point;
varying vec3 ground_normal;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	ground_normal = NORMAL;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y)*a.z);
}

float noise(vec2 at) {
	vec2 p = floor(at);
	vec2 t = smoothstep(vec2(0.), vec2(1.), fract(at));
	return mix(mix(hash(p),hash(p+vec2(1,0)),t.x),
		mix(hash(p+vec2(0,1)),hash(p+vec2(1,1)),t.x),t.y);
}

// Old pressure seams under solid ice. Domain offsets bend the fractures
// slightly. Only scattered, snow-filled sections catch the light.
float fracture(vec2 p) {
	vec2 cell = floor(p);
	vec2 uv = fract(p);
	vec2 nearest = vec2(5.);
	for (int y=-1; y<=1; y++) {
		for (int x=-1; x<=1; x++) {
			vec2 offset = vec2(float(x),float(y));
			vec2 xy = cell+offset;
			vec2 delta = offset+.08+.84*vec2(hash(xy),hash(xy+19.47))-uv;
			float d = dot(delta,delta);
			nearest = vec2(min(nearest.x,d),min(nearest.y,max(nearest.x,d)));
		}
	}
	float edge = nearest.y-nearest.x;
	float footprint = max(.003,fwidth(edge));
	return (1.-smoothstep(.001,.009+footprint,edge))*.016/(.016+footprint);
}

void fragment() {
	vec2 xz = point.xz;
	vec3 n = normalize(ground_normal);
	vec2 uv = xz * mat2(vec2(.79,.62),vec2(-.62,.79));
	float weathering = noise(uv*.037)*.52 + noise(xz*.15)*.32 + noise(uv*.51)*.16;
	float lee = clamp(.45 + .44*n.x - .22*n.z + (weathering-.48)*.7, .0, 1.);
	float snowline = .943 + .26*(weathering-.5) - accumulation*.048;
	float snow = smoothstep(snowline-.08, snowline+.025, n.y+.04*(lee-.5));
	vec3 rock = vec3(.046,.055,.074)*(.45+weathering);
	vec3 powder = mix(vec3(.285,.385,.535), vec3(.72,.785,.865), lee);
	float roughness = .93;
	if (!backdrop) {
		vec3 mask = texture(features,(xz+601.)/1202.).rgb;
		float distance_m = length(CAMERA_POSITION_WORLD-point);
		float detail = 1.-smoothstep(75.,260.,distance_m);
		vec2 strata = vec2(uv.x+uv.y*.41,point.y+uv.y*.21);
		vec3 a = texture(stone, strata*vec2(.117,.24)).rgb;
		float fleck = texture(stone,uv*.79).r;
		float layers = noise(strata*vec2(.085,.58));
		float bench = smoothstep(.78,.966,n.y);
		rock *= (.29 + a*5.2)*(.39+1.22*layers);
		snow = smoothstep(.13,.78,snow+(a.r-.24)*.55+(layers-.5)*.38);
		snow = mix(snow*.48,snow,bench);
		// Only undisturbed ground receives deep pillows. Keep the lanes,
		// frozen lake and walks governed by their existing contact masks.
		vec2 map_uv = (xz+601.)/1202.;
		float depth = (texture(drifts,map_uv).r*2.-1.)*.69+accumulation*.52;
		float wild = 1.-smoothstep(.06,.44,max(mask.r,max(mask.g,mask.b)));
		float pillow = smoothstep(.08,.52,depth)*wild;
		float scour = (1.-smoothstep(-.19,.15,depth))*wild;
		float sastrugi = noise(vec2(uv.x*.88,uv.y*3.2+2.*weathering));
		float crust = noise(vec2(uv.x*.29,uv.y*1.78+weathering*2.6+sastrugi*.17));
		float exposed = smoothstep(.42,.83,crust*.56+weathering*.56+fleck*.41);
		snow = mix(snow,1.,pillow*bench*.82);
		snow *= 1.-scour*exposed*(.37+.46*(1.-bench));
		powder *= .94+.18*pillow+.1*crust-.13*scour;
		vec2 packed_uv = uv*.45 + .14*weathering;
		float trough = texture(shadow,packed_uv).r;
		vec3 crystals = texture(snowfield,packed_uv).rgb;
		float sweep = texture(snowfield,vec2(uv.x*.071,uv.y*.18+weathering*.34)).r;
		powder *= .75 + fleck*.55 + (sastrugi-.5)*.20;
		powder *= mix(vec3(1.),clamp((crystals+.18)*(.45+.81*sweep)*(.32+.84*trough),vec3(.48),vec3(1.21)),detail);
		float edges = (weathering-.5)*.52 + (fleck-.25)*.32;
		float road = smoothstep(.18,.88,mask.r+edges);
		float yard = smoothstep(.65,1.,mask.b+edges*.2);
		vec3 pavement = texture(asphalt, xz*.224).rgb;
		float dust = smoothstep(.32,.88,weathering+.15*sastrugi+fleck*.11 + accumulation*.24);
		// Ploughed lanes retain the rough aggregate and dirty shoulder even
		// in diffuse light. Storm accumulation slowly obscures the contrast.
		float swept = smoothstep(.56,.96,mask.r)*(.92-.45*accumulation);
		float shoulder = sin(3.14159*mask.r);
		float grit = smoothstep(.16,.83,weathering+.28*fleck);
		vec3 asphalt_mix = pavement*.71 + vec3(.034,.043,.059);
		vec3 packed = mix(asphalt_mix, powder*.77, dust*(1.-swept*.76));
		vec3 base = mix(rock, powder, snow);
		vec3 yard_snow = mix(packed*.63, powder*.52, smoothstep(.41,.83,grit+.24*accumulation));
		base = mix(base, yard_snow, yard*.94);
		base = mix(base, packed, road);
		base = mix(base, mix(asphalt_mix,rock,.54), shoulder*.54*grit);
		roughness = mix(.94,.61,swept*(1.-.42*dust));
		// Walks combine the packed apron and a narrow strip of aggregate.
		// Windblown snow collects in the grit, especially at the margins.
		float walk = smoothstep(.16,.54,min(mask.r,mask.b)+edges*.28);
		float drift_cover = smoothstep(.49,1.12,dust*.5+accumulation*.52+fleck*.19);
		vec3 ballast = vec3(.071,.075,.081)*(.54+fleck*2.1+grit*.4);
		base = mix(base,mix(ballast,powder*.58,drift_cover),walk*.96);
		roughness = mix(roughness,.84,walk);
		float ice = smoothstep(.32,.79,mask.g);
		if (ice>.001) {
			// Mineral inclusions beneath old wind-scoured ice. These
			// are fixed marks under a continuous, solid surface.
			vec2 vein = uv+vec2(crust*.27,sastrugi*.14)+fleck*.038;
			float sediment = noise(vein*.307);
			float seam = fracture(vein*.118)*smoothstep(.25,.69,sediment)*detail;
			float drift = noise(vec2(uv.x*.126,uv.y*.56+weathering*1.72));
			float bloom = texture(shadow,vein*.92).r;
			float frost = smoothstep(.48,.71,weathering+fleck*.39+drift*.24+
				accumulation*.29-.24+.18*(crust-.5)+.12*(bloom-.5));
			vec3 ice_color = mix(vec3(.028,.071,.111),vec3(.134,.228,.299),sediment);
			ice_color *= (.35+.66*drift+fleck*.81)*(.86+.23*bloom);
			ice_color += vec3(.33,.57,.7)*(seam*(.14+.37*crust)+.17*smoothstep(.51,.79,fleck)*detail);
			base = mix(base,mix(ice_color,powder*.78,frost),ice);
			roughness = mix(.91,.14+.54*frost+.13*drift+.09*crust,ice);
		}
		vec2 micro = texture(grain,packed_uv).rg*2.-1.;
		micro.y = -micro.y;
		micro = mat2(vec2(.79,.62),vec2(-.62,.79))*micro;
		vec2 crest = texture(grain,vec2(uv.x*.105,uv.y*.53+weathering*.23)).rg*2.-1.;
		crest = mat2(vec2(.79,.62),vec2(-.62,.79))*vec2(crest.x*.29,-crest.y);
		micro = mix(micro,micro*.6+crest*.98,wild*snow);
		vec3 bumps = vec3(micro.x,0.,micro.y);
		bumps -= n*dot(bumps,n);
		roughness -= .19*scour*(1.-snow*.51);
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*bumps*detail*mix(.68,.074+.31*roughness,ice));
		ALBEDO = base;
	} else {
		float outcrop = noise(vec2(uv.x*.031,point.y*.098+uv.y*.027));
		float wind = noise(uv*.019);
		float fissure = noise(vec2(uv.y*.067+point.y*.019,point.y*.031));
		float face = smoothstep(.77,.956,n.y+.118*(fissure-.5)+.21*(wind-.5));
		ALBEDO = mix(rock*(.71+outcrop),powder,smoothstep(.14,.89,snow*face+.31*(wind-.5)+.28*(outcrop-.5)));
	}
	ROUGHNESS = roughness;
}
