// Distances and UV repeats are in metres. Both the surveyed grade and
// lifted lane use this profile, including at the edge of a streamed tile.
uniform vec2 parked;
uniform vec2 tilled;
uniform sampler2D turf_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D humus_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D humus_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D humus_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loam_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loam_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loam_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chippings_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chippings_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chippings_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fines_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fines_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fines_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tarmac_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tarmac_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tarmac_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_repair_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_repair_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_repair_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bedrock_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bedrock_nor_gl : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bedrock_arm : filter_linear_mipmap_anisotropic, repeat_enable;

struct Course {
	vec3 albedo;
	vec2 bump;
	vec2 arm;
};

Course course(sampler2D base, sampler2D relief, sampler2D packed, vec2 at){
	return Course(texture(base,at).rgb,texture(relief,at).rg*2.-1.,texture(packed,at).rg);
}

Course join_course(Course a, Course b, float w){
	return Course(mix(a.albedo,b.albedo,w),mix(a.bump,b.bump,w),mix(a.arm,b.arm,w));
}

void field_surface(vec3 point, vec3 up_dir, vec2 uv, float edge, float yard, float stand, float wet,
		float macro, float grain, float sealed, float dist,
		inout vec3 col, inout vec2 bump, inout vec2 ar, inout float paved){
	vec2 p = point.xz;
	// Nearby clearings carry fine roots, compact humus and decomposing leaves.
	// Use the same oriented scan and blend weights for every material channel.
	Course grass = course(turf_diffuse,turf_nor_gl,turf_arm,p*.5);
	Course dirt = course(loam_diffuse,loam_nor_gl,loam_arm,p*.5);
	Course leaves = course(humus_diffuse,humus_nor_gl,humus_arm,p/1.5);
	Course chips = course(chippings_diffuse,chippings_nor_gl,chippings_arm,p/3.);
	Course grit = course(fines_diffuse,fines_nor_gl,fines_arm,p/2.17);
	grass.albedo *= vec3(.73,1.09,.87);
	// Approximate the dark short canopy of the meadow after individual
	// grass clumps leave the stream. Keep the same near material beneath.
	grass.albedo = mix( grass.albedo,vec3(.048,.071,.021)*(.58+macro),
			smoothstep(38.,102.,dist)*.84);
	leaves.albedo *= vec3(.78,.89,.80);
	dirt.albedo *= vec3(1.02,1.14,1.19);
	chips.albedo *= vec3(.51,.56,.65);
	grit.albedo *= vec3(1.74,1.98,2.12);
	float brakes = noise(p*.51)*.41 + (grain-.5)*.23 + (dirt.arm.r-.8)*.22;
	float crown = smoothstep(.24,.83,stand*.84+.29*macro+brakes-.23);
	float litter_bank = smoothstep(.13,.58,macro*.52+brakes+.49*leaves.albedo.r+.12*wet);
	// Exposed mountain duff collects in the lee of fractured rock.
	float scree = smoothstep(580.,708.,point.y)*smoothstep(.21,.71,noise(p*.38)+.53*grain-.28);
	dirt = join_course(dirt,grit,.64*scree);
	Course floor_mix = join_course(grass,join_course(dirt,leaves,litter_bank),crown);
	float wash = smoothstep(.68,.86,.6*macro+brakes+.17*wet+.86*(1.-up_dir.y));
	floor_mix = join_course(floor_mix,dirt,wash);
	// Project exposed stone in its slope plane rather than selecting the
	// dominant axis per pixel. Tilt the perturbation with the bedding.
	float outcrop = smoothstep(.09,.34,1.-up_dir.y+(macro-.46)*.19);
	if(outcrop>.0){
		vec2 q = p/2.7;
		Course stone = course(bedrock_diffuse,bedrock_nor_gl,bedrock_arm,q);
		vec3 w = pow(abs(up_dir),vec3(4.));
		w /= max(.001,w.x+w.y+w.z);
		Course east = course(bedrock_diffuse,bedrock_nor_gl,bedrock_arm,vec2(p.y,-point.y)/2.7);
		Course south = course(bedrock_diffuse,bedrock_nor_gl,bedrock_arm,vec2(p.x,-point.y)/2.7);
		east.bump = vec2(east.bump.y*sign(up_dir.x),-east.bump.x);
		south.bump.y *= -sign(up_dir.z);
		stone = join_course(stone,join_course(east,south,w.z/max(.0001,w.x+w.z)),w.x+w.z);
		stone.albedo *= vec3(.58,.73,.81);
		floor_mix = join_course(floor_mix,stone,outcrop);
	}
	float scattered = clamp((grit.albedo.r-.079)*2.22,-.24,.36);
	float scatter = (grain-.5)*.42+(noise(p*4.)-.5)*.19+scattered;
	float rut = 1.-smoothstep(.012,.048,abs(yard-.591+scatter*.028));
	float drive = smoothstep(.4,.57,yard+scatter*.26);
	float shoulder = 1.-smoothstep(.04,1.64,edge-scatter*1.37+.46*(macro-.5));
	float fines_weight = smoothstep(.25,.86,.72*macro+brakes+.33*scattered+.19*rut);
	Course gravel_mix = join_course(chips,grit,fines_weight);
	gravel_mix.albedo *= .94-.21*rut;
	Course finish = join_course(floor_mix,gravel_mix,max(shoulder,drive));
	// The DEM carries the continuation only outside ribbon range. At the
	// actual edge the two surfaces resolve to the same loose aggregate.
	float across = abs(uv.x*2.-1.);
	float run = ribbon>0 ? 1.-smoothstep(.702,.977,across-.21*scatter-.08*(macro-.5))
						 : (1.-smoothstep(-1.4,-.08,edge))*smoothstep(102.,137.,dist);
	if(run>0.){
		float wheel = abs(across-.42+(noise(p*.31)-.5)*.082);
		float track = ribbon==2 ? 1.-smoothstep(.034,.149,wheel+.054*scatter) : 0.;
		track *= smoothstep(.24,.7,macro*.56+.46*grain+scatter*.33);
		float bed = smoothstep(.14,.89,.23+.34*track+scatter*.88+brakes+.27*macro);
		Course travel = join_course(chips,grit,bed);
		travel.albedo *= 1.03-.17*track;
		if(sealed>.0){
			Course tar = course(tarmac_diffuse,tarmac_nor_gl,tarmac_arm,p*.5);
			float pitch = noise(p*.25)*.23+noise(p*.086)*.32;
			float cracks = texture(frost,p*.136).r*smoothstep(.23,.54,macro);
			float stripe = float(ribbon==1)*(1.-smoothstep(.012,.018,across))*smoothstep(.33,.63,grain+macro*.15+scatter*.34);
			tar.albedo *= vec3(1.16,1.24,1.32)*(.64+pitch)*(1.-cracks*.69);
			Course repair = course(road_repair_diffuse,road_repair_nor_gl,road_repair_arm,p/2.2);
			float neutral = dot(repair.albedo,vec3(.2126,.7152,.0722));
			repair.albedo = mix(repair.albedo,vec3(neutral),.80)*.83;
			float scars = smoothstep(.40,.76,noise(p*.063)*.60+noise(p*.51)*.25+across*.22);
			tar = join_course(tar,repair,scars*.58);
			tar.albedo = mix(tar.albedo,vec3(.36,.257,.096),stripe*.61);
			travel = join_course(travel,tar,sealed);
		}
		finish = join_course(finish,travel,run);
	}
	if(wet>.0){
		Course bed = course(creek,creek_n,creek_orm,p*.61);
		finish = join_course(finish,bed,wet*(1.-run));
	}
	// Furrows follow the farmhouse X axis (survey Z). Pressed, damp earth
	// between ridges, broken headlands and a torn sod margin at the fence.
	vec2 garden = p-tilled;
	if(abs(garden.x)<12. && abs(garden.y)<9.){
		vec2 border = abs(garden)-vec2(9.22,6.67);
		float edge_soil = 1.-smoothstep(-.53,1.13,max(border.x,border.y)+scatter*.78+brakes-.22);
		float row = abs(fract(garden.x/2.1+.5+scatter*.12)-.5);
		Course tilth = join_course(dirt,leaves,.32*smoothstep(.33,.79,brakes+grain*.54));
		tilth.albedo *= vec3(.85,.63,.44)*(.95-.29*smoothstep(.17,.42,row));
		finish = join_course(finish,tilth,edge_soil);
	}
	vec2 yard_pos = abs(p-parked);
	if(yard_pos.x<6. && yard_pos.y<2.){
		float tread = 1.-smoothstep(.07,.27,abs(yard_pos.y-.82)+scatter*.17);
		float pass = 1.-smoothstep(1.65,5.2,yard_pos.x+grain*.57);
		finish = join_course(finish,dirt,tread*pass*.85);
		finish.albedo *= 1.-.22*tread*pass;
	}
	float falloff = 1.-smoothstep(172.,430.,dist);
	col = mix(col,finish.albedo,falloff);
	ar = mix(ar,finish.arm,falloff);
	bump = mix(bump,finish.bump*.84,falloff);
	paved = mix(paved,run,falloff);
}
