shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D pavement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cracks : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec3 blacktop=texture(pavement,q*.167).rgb;
	float grunge=texture(pavement,q*.053).r;
	float soot=smoothstep(570.,790.,v)*(1.-smoothstep(4.6,9.,u))*smoothstep(.04,.28,grunge);
	vec3 base=(blacktop*.426+vec3(.027,.024,.022))*(.77+1.3*grunge-.35*soot);
	vec2 seam=abs(fract(q*.166667)-.5)*6.;
	vec3 hardstand=(vec3(.116,.107,.094)+blacktop*.53)*(1.-.19*stripe(min(seam.x,seam.y),.011));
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
		base=hardstand;
		yellow=stripe(q.x+1215.,.11)*step(abs(q.y-630.),451.);
		yellow+=stripe(abs(mod(q.y,120.)-60.),.1)*step(q.x,-1149.);
	} else {
		yellow=stripe(q.x+1290.,.117)*step(abs(q.y-630.),608.);
	}
	if(q.x>-1149. && q.x< -1135.){
		yellow+=stripe(q.y-660.,.11);
	}
	if(q.x>-800.){
		vec2 pad=q+vec2(620.,-613.);
		yellow=stripe(length(pad)-20.,.28);
		white=stripe(abs(pad.x)-4.,1.)*stripe(pad.y,7.)+stripe(pad.x,4.)*stripe(pad.y,1.);
	}
	if(gravel){
		base=(vec3(.119,.071,.036)+blacktop*.63)*(.68+texture(pavement,q*.93).g*1.67);
		yellow=0.;
		white=0.;
	}
	float wear=.32+.6*smoothstep(.06,.20,blacktop.r+grunge*.4);
	ALBEDO=mix(mix(base,vec3(.66,.39,.063),clamp(yellow,0.,1.)*wear),vec3(.63,.61,.54),clamp(white,0.,1.)*wear);
	vec2 bump=texture(cracks,q*.167).rg-.5;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump.x,0.,-bump.y,0.)).xyz*.76);
	ROUGHNESS=.78;
	SPECULAR=.21;
}
