shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D ripple : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment(){
	// The zero contour is also the boundary used by level_at().
	if (UV.x <= 0.) { discard; }
	vec2 a = texture(ripple,p*.44 + TIME*vec2(.026,.013)).rg-.5;
	vec2 b = texture(ripple,p.yx*.28 + TIME*vec2(-.013,.017)).rg-.5;
	float margin = smoothstep(.0,.11,UV.x+.03*a.x);
	vec2 slope = (a+b.yx)*(.32*margin+.04);
	NORMAL = normalize((VIEW_MATRIX*vec4(slope.x,1.,slope.y,0.)).xyz);
	ALBEDO = mix(vec3(.092,.048,.023),vec3(.059,.048,.028),smoothstep(0.,.21,UV.x))*(1.+.34*b.x);
	ROUGHNESS = mix(.74,.18,margin);
	SPECULAR = mix(.06,.31,margin);
}
