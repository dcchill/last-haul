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
	float bed = texture(stone,st*vec2(.17,1.53)).r;
	float shelf = clamp((bed-lamina)*.39,-.081,.081);
	float cap = smoothstep(.54,.83,n.y+(grit.r-.18)*.88+lamina*.32+(snow_load-.42)*.46+shelf);
	vec3 rock = (.029+grit*.41)*vec3(.68,.79,.87)*(.38+lamina*1.4+bed*.69+shelf);
	ALBEDO = mix(rock,vec3(.53,.63,.73)*(.78+.64*grit.r),cap);
	// Project the tangent relief on all three faces. On the top, a
	// vertical sample alone stretched the same row across the cap.
	vec2 yz = texture(grain,p.zy*.25).xy*2.-1.;
	vec2 xz = texture(grain,p.xz*.25).xy*2.-1.;
	vec2 xy = texture(grain,p.xy*.25).xy*2.-1.;
	vec3 micro = vec3(0.,-yz.y,yz.x)*w.x+vec3(xz.x,0.,-xz.y)*w.y+vec3(xy.x,-xy.y,0.)*w.z;
	micro -= normalize(n)*dot(micro,normalize(n));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*micro*mix(.5,.18,cap));
	ROUGHNESS = .9;
}
