shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D coat : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D packed : filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
varying vec3 point;
varying vec3 facing;
void vertex() {
	point = VERTEX;
	facing = NORMAL;
}
void fragment() {
	// Curvature sign from the change in surface normal along the surface.
	vec3 dx = dFdx(point);
	vec3 dy = dFdy(point);
	float span = dot(dx,dx)+dot(dy,dy);
	float bend = (dot(dFdx(facing),dx)+dot(dFdy(facing),dy))/max(span,.000001);
	float edge = smoothstep(3.0,35.0,bend);
	float recess = smoothstep(5.0,26.0,-bend);
	vec3 w = pow(abs(normalize(facing)),vec3(4.0));
	w /= max(.001,w.x+w.y+w.z);
	// Authored UVs repeat per panel. Project colour in metre space instead.
	vec3 tint = texture(coat,point.zy).rgb*w.x+texture(coat,point.xz).rgb*w.y+texture(coat,point.xy).rgb*w.z;
	tint = mix(vec3(.053,.063,.029),tint,.54);
	vec3 data = texture(packed,UV).rgb;
	float wear = edge*smoothstep(.4,.56,data.g);
	float chip = smoothstep(.57,.92,wear);
	float grime = clamp(recess*.32+(.12-.1*facing.y)*data.g,0.0,.65);
	vec3 paint = mix(tint,vec3(.16,.12,.081),smoothstep(.34,.8,wear));
	ALBEDO = mix(mix(paint,vec3(.52,.53,.49),chip),vec3(.062,.048,.029),grime);
	METALLIC = max(data.b,chip)*(1.0-grime);
	ROUGHNESS = clamp(mix(data.g,.35,chip)+.17*grime,.16,.94);
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = .24;
}
