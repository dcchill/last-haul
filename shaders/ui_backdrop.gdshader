shader_type canvas_item;
uniform float alpha = 1.0;
uniform sampler2D cloth : source_color, filter_linear;
void fragment() {
	vec3 weave = texture(cloth,UV).rgb;
	float lamp = 1.0-smoothstep(0.0,1.15,length((UV-vec2(0.13,0.05))*vec2(1.1,1.0)));
	COLOR = vec4(vec3(0.029,0.038,0.035)+vec3(0.035,0.049,0.05)*lamp + weave*(0.32+0.18*lamp),alpha);
}
