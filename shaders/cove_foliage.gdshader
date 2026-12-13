shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float reach = 0.0;
uniform float wind = 0.018;
uniform float threshold = 0.37;

void vertex(){
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float shade = sin(dot(MODEL_MATRIX[3].xz,vec2(.58,.4)));
	COLOR.rgb *= vec3(1.+.16*shade,1.+.085*shade,1.-.015*shade);
	float wave = sin(dot(p.xz,vec2(0.47,0.24)) + TIME*1.53) + 0.43*sin(TIME*2.53 + p.z);
	VERTEX.x += wave*wind*(1.0-UV.y);
	if(reach>0.0){
		float d = distance(CAMERA_POSITION_WORLD,p);
		VERTEX.y -= smoothstep(reach*(0.49+.11*shade),reach,d)*max(VERTEX.y+0.12,0.0);
	}
}
void fragment(){
	vec4 leaf = texture(leaves,UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = threshold;
	// Both faces share the same outward canopy normal.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = leaf.rgb * COLOR.rgb;
	ROUGHNESS = 0.88;
	BACKLIGHT = ALBEDO * 0.42;
}
