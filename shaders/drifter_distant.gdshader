shader_type spatial;
instance uniform vec4 gait = vec4(0.0);
void vertex() {
	float side = sign(VERTEX.x);
	float cycle = TIME*gait.x+gait.y;
	float swing = sin(cycle+0.21*sin(cycle+gait.w))*side*gait.z;
	float arms = smoothstep(.17,.28,abs(VERTEX.x));
	float ankle = (1.0-smoothstep(.0,.95,VERTEX.y))*(1.0-arms);
	float shoulder = arms*(1.0-smoothstep(.76,1.41,VERTEX.y));
	VERTEX.z += .31*swing*(ankle-shoulder)+.19*max(0.0,VERTEX.y-1.0);
	VERTEX.y += max(0.0,-swing)*.085*ankle;
	VERTEX.x += .024*cos(cycle)*smoothstep(.12,1.5,VERTEX.y)*gait.z;
}
void fragment() {
	ALBEDO = COLOR.rgb*vec3(.67,.63,.57);
	ROUGHNESS = .84;
}
