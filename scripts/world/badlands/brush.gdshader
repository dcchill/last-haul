shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D sprig : source_color, filter_linear_mipmap, repeat_disable;
uniform float reach;
varying float hue;
varying float range;
void vertex() {
	vec3 origin=MODEL_MATRIX[3].xyz;
	hue=fract(dot(origin.xz,vec2(.1234,.8273)));
	range=distance(CAMERA_POSITION_WORLD,origin);
	if (UV.x>=0.0 && range<120.0) {
		float gust=sin(dot(origin.xz,vec2(.3,.17))+TIME*1.7)+.35*sin(4.3*TIME+origin.z);
		VERTEX.x+=.026*gust*(1.-UV.y)*min(1.,VERTEX.y);
	}
}
void fragment() {
	vec3 albedo=COLOR.rgb;
	float alpha=1.0;
	if (UV.x>=0.0) {
		vec4 leaf=texture(sprig,UV);
		albedo*=leaf.rgb;
		alpha=leaf.a;
		BACKLIGHT=albedo*.23;
	}
	ALBEDO=albedo*mix(vec3(.80,.76,.75),vec3(1.23,1.18,.97),hue);
	ROUGHNESS=.91;
	SPECULAR=.19;
	ALPHA=alpha;
	ALPHA_SCISSOR_THRESHOLD=mix(.49,.26,smoothstep(8.,50.,range))+smoothstep(reach*.7,reach,range);
}
