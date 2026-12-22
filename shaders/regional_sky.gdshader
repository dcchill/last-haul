// The visible deck moves continuously. Freeze the radiance pass between
// DayCycle samples so wind and camera steps never invalidate the reflection map.
shader_type sky;
#include "res://shaders/regional_clouds.gdshaderinc"
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform bool show_clouds = true;
uniform float cover = 0.0;
uniform float storm = 0.0;
uniform float twilight = 0.0;
uniform float night = 0.0;
uniform float disc = 1.0;
uniform float scatter = 0.0;
uniform float ambient_gain = 1.0;

void sky() {
	vec3 d = EYEDIR;
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.,1.,0.);
	float towards = clamp(dot(d,sun),0.,1.);
	float alt = max(0.,d.y);
	float t = AT_CUBEMAP_PASS ? 0. : lh_sky_time;
	vec3 eye = AT_CUBEMAP_PASS ? vec3(0.) : lh_air.xyz;
	vec2 slope = d.xz / sqrt(alt*alt+.011);
	vec2 uv = deck_uv(eye,slope,t);
	float mass = deck_mass(uv);
	vec2 detail_uv = uv * 3.8 + vec2(mass*.22,.00044*t);
	// Cloud shoulders catch more sunlight than the deep core below.
	float shoulder = deck_mass(uv + normalize(sun.xz+vec2(.0001))*.019);
	float detail = texture(cloud_field,detail_uv).g;
	float curls = texture(cloud_field,detail_uv*3.7+detail*.16).r;
	float front = storm*smoothstep(-.58,.48,-d.x+.24*mass);
	float thickness = mass*.72 + detail*.21 + curls*.07 + front*.11;
	float edge = .69 - cover*.39;
	float fringe = mix(.024,.065,smoothstep(.12,.71,cover));
	float opacity = show_clouds ? smoothstep(edge-fringe,edge+.082,thickness) : 0.;
	float belly = smoothstep(edge-.03,edge+.26,thickness + .48*(shoulder-mass));
	// Higher ice streaks shear across gaps in the lower broken deck.
	// Patchy cirrus in a separate layer. A continuous stretched noise
	// field made parallel speed lines across the entire clear sky.
	vec2 high = slope * vec2(.087,.24) + vec2(-.00048,.00012)*t;
	float ice = texture(cloud_field,high*.54).r;
	high.y += .083*ice;
	float streak = smoothstep(.43,.78,texture(cloud_field,high+mass*.035).g);
	vec3 air = mix(zenith,vec3(.09,.12,.16),cover*.64);
	air = mix(air,vec3(.052,.083,.15),twilight);
	if (show_clouds) { air += streak * .026 * smoothstep(.45,.68,ice) * (1.-cover); }
	vec3 rim = mix(vec3(1.06,1.04,1.),vec3(.69,.34,.17),twilight);
	vec3 base = mix(vec3(.19,.243,.295),vec3(.11,.105,.142),twilight);
	base *= 1.-.49*front;
	vec3 cloud = mix(rim,base,clamp(.29+belly*.76+cover*.17,0.,1.));
	cloud *= .81+.27*detail+.08*curls;
	air = mix(air,cloud,opacity*smoothstep(.07,.32,alt));
	float through = 1.-opacity*(.62+.36*belly);
	vec3 halo = mix(vec3(.99,.92,.79),vec3(1.,.43,.17),twilight);
	air += disc*halo*through*(.25*pow(towards,7.)+.68*pow(towards,60.));
	air += disc*halo*twilight*pow(towards,5.)*exp(-abs(alt-.13)*8.)*(1.-.75*cover);
	vec3 dark = vec3(.007,.014,.026)+vec3(.014,.020,.029)*opacity;
	dark += min(1.,disc*3.125)*vec3(.05,.077,.122)*pow(towards,32.)*through;
	air = mix(air,dark,night);
	vec3 haze = horizon;
	if (LIGHT0_ENABLED) {
		haze += LIGHT0_COLOR * LIGHT0_ENERGY * pow(towards,8.) * scatter;
	}
	vec3 col = mix(haze,air,smoothstep(.0,.38,alt));
	if (!AT_CUBEMAP_PASS) {
		float angle = acos(towards);
		float core = 1.-smoothstep(.0042,.0065,angle);
		col += mix(halo,vec3(.59,.74,.96),night)*disc*through*through*(core*8.+exp(-angle*52.)*.9);
	}
	col = mix(col,vec3(.087,.085,.079)*(1.-night*.94),smoothstep(.0,.36,-d.y));
	// The visible vault subtends much less of the frame than the lower
	// hemisphere of the irradiance map. Return diffuse terrain bounce.
	if (AT_CUBEMAP_PASS) {
		col = col*ambient_gain + night*vec3(.041,.052,.064);
	}
	COLOR = col;
}
