// Linear RGBA. Uneven fade, dried deposits, chipped finish and hairline scores.
// Object coordinates keep wear anchored on carried, spinning and dropped items.
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
vec4 surface_sample(sampler2D source, vec3 p, vec3 w) {
	return texture(source,p.zy)*w.x + texture(source,p.xz)*w.y + texture(source,p.xy)*w.z;
}

vec3 surface_weights(vec3 n) {
	vec3 w = n*n;
	w *= w;
	return w / max(dot(w,vec3(1.0)),0.0001);
}
