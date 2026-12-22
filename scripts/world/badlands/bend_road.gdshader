shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/regional_clouds.gdshaderinc"
varying float elevation;
uniform float heat = 0.;
uniform sampler2D pavement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cracks : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pebbles : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 pos;

void vertex() {
	pos = VERTEX.xz;
	elevation = VERTEX.y;
}

void fragment() {
	vec2 road = pos*.294;
	float crossfall = abs(UV.x);
	float aa = max(.01, fwidth(UV.x)*.48);
	float stone = texture(grit, pos*.44).r;
	float dirt = texture(grit, pos*.072).g;
	float gravel = texture(grit, pos*1.91).r;
	float patch = texture(grit, pos*.019).g;
	vec2 angled = vec2(.74*pos.x+.67*pos.y,.74*pos.y-.67*pos.x);
	vec3 tar = texture(pavement, road).rgb;
	tar = mix(tar, texture(pavement, angled*.091).rgb, .46);
	float ruts = 1.-smoothstep(.1,.52,abs(abs(crossfall-1.73)-.88));
	float wear = smoothstep(.37,.74,dirt*.32+stone*.34+gravel*.8+tar.r*.71);
	float edge = 1.-smoothstep(.038,.038+aa,abs(crossfall-3.41));
	float line = 1.-smoothstep(.054,.054+aa,abs(UV.x));
	float cycle = abs(mod(UV.y,12.)-6.);
	line *= 1.-smoothstep(1.71,1.81+min(fwidth(UV.y),1.),cycle);
	float eroded = .31*stone+.32*dirt+.25*gravel+.67*patch;
	float runoff = texture(grit, pos*.183+vec2(.63,.12)).b;
	// Chipped seal and loose aggregate intrude at discontinuous intervals.
	float spall = smoothstep(.23,.53,patch*.53+dirt*.42+gravel*.38);
	float broken = crossfall + (eroded-.33)*1.56 + .36*spall;
	float shoulder = smoothstep(3.76-aa,4.04+aa,broken);
	if (UV.y < -14.) { shoulder=1.; }
	float distance_fade = smoothstep(36.,170.,length(VERTEX));
	vec3 aggregate=vec3(.18,.112,.067)*(.08+.98*stone+.63*dirt+.51*gravel+.51*patch);
	vec3 coal = (tar*vec3(.25,.275,.30)+vec3(.015,.017,.019))*(.84-.125*ruts+.47*stone+.25*patch);
	coal = mix(coal,aggregate,smoothstep(3.12,4.57,crossfall+eroded*.35)*.74);
	float paint = clamp(.07+wear*.75+patch*.12,.07,.94)*(1.-distance_fade);
	if(UV.y<-.1){ paint=0.; }
	float abrasion = smoothstep(.14,.43,gravel+.28*dirt);
	paint *= mix(1.,.39,abrasion*max(ruts,spall));
	coal = mix(coal,vec3(.48,.44,.39),edge*paint);
	coal = mix(coal,vec3(.61,.35,.047),line*paint);
	// Continuous embankment. Break up the bitumen with mineral colour,
	// keeping the entire gravel fill opaque down to the terrain.
	float drift = smoothstep(3.25,5.7,broken);
	aggregate *= (.72+.38*runoff+.58*gravel)*mix(.86,1.32,spall);
	vec3 loose = texture(grit,angled*.65).rgb;
	aggregate = mix(aggregate,loose*vec3(.51,.5,.47),drift*.42);
	aggregate *= mix(.72+1.05*runoff,1.17+.48*stone,smoothstep(4.,5.5,crossfall));
	// Short unsealed streets have a constant longitudinal UV of -20.
	// Avoid a uniform ribbon of brown between the pavement and curbs.
	// Vehicles compact two pairs of lighter, smoother tracks, broken at
	// the turns and where wash-in covers the wheel paths.
	float rolled = 0.;
	if (UV.y < -14.) {
		float path = abs(abs(crossfall-1.88)-1.08);
		float wheel = 1.-smoothstep(.07,.51,path+.31*(runoff-.32));
		rolled = wheel*(.31+.69*smoothstep(.12,.47,patch+gravel*.28));
		vec3 fines = mix(vec3(.178,.129,.086),vec3(.32,.241,.17),smoothstep(.16,.49,patch));
		aggregate = mix(aggregate,fines*(.57+stone+.57*dirt),.51+.16*rolled);
		aggregate *= (.91+.21*rolled)*(.79+.76*gravel);
	}
	ALBEDO = mix(coal,aggregate,shoulder)*cloud_shadow(vec3(pos.x,elevation,pos.y));
	ROUGHNESS = mix(.72-.09*ruts,.91-.16*rolled,shoulder);
	vec2 bump = mix(texture(cracks,road).rg,texture(pebbles,pos*.44).rg,shoulder)-.5;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(bump.x,0.,-bump.y,0.)).xyz*1.24);
	// Faint, moving sky glints at grazing angles only. Stay on the
	// pavement surface so silhouettes and sights are never refracted.
	float air = heat*(1.-shoulder)*smoothstep(42.,106.,length(VERTEX))*(1.-distance_fade*.64);
	float eddy = texture(grit,pos*vec2(.21,.058)+vec2(lh_sky_time*.12,0.)).r;
	EMISSION = vec3(.12,.154,.175)*air*smoothstep(.035,.28,eddy)*smoothstep(.92,1.,1.-abs(dot(NORMAL,VIEW)));
	SPECULAR=.21;
}
