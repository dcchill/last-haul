// World XZ in metres. R/G are inverted distances to pavement and wheel track
// centres. B is crown cover. A is the surveyed bed depth below dry grade.
uniform sampler2D basin : filter_linear_mipmap, repeat_disable;
vec4 district(vec2 p) {
	return texture(basin,(p+vec2(460.,235.))/720.);
}
