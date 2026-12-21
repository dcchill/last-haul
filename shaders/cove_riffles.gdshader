shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alluvium : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool rough_water;
uniform float rain;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	float speed = (rough_water ? 1.37 : 0.32) + rain * 0.24;
	vec2 current = vec2(UV.x, UV.y - TIME * speed);
	vec2 chop = texture(ripples, current * vec2(0.81,0.33)).xy - 0.5;
	vec2 rip = texture(ripples, current.yx * vec2(0.48,1.37) + vec2(0.17,-0.04)*TIME).xy - 0.5;
	float foam_field = texture(alluvium, current*vec2(0.56,0.25)+rip*0.26).r;
	float aeration = smoothstep(0.09,0.41,COLOR.g)*(1.0-COLOR.b);
	float foam = smoothstep(0.18,0.37,foam_field+0.27*chop.y+0.17*rip.x) * aeration;
	vec2 bump = (chop+rip.yx)*(0.27+0.53*aeration+0.16*rain);
	vec3 bed = texture(alluvium,world*0.47+bump*0.18).rgb*vec3(0.73,0.64,0.54);
	vec3 pool = mix(bed,vec3(0.015,0.045,0.039),smoothstep(0.0,0.91,COLOR.r));
	ALBEDO = mix(pool, vec3(0.44,0.52,0.51),foam*0.72);
	ROUGHNESS = 0.18 + 0.16*aeration + 0.31*foam;
	SPECULAR = 0.29;
	NORMAL_MAP = vec3(0.5+bump,1.0);
}
