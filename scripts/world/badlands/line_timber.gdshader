shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fiber : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying float age;
void vertex(){
	age = fract(dot(MODEL_MATRIX[3].xz,vec2(.15426,.352)));
}
void fragment(){
	vec2 scale = vec2(2.,-.29);
	vec2 uv = UV * scale + age;
	float line=texture(grain,uv*vec2(4.,.34)).r;
	vec3 stock=texture(grain,uv).rgb;
	float brightness=dot(stock,vec3(.31,.55,.14));
	float bleach=smoothstep(.06,.19,line)*.33+.17*age;
	float damp=1.-smoothstep(.09,.84,UV.y+.87*line);
	vec3 timber=mix(vec3(.82,.65,.46),vec3(1.3,1.18,1.),bleach);
	ALBEDO=timber*(brightness*.78+.23*line)*(1.-.64*damp);
	vec2 slope=texture(fiber,uv).rg-.5;
	vec3 side=cross(VIEW_MATRIX[1].xyz,NORMAL);
	NORMAL=normalize(NORMAL+.42*side*slope.x+.17*VIEW_MATRIX[1].xyz*slope.y);
	ROUGHNESS=clamp(.76+.17*bleach-.15*damp-.12*line,.54,.9);
	SPECULAR=.2;
}
