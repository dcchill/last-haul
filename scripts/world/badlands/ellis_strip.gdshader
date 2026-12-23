shader_type spatial;
render_mode diffuse_burley;
#include "res://scripts/world/badlands/paving.gdshaderinc"
uniform sampler2D pad : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pad_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pad_orm : filter_linear_mipmap, repeat_enable;
uniform float night = 0.;
float stripe(float d,float radius) {
	float edge=clamp(fwidth(d),.012,.68);
	return 1.-smoothstep(radius,radius+edge,abs(d));
}
// Two stencilled runway numbers, with 18 facing traffic from the north.
// Work in metres in the pilot's frame. Each digit is 6 x 18 metres.
float number(vec2 p,int digit){
	float spine=stripe(p.x,1.)*stripe(p.y,9.);
	if (digit==1) return spine+stripe(p.x+1.2,1.)*stripe(p.y+7.85,1.15);
	float uprights=stripe(abs(p.x)-2.03,.97)*stripe(p.y,8.6);
	float bars=stripe(p.x,2.94)*(stripe(abs(p.y)-7.94,1.06)+stripe(p.y,1.06));
	if (digit==3) uprights*=step(0.,p.x);
	if (digit==6) uprights*=max(step(p.x,0.),step(0.,p.y));
	return min(1.,bars+uprights);
}
void fragment(){
	bool gravel=UV.x>3000.;
	vec2 q=UV-(gravel?vec2(6000.,0.):vec2(0.));
	vec2 mm=q+vec2(1416.,-520.);
	float u=abs(mm.x), v=abs(mm.y);
	vec2 uv=q*.69;
	vec3 blacktop=texture(pavement,uv).rgb;
	vec2 bump=texture(pavement_n,uv).rg-.5;
	vec2 ar=texture(pavement_orm,uv).rg;
	float grunge=texture(earth,q*.086).g;
	// Rubber on the two touchdown zones, varying along the rollout.
	float track=abs(abs(u-2.31)-.43);
	float soot=smoothstep(544.,732.,v)*(1.-smoothstep(.09,1.56,track))*smoothstep(.085,.27,grunge);
	vec3 base=blacktop*vec3(1.01,1.52,2.2)*(.74+1.26*grunge-.31*soot);
	vec2 seam=abs(fract(q/6.)-.5)*6.;
	float white=0.,yellow=0.;
	EMISSION=vec3(0.);
	if (u<23.01 && !gravel){
		white=stripe(u-21.7,.15);
		vec2 approach=vec2(sign(mm.y)*mm.x,v-898.);
		white+=number(approach+vec2(5.,0.),mm.y>0.?3:1);
		white+=number(approach-vec2(5.,0.),mm.y>0.?6:8);
		// Inset lenses and dark metal surrounds, flush with the paved edge.
		vec2 lamp=vec2(u-22.48,mod(mm.y+30.,60.)-30.);
		float rim=length(lamp);
		base=mix(base,vec3(.052),stripe(rim,.179));
		// On final the lens is smaller than a pixel. Keep the spacing
		// legible in projection while reducing the peak with distance.
		vec2 pixel=clamp(fwidth(mm)*.87,vec2(.113),vec2(.86,4.23));
		float point=1.-smoothstep(.38,1.12,length(lamp/pixel));
		float beam=mix(stripe(rim,.103),max(stripe(rim,.103),point),night);
		EMISSION=mix(vec3(2.86,2.51,2.09),vec3(3.3,1.49,.21),step(389.,v))*beam;
		EMISSION+=night*vec3(.087,.063,.037)*exp(-rim*2.8);
		white+=stripe(mm.x,.21)*step(abs(mod(mm.y,54.)-27.),15.)*step(v,855.);
		white+=stripe(u-8.,2.6)*stripe(v-647.,21.);
		white+=stripe(u-10.,1.1)*(stripe(v-525.,9.)+stripe(v-762.,9.));
		white+=step(u,19.5)*step(1.9,u)*stripe(v-956.,15.)*step(abs(mod(u,3.25)-1.62),.81);
	} else if(q.x>-1260.){
		vec2 slab=q*.35;
		float joint=stripe(min(seam.x,seam.y),.012);
		base=texture(pad,slab).rgb*vec3(.86,.8,.74)*(.73+grunge-.29*joint);
		bump=texture(pad_n,slab).rg-.5;
		ar=texture(pad_orm,slab).rg;
		yellow=stripe(q.x+1215.,.11)*step(abs(q.y-630.),451.);
		yellow+=stripe(abs(mod(q.y,120.)-60.),.1)*step(q.x,-1149.);
	} else {
		yellow=stripe(q.x+1290.,.117)*step(abs(q.y-630.),608.);
	}
	if(q.x>-1149. && q.x< -1135.){
		yellow+=stripe(q.y-660.,.11);
	}
	if(q.x>-800.){
		vec2 landing=q+vec2(620.,-613.);
		yellow=stripe(length(landing)-20.,.28);
		white=stripe(abs(landing.x)-4.,1.)*stripe(landing.y,7.)+stripe(landing.x,4.)*stripe(landing.y,1.);
	}
	if(gravel){
		base=shoulder_mix(q,smoothstep(.07,.32,grunge),bump,ar)*.83;
		yellow=0.;
		white=0.;
	}
	float wear=.32+.6*smoothstep(.06,.20,blacktop.r+grunge*.4);
	ALBEDO=mix(mix(base,vec3(.66,.39,.063),clamp(yellow,0.,1.)*wear),vec3(.63,.61,.54),clamp(white,0.,1.)*wear);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump.x,0.,-bump.y,0.)).xyz*1.65);
	ROUGHNESS=clamp(ar.y-.09*soot,.49,.97);
	AO=ar.x;
	SPECULAR=.21;
}
