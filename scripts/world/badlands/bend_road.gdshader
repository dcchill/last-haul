shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/regional_clouds.gdshaderinc"
#include "res://scripts/world/badlands/paving.gdshaderinc"
varying float elevation;
uniform float heat = 0.;
varying vec2 pos;

void vertex() {
	pos = VERTEX.xz;
	elevation = VERTEX.y;
}

void fragment() {
	float x=abs(UV.x);
	float aa=max(.007,fwidth(UV.x)*.47);
	vec2 along=vec2(.74*pos.x+.67*pos.y,.74*pos.y-.67*pos.x);
	float scar=texture(earth,along*.074).g;
	float patch=texture(grit,along*.021).r;
	float chip=texture(earth,pos*1.76).g;
	float spill=texture(grit,pos*.39).r;
	vec2 uv=pos*.69;
	vec3 asphalt=texture(pavement,uv).rgb;
	vec3 worn=texture(pavement,along*.221).rgb;
	float grain=clamp(.45+scar+chip+.32*spill+1.73*patch,.46,1.46);
	float spall=smoothstep(.29,.59,scar+1.19*patch+.43*chip+.68*spill);
	float wheel=1.-smoothstep(.09,.51,abs(abs(x-1.78)-.91)+.19*(scar-.17));
	float broken=x+.62*(grain-.84)+.42*spall+.36*(chip-.17);
	float shoulder=smoothstep(3.75-aa,3.88+aa,broken);
	bool unsealed=UV.y< -14.;
	if(unsealed) shoulder=1.;
	// Chipped and oxidised seal. Dust is pressed out of wheel tracks.
	vec3 tar=mix(asphalt,worn,.16)*vec3(.93,1.47,2.14);
	tar*=clamp(.62+2.52*worn.r+.34*grain-.13*wheel,.58,1.58);
	float dust=smoothstep(2.93,4.74,broken+.6*spill)*(.21+.45*spall);
	vec2 slope,ar;
	vec3 aggregate=shoulder_mix(pos,smoothstep(.25,.68,scar+1.35*patch+.77*chip),slope,ar);
	float edge_dust=smoothstep(4.1,5.18,x+.5*spill);
	aggregate*=.49+.42*grain-.13*edge_dust;
	if(unsealed){
		float rut=wheel*(1.-.69*spall);
		aggregate*=.88+.27*rut;
		slope*=1.-.4*rut;
		ar.y-=.11*rut;
	}
	tar=mix(tar,aggregate,dust);
	float edge=1.-smoothstep(.043-aa,.043+aa,abs(x-3.41));
	float dash=1.-smoothstep(.054-aa,.054+aa,x);
	dash*=1.-smoothstep(1.71,1.81+min(fwidth(UV.y),1.),abs(mod(UV.y,12.)-6.));
	float fade=smoothstep(42.,193.,length(VERTEX));
	float paint=smoothstep(.043,.143,asphalt.r+.39*chip+.43*spill)*(.78-.35*spall)*(1.-fade);
	if(UV.y<-.1) paint=0.;
	tar=mix(tar,vec3(.48,.44,.39),edge*paint);
	tar=mix(tar,vec3(.61,.35,.047),dash*paint);
	vec2 bump=mix(texture(pavement_n,uv).rg-.5,slope,shoulder);
	ar=mix(texture(pavement_orm,uv).rg-vec2(0.,.09*wheel),ar,shoulder);
	ALBEDO=mix(tar,aggregate,shoulder)*cloud_shadow(vec3(pos.x,elevation,pos.y));
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump.x,0.,-bump.y,0.)).xyz*1.89);
	ROUGHNESS=clamp(ar.y,.47,.96);
	AO=ar.x;
	float air=heat*(1.-shoulder)*smoothstep(42.,106.,length(VERTEX))*(1.-fade*.64);
	float eddy=texture(earth,pos*vec2(.21,.058)+vec2(lh_sky_time*.12,0.)).r;
	EMISSION=vec3(.12,.154,.175)*air*smoothstep(.16,.52,eddy)*smoothstep(.92,1.,1.-abs(dot(NORMAL,VIEW)));
	SPECULAR=.21;
}
