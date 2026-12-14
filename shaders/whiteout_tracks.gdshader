shader_type spatial;
render_mode depth_draw_never, cull_disabled;

void fragment() {
	vec2 p = UV*2.0 - 1.0;
	float toe = length((p-vec2(0.,-.34))*vec2(1.04,1.65));
	float heel = length((p-vec2(0.,.62))*vec2(1.26,2.82));
	float edge = min(heel,toe);
	float tread = smoothstep(.12,.32,abs(fract(UV.y*9.+abs(p.x)*.36)-.5));
	ALBEDO = mix(vec3(.062,.089,.14),vec3(.23,.35,.48),tread);
	ROUGHNESS = .78;
	ALPHA = (1.-smoothstep(.73,1.,edge))*.64*COLOR.a;
}
