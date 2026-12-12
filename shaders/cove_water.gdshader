shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
varying vec2 position;
void vertex() {
	position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 a = texture(ripples,position*vec2(.22,.68)+TIME*vec2(.034,.021)).xy;
	vec2 b = texture(ripples,position.yx*.29-TIME*.023).xy;
	vec2 offset = (a+b-1.)*.26;
	NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(offset.x,1.,offset.y));
	ALBEDO = vec3(.023,.047,.043);
	ROUGHNESS = .21;
	SPECULAR = .42;
}
