// Roadside paint, pressings and shop equipment. Authoring coordinates keep
// road film on sills, dust on level faces and grease around machine feet.
shader_type spatial;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pitting : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D damage : filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color;
uniform bool worn;
uniform bool machine;
uniform bool tire;
uniform bool floor_slab;
varying vec3 p;
varying vec3 facing;

void vertex() {
	p = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec2 uv = UV * (floor_slab ? .55 : 1.15);
	vec3 marks = texture(damage, uv * .63).rgb;
	vec3 fine = texture(damage, uv * 2.47).rgb;
	vec3 packed = texture(orm, uv).rgb;
	vec3 coat = texture(paint, uv).rgb;
	vec3 facets = texture(relief, uv).rgb;
	vec3 color = coat * tint.rgb;
	float rough = .27 + packed.g * .23;
	float metal = .3;
	float depth = .091;
	if (floor_slab) {
		vec2 bay = vec2(abs(p.x - 2.38), p.z);
		float oil = texture(damage, p.xz * .36).r;
		float strip = abs(fract((p.x+.06)/4.84)-.5)*4.84;
		float wheel = 1.-smoothstep(.05,.176,abs(strip-.735)+fine.r*.029);
		float lane = max(0., 1.-smoothstep(3.,6.,abs(p.x)))*smoothstep(-2.9,.2,p.z);
		float corner = min(6.32-abs(p.x),p.z+5.21);
		float patch = 1.-smoothstep(.3,1.42,length(vec2(bay.x,p.z+.44))-.47*oil);
		float feet = 1.-smoothstep(.17,.92,length(vec2(bay.x-1.62,p.z))-.51*oil);
		float grime = max(max(feet,.94*patch),1.-smoothstep(.04,1.26,corner));
		grime = clamp(grime*(.45+.52*oil+.47*fine.g)+lane*wheel*(.14+.39*oil),0.,1.);
		color *= mix(vec3(1.),vec3(.182,.151,.137),grime);
		color *= .72+.48*marks.g;
		vec2 joint = abs(fract((p.xz+.9)/2.75)-.5);
		color *= .65+.35*smoothstep(.00075,.0025,min(joint.x,joint.y));
		rough = mix(.85,.49,grime);
		metal = 0.;
		depth = .52;
	} else if (tire) {
		color *= .81+.31*fine.g;
		color += vec3(.041,.032,.021)*marks.g*smoothstep(.32,.78,fine.g);
		rough = .81;
		metal = 0.;
		depth = .29;
	} else {
		float height = 1.-smoothstep(.2,.75,p.y);
		float dust = max(facing.y,0.)*.32+height*.78;
		float arches = length(vec2(abs(p.z)-1.35,p.y-.32));
		float zone = max(height,(1.-smoothstep(.38,.53,arches))*smoothstep(.59,.762,abs(p.x)));
		float chips = machine ? .23 * height + .12 * abs(facing.y) : zone*(worn?.58:.22);
		float worn_mix = smoothstep(.62,.81,.51*marks.r+.31*fine.r+chips);
		color *= 3.68*(.891+marks.b*.24);
		color = mix(color,texture(oxide,uv).rgb*.56,worn_mix);
		color = mix(color,vec3(.143,.105,.07),dust*(.015+.27*marks.r));
		facets = mix(facets,texture(pitting,uv).rgb,worn_mix);
		rough = mix(rough + .13*dust*marks.r,.93,worn_mix);
		depth += worn_mix*.54;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	METALLIC = metal;
	AO = packed.r;
	NORMAL_MAP = facets;
	NORMAL_MAP_DEPTH = depth;
}
