shader_type canvas_item;
render_mode blend_add;
uniform float infection = 0.0;
uniform float pulse = 0.0;
uniform bool distort = false;
void fragment() {
	vec2 st = UV;
	float focus = 1.0-smoothstep(0.0,0.5,distance(st,vec2(0.52,0.265)));
	float offset = distort ? 0.009*infection*focus*(0.55+0.45*pulse) : 0.0;
	vec3 src = texture(TEXTURE,st).rgb;
	float fibre = max(0.0,src.r-src.g);
	vec3 clean = vec3(0.75,0.93,1.0)*src.g;
	vec3 sick = vec3(texture(TEXTURE,st+vec2(offset,0)).r,src.g*0.44,src.b*0.72);
	vec3 print_color = mix(clean,sick,infection)+vec3(1.0,0.03,0.16)*fibre*(1.0+infection*6.0+pulse);
	COLOR = vec4(print_color*COLOR.rgb,COLOR.a);
}
