shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
global uniform float lh_cove_wet;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool storefront = false;
uniform float age = .65;
uniform vec3 glass_tint : source_color = vec3(.34,.44,.42);
uniform vec4 strikes[6];
varying vec3 position_local;
varying vec3 normal_local;
void vertex() {
	position_local = VERTEX;
	normal_local = NORMAL;
}
void fragment() {
	vec2 p = vec2(position_local.x-position_local.z,position_local.y);
	vec3 smudges = texture(wear,p*vec2(.53,.19)).rgb;
	float streak = smoothstep(.52,.91,smudges.g*.64 + texture(wear,p*vec2(2.6,.08)).r*.36);
	float dust = clamp((.035+.15*streak+.10*smudges.b)*age,0.,.32);
	float rim = pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),4.);
	float crack = 0.;
	for (int i=0;i<6;i++) {
		vec3 delta = position_local-strikes[i].xyz;
		vec3 axis = normalize(normal_local);
		float gap = abs(axis.z)>.5?abs(delta.z):abs(delta.x);
		vec2 q = vec2(abs(axis.z)>.5?delta.x:delta.z,delta.y)/strikes[i].w;
		float r = length(q);
		if (gap<.34 && r<1.) {
			float theta = atan(q.y,q.x);
			float rays = abs(sin(theta*3.5+.31*sin(theta*11.+r*13.)+.45*r));
			float branches = abs(sin(theta*6.+r*7.+.2*sin(r*47.)));
			float radial = abs(sin(r*13.+.7*sin(theta*4.)));
			float width = max(.008,min(.075,length(fwidth(q))*1.1));
			float split = (1.-smoothstep(width,width*2.,rays*r))*(1.-smoothstep(.74,1.,r));
			split = max(split,(1.-smoothstep(width,width*1.8,branches*r))*(1.-smoothstep(.24,.49,r))*.55);
			split = max(split,(1.-smoothstep(width,width*1.6,radial))*(1.-smoothstep(.36,.72,r))*.53);
			crack = max(crack,max(split,1.-smoothstep(.035,.105,r)));
		}
	}
	ALBEDO = mix(mix(glass_tint,vec3(.62,.60,.51),dust),vec3(.73,.75,.70),crack*.72);
	ALPHA = clamp(.075+dust*.77+rim*.22+lh_cove_wet*.05*streak+crack*.43,.075,.69);
	ROUGHNESS = clamp(.16+dust*.83+lh_cove_wet*.11+crack*.33,.12,.76);
	SPECULAR = .32;
	if (storefront) {
		float upper = smoothstep(3.5,4.,position_local.y);
		// Rain tracks follow upright panes. Uneven film remains at the sill.
		vec2 pane = vec2(position_local.x-position_local.z,position_local.y);
		float sill = 1.-smoothstep(.56,.95,pane.y);
		float film = texture(wear,pane*.094).g;
		float runoff = smoothstep(.28,.79,texture(wear,pane*vec2(.83,.11)+film*.13).r);
		float soil = clamp(.21*runoff+.19*film+.29*sill,0.,.65);
		ALBEDO *= mix(vec3(.52,.63,.68),vec3(.18,.25,.31),upper);
		ALPHA = min(.76, ALPHA*.78+.34*rim+soil*.41+upper*(.14+.26*film));
		ALBEDO = mix(ALBEDO,vec3(.24,.196,.134),soil*.32);
		ROUGHNESS = max(.086,ROUGHNESS-.108+.21*soil);
		SPECULAR = .51;
	}
}
