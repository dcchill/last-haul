shader_type spatial;
// Grain fragments in worn concrete. Keep the two wheel marks attached to
// the entrance and accumulate bedding in the lee of each feed partition.
uniform sampler2D slab : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D fracture : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform sampler2D chaff : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stem : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D dust : filter_linear_mipmap;
varying vec2 metres;

void vertex(){
	metres = VERTEX.xz;
}

void fragment(){
	vec2 uv = metres/2.23;
	vec3 concrete = texture(slab,uv).rgb;
	vec2 floor_arm = texture(arm,uv).rg;
	vec2 pile = mat2(vec2(.73,.68),vec2(-.68,.73))*metres;
	vec3 straw = texture(chaff,pile).rgb;
	float husk = texture(dust,metres*.59).b;
	float skid = texture(dust,vec2(metres.x*.49,metres.y*.067)).r;
	float scatter = (texture(dust,metres*.177).g-.5)*1.14+(husk-.5)*.83+(straw.r-.41)*.55;
	float x = abs(metres.x);
	float wall = smoothstep(2.63,3.46,x);
	float bay = abs(fract(metres.y*.25+.5)-.5)*4.;
	float nest = 1.-smoothstep(.13,1.23,bay);
	float rim = 1.-smoothstep(.16,.91,abs(x-2.95));
	float broom = smoothstep(.44,2.64,x+scatter);
	float shards = texture(chaff,pile*1.47+vec2(.16,.4)).b;
	float litter = smoothstep(.39,.97,scatter+.42*nest+.36*rim+.47*wall)*broom;
	litter *= .47+.49*smoothstep(.08,.23,shards);
	float wheel = 1.-smoothstep(.04,.243,abs(x-.875)+.12*(husk-.5));
	float use = smoothstep(.12,.69,skid+.16*husk)*wheel*smoothstep(-8.,4.,metres.y);
	float contact = (1.-smoothstep(.05,.58,bay))*(wall+rim*.49);
	float stain = 1.-smoothstep(.18,1.46,length((metres-vec2(-.22,-7.42))*vec2(.57,1.))+scatter);
	ALBEDO = mix(concrete*vec3(.47,.41,.34),straw*vec3(.74,.67,.58),litter)
			*(1.-use*.44)*(1.-.52*stain)*(1.-.39*contact);
	NORMAL_MAP = mix(texture(fracture,uv).rgb,texture(stem,pile).rgb,litter);
	AO = floor_arm.r;
	ROUGHNESS = mix(floor_arm.g,.96,litter)-.19*use-.23*stain;
	SPECULAR = .17;
}
