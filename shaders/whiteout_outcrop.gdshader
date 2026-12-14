shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;
uniform float snow_load = .42;

void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 w = pow(abs(normalize(n)),vec3(4.));
	w /= max(.001,w.x+w.y+w.z);
	vec2 st = vec2(p.x+p.z*.6,p.y+.21*p.z-.08*p.x);
	float lamina = texture(stone,st*vec2(.043,.42)).r;
	vec3 grit = texture(stone,p.zy*.25).rgb*w.x + texture(stone,p.xz*.25).rgb*w.y + texture(stone,p.xy*.25).rgb*w.z;
	float cap = smoothstep(.54,.82,n.y+(grit.r-.18)*.81+lamina*.33+(snow_load-.42)*.46);
	vec3 rock = (.042+grit*.48)*vec3(.68,.79,.87)*(.53+lamina*1.3);
	ALBEDO = mix(rock,vec3(.53,.63,.73)*(.78+.64*grit.r),cap);
	vec2 micro = texture(grain,st*.22).xy*2.-1.;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(micro.x,micro.y,.0)*mix(.5,.14,cap));
	ROUGHNESS = .9;
}
