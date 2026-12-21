shader_type spatial;
uniform sampler2D boards : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fibers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform float rain;
varying vec3 local;
varying float top;

void vertex() {
	local = VERTEX;
	top = NORMAL.y;
}

void fragment() {
	vec3 grain = texture(boards,UV).rgb;
	vec2 response = texture(orm,UV).rg;
	vec2 weather = texture(wear,local.xz*0.32+local.y*vec2(0.07,0.51)).rg;
	float high = smoothstep(.44,.95,top);
	float polish = high * max(1.-smoothstep(.09,.69,abs(local.z)),smoothstep(.89,1.05,local.y));
	float fringe = smoothstep(.57,1.04,abs(local.z)) * (1.-smoothstep(.06,.28,local.y));
	float dirt = clamp(fringe+0.51*(1.-high),0.,1.)*(.10+.72*weather.g);
	ALBEDO = COLOR.rgb * grain * (.91+.23*weather.r+polish*.17) * (1.-dirt) * (1.-.34*rain);
	NORMAL_MAP = texture(fibers,UV).rgb;
	NORMAL_MAP_DEPTH = .89-polish*.23;
	ROUGHNESS = clamp(response.g+.10*dirt-.17*polish-.31*rain,.22,.97);
	AO = response.r;
}
