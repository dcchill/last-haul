shader_type spatial;
render_mode blend_mul, unshaded, fog_disabled, depth_draw_never, shadows_disabled, cull_disabled;

// Use only the actual finished floor triangles. The imported face and this
// pass share geometry. Nudge depth in reverse Z without lifting the shadow.
uniform sampler2D floor_contacts : filter_linear_mipmap, repeat_disable;
uniform sampler2D wear : filter_linear_mipmap;
varying vec3 site;

void vertex() {
	site = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX,1.);
	POSITION.z += .000007 * POSITION.w;
}

void fragment() {
	vec3 marks = texture(floor_contacts,UV).rgb;
	vec3 worn = texture(wear,site.xz*.366+site.y*.181).rgb;
	vec3 scuff = texture(wear,site.zx*vec2(1.117,.64)).rgb;
	float nearby = 1.-smoothstep(12.,26.,length(VERTEX));
	float shade = marks.r * .64 + marks.g * .36;
	float sediment = smoothstep(.15,.89,worn.b+.42*scuff.g);
	float dirt = (.27*marks.g+.17*marks.b)*sediment+.09*marks.b*worn.r;
	vec3 tone = vec3(1.) - shade*vec3(.98,.993,1.02) - dirt*vec3(.73,.96,1.12);
	ALBEDO = mix(vec3(1.),max(tone,vec3(.18)),nearby);
	ALPHA = 1.;
}
