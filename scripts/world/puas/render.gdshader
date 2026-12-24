shader_type spatial;
// Worn lime finish. The mortar courses continue underneath the spalled patches.
uniform sampler2D brick : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_arm : filter_linear_mipmap_anisotropic;
uniform sampler2D wash : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wash_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D wash_arm : filter_linear_mipmap_anisotropic;
uniform sampler2D wear : filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 uv = UV/1.19;
	vec2 q = vec2(p.x-p.z,p.y);
	vec3 cracks = texture(wear,q*.178).rgb;
	float leak = texture(wear,q*vec2(.57,.07)).g;
	float scale = texture(wear,q*.57).r;
	float edge = 1.-smoothstep(0.,.71,min(abs(p.y-4.45),abs(p.y-11.06)));
	float mask = smoothstep(.70,.81,cracks.g*.59+scale*.29+leak*.11+.14*edge);
	vec3 stone = texture(wash,uv*1.16).rgb;
	stone = mix(vec3(.804,.724,.579),stone,.25);
	stone *= (1.-cracks.b*.12-leak*.16-edge*(.11+scale*.16));
	ALBEDO = mix(stone,texture(brick,uv).rgb,mask);
	NORMAL_MAP = mix(texture(wash_normal,uv*1.16).rgb,texture(brick_normal,uv).rgb,mask);
	NORMAL_MAP_DEPTH = mix(.26,1.,mask);
	vec3 orm = mix(texture(wash_arm,uv*1.16).rgb,texture(brick_arm,uv).rgb,mask);
	AO = orm.r;
	ROUGHNESS = max(.59,orm.g);
}
