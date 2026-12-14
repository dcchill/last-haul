shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Small soft occlusion at an article's footprint. An instance's colour
// encodes a lower density for writing desks and other open frames.
varying float density;
void vertex() {
	density = COLOR.r;
}
void fragment() {
	vec2 v = abs(UV - .5)*2.;
	float region = length(max(vec2(0.), v-vec2(.5)));
	ALBEDO = vec3(.005,.007,.011);
	ALPHA = (1.-smoothstep(.06,.50,region))*density*(1.-smoothstep(14.,28.,length(VERTEX)));
}
