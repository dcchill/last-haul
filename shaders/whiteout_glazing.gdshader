shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform sampler2D ice : filter_linear_mipmap, repeat_enable;
uniform vec3 spill : source_color;
uniform float snow_load = .4;
varying vec3 w;

void vertex() {
	w = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float fleck = texture(ice,vec2(w.x+w.z,w.y)*.69).r;
	float drain = texture(ice,vec2((w.x+w.z)*1.86,w.y*.225)).r;
	float seam = min(min(UV.x,1.-UV.x), min(UV.y,1.-UV.y));
	float freeze = (1.-smoothstep(.02,.225,seam+fleck*.19+(drain-.5)*.16-snow_load*.112));
	float edge = pow(1.-abs(dot(NORMAL,VIEW)),3.0);
	float glow = smoothstep(.38,.93,drain*.4+fleck*.2+UV.y*.41);
	ALBEDO = mix(vec3(.046,.079,.112),vec3(.52,.64,.72),freeze*.82);
	ROUGHNESS = .135 + freeze*.53 + fleck*.053;
	METALLIC = .18;
	ALPHA = clamp(.36+.32*edge+.49*freeze,0.,.98);
	float distance_m = distance(CAMERA_POSITION_WORLD,w);
	float bounce = mix(.19,.91,smoothstep(5.,35.,distance_m));
	EMISSION = spill*bounce*(.68+1.32*glow+.18*drain);
}
