shader_type spatial;
render_mode cull_disabled;
global uniform float lh_cove_wet;
uniform sampler2D finish : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D cavity : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D deposits : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
varying vec3 point;
varying vec3 axis;
void vertex() {
	point = VERTEX;
	axis = NORMAL;
}
void fragment() {
	vec2 wall = vec2(point.x + point.z, point.y);
	vec3 fine = texture(deposits, wall * vec2(2.7, 1.1)).rgb;
	vec3 run = texture(deposits, wall * vec2(1.1, .19)).rgb;
	float occlusion = texture(cavity,UV).r;
	vec3 top = texture(deposits,point.xz*.49).rgb;
	float up = smoothstep(.4,.9,axis.y);
	float splash = (1.-smoothstep(.17,.79,point.y+.18*(fine.b-.5)))*(.27+.61*run.r);
	float dust = clamp(.38*up*top.g + splash + .26*pow(run.g,3.) + .18*(1.-occlusion),0.,.78);
	vec3 paint = texture(finish,UV).rgb*tint;
	ALBEDO = mix(paint,vec3(.145,.113,.081)*(.69+.58*fine.g),dust*(1.-.37*lh_cove_wet));
	AO = occlusion;
	ROUGHNESS = mix(.34+.12*fine.r,.83,dust)*(1.-.51*lh_cove_wet);
	METALLIC = .21*(1.-dust);
	CLEARCOAT = .42*(1.-dust);
	CLEARCOAT_ROUGHNESS = .22+.26*dust;
}
