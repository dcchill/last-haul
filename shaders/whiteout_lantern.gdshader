shader_type spatial;
// The visible lens and its small aureole share the depth of the fixture.
// Keep scene fog, depth testing and weather. No light cast on nearby surfaces.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
varying vec3 tint;
varying float strength;

void vertex() {
	vec3 origin = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float d = length(origin);
	float width = (.84 + .011 * min(300.,d)) * COLOR.a;
	origin.xy += (UV-.5)*width;
	VERTEX = origin;
	tint = COLOR.rgb;
	strength = smoothstep(.7,6.,d) * (1.-smoothstep(250.,494.,d));
}

void fragment() {
	vec2 v = 2.*UV-1.;
	float r = dot(v,v);
	float lens = 1.-smoothstep(.001,.022,r);
	float scatter = max(0.,1./(1.+35.*r)-.028);
	ALBEDO = tint * (lens*2.19+scatter);
	ALPHA = strength*min(1.,scatter*1.71+lens);
}
