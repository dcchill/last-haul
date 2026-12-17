shader_type spatial;
render_mode cull_disabled;
varying vec3 local_point;

float hash3(vec3 p) {
	p = fract(p * vec3(.1071, .1137, .0987));
	p += dot(p, p.yxz + 19.73);
	return fract((p.x + p.y) * p.z);
}

float tissue_noise(vec3 p) {
	vec3 a = floor(p);
	vec3 w = smoothstep(vec3(0.), vec3(1.), fract(p));
	return mix(mix(mix(hash3(a), hash3(a+vec3(1,0,0)), w.x),
		mix(hash3(a+vec3(0,1,0)), hash3(a+vec3(1,1,0)), w.x), w.y),
		mix(mix(hash3(a+vec3(0,0,1)), hash3(a+vec3(1,0,1)), w.x),
		mix(hash3(a+vec3(0,1,1)), hash3(a+vec3(1,1,1)), w.x), w.y), w.z);
}

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec3 p = local_point;
	float mottle = tissue_noise(p*24.);
	float grain = tissue_noise(p*vec3(129.,211.,70.) + mottle);
	float fibre = smoothstep(.73,.97,sin(p.y*464. + p.x*161. + mottle*15. + grain*2.));
	float groove = (1.-smoothstep(.0,.065,abs(mottle-.4))) * grain;
	vec3 base = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { base = pow(base,vec3(2.2)); }
	ALBEDO = mix(base,vec3(.14,.012,.009),groove*.56) * (.69 + mottle*.46 + grain*.32 + .12*fibre);
	ROUGHNESS = clamp(.23 + grain*.35 + fibre*.08 + .22*base.g,.22,.73);
	SPECULAR = .38;
}
