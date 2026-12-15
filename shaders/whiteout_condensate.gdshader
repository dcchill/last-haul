shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
// The warm vapour disperses into the prevailing wind. Offsets are in
// world space so the plume stays downwind as the camera orbits the cells.
uniform sampler2D vapour : repeat_enable, filter_linear_mipmap;
uniform float clock_offset;
varying float daylight;
void vertex() {
	float height = 1.-UV.y;
	vec3 base = NODE_POSITION_WORLD;
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
	vec3 wind = vec3(.95,0.,.32);
	vec3 p = base + wind*(height*height*9.0+height*sin(TIME*.58+clock_offset))
		+ height*vec3(0.,16.,0.) + right*VERTEX.x*(.42+height*.93);
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
	daylight = clamp(dot(vec3(.33),CAMERA_DIRECTION_WORLD)*.08+.89,.73,1.);
}
void fragment(){
	float h = 1.-UV.y;
	vec2 uv = vec2(UV.x+clock_offset,h*.94-TIME*.133);
	float curl = texture(vapour,uv*1.4).r;
	float cloud = texture(vapour,uv*vec2(.69,.88)+curl*.18).r;
	float breakup = smoothstep(.15,.76,cloud*.64+curl*.45);
	float edge = 1.-smoothstep(.04,.42,abs(UV.x-.5)+(curl-.47)*.19);
	ALBEDO = vec3(.49,.58,.69)*daylight;
	ALPHA = edge*breakup*(1.-smoothstep(.18,1.,h))*smoothstep(.0,.084,h)*.51;
}
