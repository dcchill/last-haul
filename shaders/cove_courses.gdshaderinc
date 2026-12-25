// Translate three copies of a scan on a triangular grid. Lattice is the
// number of complete bond repeats in the scan. A translation by a whole
// bond preserves the mortar and grain direction across the blend.
vec2 course_offset(vec2 cell, vec2 lattice) {
	vec3 h = fract(cell.xyx*vec3(.1031,.1030,.0973));
	h += dot(h,h.yzx+33.33);
	return floor(fract((h.xx+h.yz)*h.zy)*lattice)/lattice;
}

void course_samples(vec2 uv, vec2 lattice, out vec2 a, out vec2 b, out vec2 c, out vec3 weights) {
	vec2 grid = vec2(uv.x-uv.y*.57735,uv.y*1.1547)*1.43;
	vec2 cell = floor(grid);
	vec2 f = fract(grid);
	float side = step(1.,f.x+f.y);
	vec2 d = mix(f,1.-f,side);
	weights = max(vec3(1.-d.x-d.y,d),vec3(0.));
	weights *= weights;
	weights *= weights;
	weights /= dot(weights,vec3(1.));
	a = uv+course_offset(cell+side,lattice);
	b = uv+course_offset(cell+vec2(1.-side,side),lattice);
	c = uv+course_offset(cell+vec2(side,1.-side),lattice);
}

// Differentiate the continuous projection before the discontinuous offsets.
// Explicit gradients keep mip levels and anisotropy stable at cell boundaries.
vec3 course_map(sampler2D tex, vec2 dx, vec2 dy, vec2 a, vec2 b, vec2 c, vec3 weights) {
	return textureGrad(tex,a,dx,dy).rgb*weights.x+
		textureGrad(tex,b,dx,dy).rgb*weights.y+
		textureGrad(tex,c,dx,dy).rgb*weights.z;
}
