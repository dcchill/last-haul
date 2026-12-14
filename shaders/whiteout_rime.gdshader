shader_type spatial;
render_mode blend_mix,depth_draw_never;
// A local pass over the animated, textured surfaces. Windward seams hold
// a crust, sheltered folds still show the original fabric or skin.
uniform vec3 tint : source_color = vec3(0.64,0.76,0.81);
uniform float frost = 0.6;
uniform bool uniform_coat = false;

varying float upward;
varying float height;
varying vec3 local_p;

void vertex(){
	local_p = VERTEX;
	height = (MODEL_MATRIX*vec4(VERTEX,1.0)).y - MODEL_MATRIX[3].y;
	upward = (MODEL_NORMAL_MATRIX*NORMAL).y;
}

float fleck(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float patch_at(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(fleck(i),fleck(i+vec2(1,0)),f.x),
		mix(fleck(i+vec2(0,1)),fleck(i+vec2(1)),f.x),f.y);
}
void fragment(){
	vec2 p = UV*48.0;
	float crust = 0.6*patch_at(p) + 0.27*patch_at(p*4.0) + 0.13*fleck(floor(p*31.0));
	float ice = smoothstep(0.37,0.81,crust+0.32*upward-0.14);
	float edge = smoothstep(0.56,0.59,crust+0.12*upward);
	vec3 base = tint*(crust*0.62+0.38);
	float strength = frost*(ice*0.65 + 0.16 + edge*0.14);
	if (uniform_coat) {
		float coat = smoothstep(0.67,0.74,height)*(1.0-smoothstep(1.46,1.52,height));
		float y = height+0.012*patch_at(p*0.33);
		float band = smoothstep(1.32,1.33,y)*(1.0-smoothstep(1.351,1.36,y));
		base=mix(base,vec3(0.78,0.74,0.63),band);
		strength=0.46*coat+band*0.16+0.31*ice;
	}
	ALBEDO = mix(base,vec3(0.71,0.82,0.9),ice);
	ROUGHNESS = mix(0.88,0.38,edge*ice);
	ALPHA = clamp(strength,0.0,0.84);
}
