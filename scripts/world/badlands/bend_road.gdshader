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
	float shoulder = smoothstep(3.74-aa,4.15+aa,crossfall+eroded-.33);
	if (UV.y < -14.) { shoulder=1.; }
	float distance_fade = smoothstep(36.,170.,length(VERTEX));
	vec3 aggregate=vec3(.18,.112,.067)*(.08+.98*stone+.63*dirt+.51*gravel+.51*patch);
	vec3 coal = (tar*vec3(.25,.275,.30)+vec3(.015,.017,.019))*(.84-.125*ruts+.47*stone+.25*patch);
	coal = mix(coal,aggregate,smoothstep(3.12,4.57,crossfall+eroded*.35)*.74);
	float paint = clamp(.07+wear*.75+patch*.12,.07,.94)*(1.-distance_fade);
	if(UV.y<-.1){ paint=0.; }
	coal = mix(coal,vec3(.48,.44,.39),edge*paint);
	coal = mix(coal,vec3(.61,.35,.047),line*paint);
	// Continuous embankment. Break up the bitumen with mineral colour,
	// keeping the entire gravel fill opaque down to the terrain.
	aggregate *= .89+.23*runoff+.19*gravel;
	aggregate *= mix(.72+1.05*runoff,1.17+.48*stone,smoothstep(4.,5.5,crossfall));
	ALBEDO = mix(coal,aggregate,shoulder)*cloud_shadow(vec3(pos.x,elevation,pos.y));
	ROUGHNESS = mix(.72-.09*ruts,.91,shoulder);
	vec2 bump = mix(texture(cracks,road).rg,texture(pebbles,pos*.44).rg,shoulder)-.5;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(bump.x,0.,-bump.y,0.)).xyz*1.24);
	// Faint, moving sky glints at grazing angles only. Stay on the
	// pavement surface so silhouettes and sights are never refracted.
	float air = heat*(1.-shoulder)*smoothstep(42.,106.,length(VERTEX))*(1.-distance_fade*.64);
	float eddy = texture(grit,pos*vec2(.21,.058)+vec2(lh_sky_time*.12,0.)).r;
	EMISSION = vec3(.12,.154,.175)*air*smoothstep(.035,.28,eddy)*smoothstep(.92,1.,1.-abs(dot(NORMAL,VIEW)));
	SPECULAR=.21;
}
