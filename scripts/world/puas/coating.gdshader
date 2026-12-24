shader_type spatial;
// Lot-local exposure. The PEDS shell receives the physical masonry and floor layers.
uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform sampler2D wear : filter_linear_mipmap;
uniform vec3 tone : source_color;
uniform float span;
uniform float depth;
uniform float metal;
uniform bool iron;
uniform bool street;
uniform bool sidewalk;
uniform bool painted_sign;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 uv = UV / span;
	vec3 albedo = texture(base,uv).rgb * tone;
	vec3 orm = texture(arm,uv).rgb;
	vec3 marks = texture(wear, p.xz*.46+p.y*vec2(.08,.43)).rgb;
	float base_dirt = 1.0-smoothstep(.05,.56,abs(p.y));
	float dirt = base_dirt*(.08+marks.g*.37);
	float rough = orm.g;
	if (painted_sign) {
		vec3 flecks = texture(wear, p.zy*.52).rgb;
		float surviving = smoothstep(.08,.72,flecks.b*.48+.46-flecks.g*.53-flecks.r*.49);
		if (surviving < .12) { discard; }
		albedo = mix(vec3(.168,.091,.055),vec3(.82,.711,.518),surviving);
		NORMAL_MAP = texture(relief,uv).rgb;
		rough = .94;
	} else if (sidewalk) {
		// Saw cuts on the street walk and coarse control joints on the truck apron.
		vec2 cell = p.zx - vec2(3.8, .0);
		vec2 pitch = p.z>0. ? vec2(1.55,1.625) : vec2(2.48,3.25);
		vec2 seam = abs(mod(cell+pitch*.5,pitch)-pitch*.5);
		float line = min(seam.x,seam.y);
		float width = max(.003,length(fwidth(cell))*.42);
		float cut = (1.-smoothstep(.0,width+.006,line)) * min(.95,.016/width);
		dirt = .06 + marks.b*.17 + cut*.61 + (1.-smoothstep(.006,.047,line))*.09;
		albedo *= 1.-.058*fract(dot(floor(cell/pitch),vec2(.419,.714)));
		rough = .82;
		NORMAL_MAP = texture(relief,uv).rgb;
	} else if (street) {
		float grit = 1.-smoothstep(.04,.39,abs(p.z-10.));
		// Break up the repeated asphalt patches outside the sidewalk.
		vec2 alt = uv*.82+vec2(.17,.54);
		float blend = smoothstep(.22,.8,texture(wear,p.xz*.054).r);
		albedo = mix(albedo, texture(base,alt).rgb*tone,blend);
		orm = mix(orm, texture(arm,alt).rgb,blend);
		rough = orm.g;
		NORMAL_MAP = mix(texture(relief,uv).rgb, texture(relief,alt).rgb,blend);
		dirt = mix(.04,.2,marks.r) + grit*.28;
	} else {
		NORMAL_MAP = texture(relief,uv).rgb;
		float reach = (1.-smoothstep(.09,.45,abs(p.y-1.17))) * (1.-smoothstep(.1,.42,abs(abs(p.x)-.8)));
		float polish = reach*(.55+.44*marks.b);
		float loss = smoothstep(.58,.87,marks.r)*(.12+.47*base_dirt+.23*reach);
		if (iron) {
			albedo = mix(albedo,vec3(.17,.115,.081),loss);
			rough += loss*.24;
		}
		rough -= polish*.21;
	}
	ALBEDO = albedo*(1.-dirt);
	AO = orm.r;
	METALLIC = metal;
	ROUGHNESS = clamp(rough+dirt*.09,.18,.97);
	NORMAL_MAP_DEPTH = depth;
}
