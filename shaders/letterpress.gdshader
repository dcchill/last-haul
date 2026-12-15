shader_type canvas_item;
// The same ink catches differently on the high threads and the worn folds.
uniform sampler2D weave : source_color, filter_linear;
void fragment() {
	vec4 ink = texture(TEXTURE,UV)*COLOR;
	float rag = texture(weave,UV*vec2(1.0,0.82)+vec2(0.0,0.07)).r;
	float pin = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.00583))));
	ink.a *= (1.0-smoothstep(0.115,0.42,rag)*0.94)*(0.94+0.06*pin);
	COLOR = ink;
}
