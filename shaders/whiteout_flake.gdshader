shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled;
varying float dissolve;

void vertex() {
	// The particles keep their physical path, scale and lifetime in world
	// space. Let the shutter elongate fast flakes and resolve slow grains.
	vec3 view_pos = (VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	float angle = .24+.16*sin(INSTANCE_CUSTOM.y*5.);
	mat2 lean = mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)));
	VERTEX.xy = lean * VERTEX.xy * size;
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(view_pos,1.));
	MODELVIEW_NORMAL_MATRIX = mat3(1.);
	dissolve = smoothstep(.34,2.2,-view_pos.z)*(1.-smoothstep(13.,23.,-view_pos.z));
}
void fragment() {
	vec2 q = UV*2.-1.;
	float blur = dot(q,q);
	ALPHA = dissolve*(1.-smoothstep(.036,.96,blur))*.85;
	ALBEDO = vec3(.86,.92,.98);
	BACKLIGHT = ALBEDO*.24;
	ROUGHNESS = 1.;
}
