shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 v=UV*2.-1.;
	vec3 dust=texture(wear,point.xz*.59).rgb;
	float grit=texture(wear,point.zx*2.71).g;
	float edge=length(v)+(dust.r-.5)*.47+(grit-.5)*.24;
	ALBEDO=mix(vec3(.038,.024,.014),vec3(.12,.079,.041),dust.g*grit);
	ROUGHNESS=.93;
	ALPHA=(1.-smoothstep(.16,1.,edge))*(.24+.53*dust.b+.21*grit);
}
