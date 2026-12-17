shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec3 origin;
uniform vec3 wrist;
uniform vec3 target;
uniform float elapsed;
uniform float growth;
uniform bool lash;
varying float seed;
varying vec3 ring_tangent;

// A continuous marrow, six interlocking lobes, four hooks and seven fine
// fibres. Each fibre has a different attachment, length and response lag.
vec4 spine(float u, float id, vec3 across, vec3 up, float span) {
	float phase = id * 2.39996;
	float fine = step(10.5,id);
	float loose = step(6.5,id);
	float start = loose * (.07 + .24 * fract(id*.631));
	float finish = 1. - loose*(.012 + .17*fract(id*.327)) - fine*.035;
	float along = mix(start,finish,u);
	float root = clamp(.22 / (span+.22),.055,.36);
	float s = clamp((along-root)/(1.-root),0.,1.);
	float w = smoothstep(0.,.45,span) * growth;
	float load = lash ? 1. : .22;
	float motion = elapsed*7.5 - s*3. - loose*(.55+.52*fract(id*.81));
	float twist = phase + s*6.9 + .47*sin(s*8.+phase+motion) - motion*.52;
	vec3 radial = cos(twist)*across + sin(twist)*up;
	vec3 center = mix(origin,wrist,min(along/root,1.)) + (target-wrist)*s;
	float bend = sin(s*3.14159265)*w;
	// Alternate tension and sag. The middle follows the wrist through the sweep.
	center += bend*(across*(.085*sin(6.*s-motion)-.19*load*sin((elapsed-.31)*8.))
		+up*(.092*sin(s*7.-motion*.65)-.145));
	float surge = smoothstep(.04,.74,s);
	float bulk = (.078 + (.024+.21*load)*surge) * growth;
	bulk *= 1. + .072*sin(18.*s-motion*2.) + .037*sin(28.*s+phase);
	bulk *= smoothstep(0.,root*.86,along) * (1.-smoothstep(.83,1.,s));
	float width = bulk*.84;
	if (id>.5) {
		center += radial*bulk*(.74+.13*sin(s*13.+phase));
		width = bulk*(.44+.083*cos(phase+s*10.));
	}
	if (loose>.5) {
		float fan = sin(u*3.14159265)*(.35+.65*s);
		float arc = (.30+.31*fract(id*.236))*load;
		float flick = smoothstep(.56,1.,u);
		float theta = phase+u*2.4+.66*sin(7.*u-motion+phase)+flick*(u-.56)*3.7;
		vec3 curl = across*cos(theta)+up*sin(theta);
		center += w*arc*(curl*fan+flick*(.61*radial+.48*curl));
		center -= (target-wrist)*flick*flick*.075*load;
		width = mix(.076,.024,fine)*(.66+.47*fract(id*.79)) * growth
			* smoothstep(0.,.16,u)*(1.-smoothstep(.57,1.,u))*(.38+.62*load);
	}
	return vec4(center,max(.0001,width));
}

void vertex() {
	float id = UV2.x;
	float u = UV.y;
	vec3 direction = normalize(target-wrist);
	vec3 across = normalize(cross(direction,abs(direction.y)<.98 ? vec3(0,1,0) : vec3(1,0,0)));
	vec3 up = cross(across,direction);
	float span = length(target-wrist);
	vec4 a = spine(u,id,across,up,span);
	vec4 prev = spine(max(0.,u-.006),id,across,up,span);
	vec4 next = spine(min(1.,u+.006),id,across,up,span);
	vec3 axis = normalize(next.xyz-prev.xyz+direction*.00001);
	// Project the original ring plane into the bend with minimal twist.
	vec3 x = normalize(across - (direction+axis)*dot(across,axis)/max(.001,1.+dot(direction,axis)));
	vec3 y = cross(x,axis);
	float angle = UV.x*6.2831853;
	vec3 radial = x*cos(angle)+y*sin(angle);
	float groove = angle*3.+u*10.+id*1.73+sin(u*23.+id);
	float radius = a.w*(1.+.079*sin(groove)+.032*sin(groove*2.+u*12.));
	VERTEX = a.xyz+radius*radial;
	float slope = (next.w-prev.w)/max(.0001,length(next.xyz-prev.xyz));
	vec3 tangent = y*cos(angle)-x*sin(angle);
	NORMAL = normalize(radial-axis*slope-tangent*.21*cos(groove));
	ring_tangent = (MODELVIEW_MATRIX*vec4(tangent,0.)).xyz;
	seed = id;
}

void fragment() {
	// Stretch wet streaks lengthwise and break up the reflection across ridges.
	float v = UV.y;
	float a = UV.x*6.2831853+seed;
	float wave = sin(24.*v+seed)+.45*sin(53.*v+a*2.);
	float bands = a*9.+v*13.+wave;
	float line = sin(bands)*.55 + .27*sin(3.*bands+wave)+.18*sin(8.*bands-v*40.);
	float streak = sin(a*3.+v*17.+wave);
	float glint = smoothstep(.5,1.,streak);
	vec3 n = normalize(NORMAL+ring_tangent*(line*.128+.055*streak));
	NORMAL = n;
	// Long bundles of torn muscle under a slick, translucent fascia. The
	// pattern uses ring coordinates so it travels with the moving tissue.
	float bruise = sin(3.*a+21.*v+1.8*wave)+.63*sin(a*7.-v*47.+wave);
	float grain = sin(41.*a+91.*v+3.*wave+sin(a*11.-v*57.));
	float muscle = smoothstep(-1.25,1.5,bruise+.32*line+.12*grain);
	float split = abs(sin(2.*a+10.*v+.73*wave+.31*sin(a*5.-v*39.)));
	float vein = (1.-smoothstep(.03,.14,split))*smoothstep(-.4,.55,sin(v*29.+seed));
	float film = smoothstep(.76,.99,line+.27*streak)*smoothstep(-.6,.45,bruise);
	vec3 meat = mix(vec3(.048,.0023,.006),vec3(.34,.021,.026),muscle);
	meat *= .85+.17*line+.06*grain+.12*sin(seed*9.);
	meat = mix(meat,vec3(.023,.001,.004),vein*.85);
	meat = mix(meat,vec3(.48,.165,.115),film*.54);
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float crown = pow(smoothstep(.35,.99,reflected.y),5.);
	ALBEDO = meat+vec3(.10,.065,.054)*crown*(.68+.32*streak);
	ROUGHNESS = clamp(.22+.066*line-.066*glint+.042*sin(v*65.+seed)+.05*vein,.115,.36);
	SPECULAR = .46;
	CLEARCOAT = .62;
	CLEARCOAT_ROUGHNESS = .15;
}
