// Worn drop-off, pole bed and the turning arc onto the delivery lane. Ground
// and road strips share this treatment so streaming can't bring back a seam.
uniform sampler2D shoulder_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shoulder_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shoulder_arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D litter_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_arm : filter_linear_mipmap, repeat_enable;

void market_ground(vec2 p, inout vec3 col, inout vec2 bump, inout vec2 ar){
	vec2 q = p-vec2(-2156.,265.);
	if (q.x > -11.6 && q.x < 14.2 && q.y > -14.5 && q.y < 6.25) {
		vec2 uv = mat2(vec2(.93,.37),vec2(-.37,.93)) * q / 1.8;
		vec3 leaves = texture(litter_base,uv).rgb;
		float scatter = (noise(q*2.)-.5)*.62+(noise(q*.65)-.5)*1.35+(leaves.r-.11)*1.7;
		float fade = 1.-smoothstep(.82,1.,max(abs(q.x-1.3)/12.9,abs(q.y+4.125)/10.375));
		float loading = smoothstep(7.32,8.1,q.x+scatter);
		float turn = 1.-smoothstep(1.48,3.24,abs(q.y+10.)+scatter);
		float street = smoothstep(9.57,11.83,q.x);
		float unpaved = 1.-smoothstep(.68,1.3,length((q-vec2(8.03,-4.82))*vec2(1.38,.38))+scatter*.32);
		float paving = max(street,loading*(1.-unpaved)*smoothstep(-7.3,-6.1,q.y+scatter));
		paving=max(paving,turn*smoothstep(4.2,9.54,q.x+scatter));
		// Surveyed drain catches litter. Keep the two compressed wheel runs.
		float wheel = 1.-smoothstep(.15,.48,abs(abs(q.y+10.)-.89+noise(q)*.12));
		float along = 1.-smoothstep(.22,1.51,abs(q.x-7.61)+scatter);
		float mulch = max(max(along,unpaved),1.-paving);
		mulch *= 1.-turn*wheel*.72;
		float sweep = smoothstep(-.72,.57,scatter+.54);
		vec2 st = q/3.+vec2(.13,noise(q*.46)*.018);
		vec3 drive = texture(shoulder_base,st).rgb*(.58+.32*noise(q*.43));
		float seams = texture(frost,p*.157).r;
		drive *= 1.-seams*.8;
		float edge = mulch*(.34+sweep*.62);
		vec3 bed = mix(drive,leaves*(1.21+noise(q)),edge);
		float weight = fade*max(.94*mulch,paving*(1.-street*.61));
		col = mix(col,bed,weight);
		vec2 n = mix(texture(shoulder_normal,st).xy,texture(litter_normal,uv).xy,edge);
		bump = mix(bump,(n*2.-1.)*.85,weight);
		ar = mix(ar,mix(texture(shoulder_arm,st).rg,texture(litter_arm,uv).rg,edge),weight);
	}
}
