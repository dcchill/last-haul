shader_type spatial;
#include "res://shaders/cove_courses.gdshaderinc"
#include "res://shaders/regional_clouds.gdshaderinc"
global uniform float lh_cove_wet;
uniform sampler2D diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D other_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D other_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D other_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D damaged_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D damaged_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D damaged_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paver_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paver_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paver_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color;
uniform float span;
// Five stationary fleet envelopes in the West End survey. Keep the soft
// occlusion on the receiving deck through changes of sun and cloud.
uniform vec4 parked[10];
uniform int grade;
varying vec3 p;
varying vec3 slope;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slope=MODEL_NORMAL_MATRIX*NORMAL;
	TANGENT=normalize(cross(NORMAL,abs(NORMAL.z)<.88?vec3(0.,0.,1.):vec3(0.,1.,0.)));
	BINORMAL=normalize(cross(TANGENT,NORMAL));
}
void fragment() {
	vec2 plane = abs(slope.y)>.5?p.xz:(abs(slope.x)>.5?p.zy:p.xy);
	vec2 uv = plane/span;
	vec3 marks = texture(wear,plane*.33).rgb;
	vec3 macro = texture(wear,plane*.043).rgb;
	vec3 fine = texture(wear,plane*1.76).rgb;
	vec3 color=texture(diffuse,uv).rgb*tone;
	vec3 packed_map=texture(arm,uv).rgb;
	vec3 bump=texture(nor_gl,uv).rgb;
	float edge=smoothstep(.57,.98,UV.y);
	float grit=edge*(.23+.77*macro.b)*(.46+.54*marks.g);
	float steel=0.;
	float asphalt=0.;
	float corner=1.-smoothstep(19.,28.,length(p.xz-vec2(-2336.,108.)));
	float contact=1.;
	vec2 dx=dFdx(plane), dy=dFdy(plane);
	vec2 local_plane = plane;
	if (corner>0.) {
		// Continuous drift in the tar and dirt only. Never bend built courses.
		vec2 drift = textureLod(wear,plane*.043,5.).rb;
		local_plane += corner*(drift-.5)*.32;
		marks = textureGrad(wear,local_plane*.33,dx*.33,dy*.33).rgb;
	}
	if (grade==0) {
		if (corner<1.) {
			// Break up repeating joints with the same scan in a second orientation.
			mat2 turn = mat2(vec2(.8,.6),vec2(-.6,.8));
			vec2 shifted = turn*uv+vec2(.37,.49);
			float change = smoothstep(.30,.72,macro.b*.72+marks.r*.28)*.76;
			color = mix(color,textureGrad(diffuse,shifted,turn*dx/span,turn*dy/span).rgb*tone,change);
			packed_map = mix(packed_map,textureGrad(arm,shifted,turn*dx/span,turn*dy/span).rgb,change);
			vec3 shifted_normal = textureGrad(nor_gl,shifted,turn*dx/span,turn*dy/span).rgb;
			shifted_normal.xy = transpose(turn)*(shifted_normal.xy-.5)+.5;
			bump = mix(bump,shifted_normal,change);
		}
		if (corner>0.) {
			vec2 a,b,c;
			vec3 w;
			course_samples(local_plane/span,vec2(91.,89.),a,b,c,w);
			color=mix(color,course_map(diffuse,dx/span,dy/span,a,b,c,w)*tone,corner);
			packed_map=mix(packed_map,course_map(arm,dx/span,dy/span,a,b,c,w),corner);
			bump=mix(bump,course_map(nor_gl,dx/span,dy/span,a,b,c,w),corner);
		}
		// Worn tar, older patch repairs and open aggregate, sampled at physical scale.
		vec2 alternate=local_plane/2.0;
		vec3 smooth_tar=texture(other_diffuse,alternate).rgb;
		float neutral=dot(smooth_tar,vec3(.2126,.7152,.0722));
		smooth_tar=mix(smooth_tar,vec3(neutral),.72)*.74;
		float repair=smoothstep(.21,.66,macro.r*.67+marks.b*.33);
		color=mix(color,smooth_tar,repair*.78);
		packed_map=mix(packed_map,texture(other_arm,alternate).rgb,repair*.78);
		bump=mix(bump,texture(other_nor_gl,alternate).rgb,repair*.78);
		vec2 patch_uv=local_plane/2.2;
		vec3 exposed=texture(damaged_color,patch_uv).rgb;
		float grey=dot(exposed,vec3(.2126,.7152,.0722));
		// Keep the fractured aggregate within the value range of aged binder.
		exposed=mix(exposed,vec3(grey),.86)*1.07/(1.+grey*3.4);
		float broken=smoothstep(.37,.74,macro.g*.50+marks.r*.31+edge*.25+fine.b*.13);
		color=mix(color,exposed,broken*.49);
		packed_map=mix(packed_map,texture(damaged_arm,patch_uv).rgb,broken*.82);
		bump=mix(bump,texture(damaged_normal,patch_uv).rgb,broken*.82);
		// Sediment pools in the quiet margin and grazes cracks. The scuffed wheel
		// path and sealed patches retain their dark tar binder.
		color*=.88-grit*.24;
		color=mix(color,color*vec3(.88,.83,.70)+vec3(.033,.022,.013),grit*.42);
		// The same fine aggregate crosses the irregular bitumen edge. The
		// curb geometry remains sharp where a built curb is actually present.
		float value=dot(color,vec3(.2126,.7152,.0722));
		color*=1./(1.+max(0.,value-.069)*3.25);
		float margin = smoothstep(.86,.997,UV.y+(marks.r-.5)*.065)*(.48+.52*fine.g);
		vec2 run = plane/2.17;
		vec3 shoulder = texture(paver_color,run).rgb*vec3(.76,.72,.66);
		color = mix(color,shoulder,margin*.73);
		packed_map = mix(packed_map,texture(paver_arm,run).rgb,margin*.70);
		bump = mix(bump,texture(paver_normal,run).rgb,margin*.70);
		if (UV.x>.5) {
			float paint=smoothstep(.14,.53,marks.b*.68+fine.r*.28-marks.r*.19);
			paint*=.78+.22*macro.g;
			color=mix(color,UV.x<1.5?vec3(.66,.43,.066):vec3(.72,.69,.61),paint*.88);
			packed_map.g=mix(packed_map.g,.79,paint);
		}
		if (corner>0.) {
			float worn=smoothstep(.07,.28,abs(marks.g-fine.r)*.72+macro.b*.15);
			float apron=smoothstep(.66,.99,UV.y);
			// Local wheel-path polishing, grit and drainage at the curb.
			color*=mix(1.,.89+.14*worn-.27*apron,corner);
			packed_map.g=mix(packed_map.g,.66+.18*apron,corner*.32);
		}
		if (abs(p.x+2339.)<24. && abs(p.z-119.)<25.) {
			for (int i=0;i<10;i+=2) {
				vec2 r=p.xz-parked[i].xy;
				vec2 axis=parked[i].zw;
				vec2 extent=parked[i+1].xy;
				vec2 q=abs(vec2(dot(r,vec2(axis.y,-axis.x)),dot(r,axis)))-extent;
				float dist=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.);
				if (extent.x>.01) contact*=.17+.83*smoothstep(-.43,.35,dist);
			}
		}
		asphalt=1.;
	} else if (grade==3) {
		// The footway is real clay paving, with its own joints and worn relief.
		vec2 tile=vec2(dot(plane,vec2(.779,.627)),dot(plane,vec2(-.627,.779)))/2.;
		color=texture(paver_color,tile).rgb*vec3(1.09,.87,.72);
		packed_map=texture(paver_arm,tile).rgb;
		bump=texture(paver_normal,tile).rgb;
		if (corner>0.) {
			vec2 a,b,c;
			vec3 w;
			// The two-metre herringbone scan repeats 7 by 22 times.
			course_samples(tile,vec2(7.,22.),a,b,c,w);
			mat2 turn = mat2(vec2(.779,-.627),vec2(.627,.779));
			vec2 tx=turn*dx*.5, ty=turn*dy*.5;
			vec3 clay=course_map(paver_color,tx,ty,a,b,c,w);
			color=mix(color,clay*vec3(.97,.79,.68)*(.75+.49*macro.r+.14*marks.g),corner);
			packed_map=mix(packed_map,course_map(paver_arm,tx,ty,a,b,c,w),corner);
			bump=mix(bump,course_map(paver_normal,tx,ty,a,b,c,w),corner);
		}
		color=mix(color,color*vec3(.64,.66,.53),grit*.54);
		// Older local pavers darken first at the edge of the gutter.
		float bed=smoothstep(.41,.73,macro.g*.45+marks.g*.37+fine.r*.18);
		color*=mix(vec3(1.),vec3(.76,.74,.73)*(.92+.24*bed-.24*edge),corner);
		bump.xy=mix(bump.xy,mat2(vec2(.779,.627),vec2(-.627,.779))*(bump.xy-.5)+.5,corner);
	} else if (grade>=1 && grade<=4) {
		vec2 step_m=grade==1?vec2(.255,.167):grade==2?vec2(1.05):vec2(1.65,1.72);
		vec2 q=vec2(dot(plane,vec2(.779,.627)),dot(plane,vec2(-.627,.779)));
		if(grade==1)q.x+=step_m.x*.5*mod(floor(q.y/step_m.y),2.);
		vec2 unit=q/step_m;
		vec2 local=fract(unit)-.5;
		vec2 gap=step_m*(.5-abs(local));
		float width=max(.0006,length(fwidth(q))*.55);
		float joint=grade==1?.008:.005;
		float seam=min(gap.x,gap.y)-.002*marks.g;
		float mortar=(1.-smoothstep(joint-width*.4,joint+width,seam))*min(1.,joint*1.8/width);
		float tile=fract(52.982*fract(dot(floor(unit),vec2(.06711,.005837))));
		color*=mix(.87+tile*.23,1.,smoothstep(.023,.08,width))*(1.-mortar*.4);
		color*=1.-grit*.20;
		float lip=(1.-smoothstep(joint,joint+.004,seam))*min(1.,.002/width);
		bump.xy+=lip*.25*(gap.x<gap.y?vec2(.779,.627)*sign(local.x):vec2(-.627,.779)*sign(local.y));
	} else if (grade==5 || grade==6) {
		vec2 shift=plane/2.17;
		float patch=max(smoothstep(.2,.76,macro.r*.73+marks.g*.27),edge*.84);
		color=mix(color,texture(other_diffuse,shift).rgb,patch*.55);
		packed_map=mix(packed_map,texture(other_arm,shift).rgb,patch*.55);
		bump=mix(bump,texture(other_nor_gl,shift).rgb,patch*.55);
	} else if (grade>=8) {
		steel=grade==10?0.:.48;
		color*=.62+.37*marks.g;
	}
	float rain=lh_cove_wet;
	float pond=rain*smoothstep(.46,.72,macro.b*.6+marks.g*.19+edge*.25)*smoothstep(.96,.995,abs(slope.y));
	float wet=clamp(rain*(.44+.44*pond+.18*grit),0.,1.);
	ALBEDO=color*(.85+.19*marks.r)*(.89+.21*macro.g)*(1.-wet*(.24+.13*asphalt))*cloud_shadow(p);
	ROUGHNESS=mix(clamp(packed_map.g*.93+.06+fine.b*.05,.26,.98),.35,wet*.68);
	ROUGHNESS=mix(ROUGHNESS,.09,pond*.87);
	NORMAL_MAP=mix(bump,vec3(.5,.5,1.),pond*.52);
	NORMAL_MAP_DEPTH=1.06;
	AO=packed_map.r*contact;
	METALLIC=steel;
	SPECULAR=mix(.34,.51,wet);
}
