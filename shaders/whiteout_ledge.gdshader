shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float snow_load = .4;
varying vec3 point;
varying vec3 n;
void vertex() {
	point = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	VERTEX += max(0.,n.y)*vec3(0.,.061*snow_load,0.);
}
void fragment(){
	float chalk = texture(grain,point.xz*.58+point.y*.1).r;
	float t = smoothstep(.14,.67,n.y+chalk*.27+snow_load*.34);
	ALBEDO = mix(vec3(.19,.245,.3),vec3(.70,.77,.87),t)*(.6+.52*chalk);
	ROUGHNESS = .87;
}
