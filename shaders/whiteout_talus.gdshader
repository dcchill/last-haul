shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D talus_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D talus_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D talus_arm : filter_linear_mipmap;
uniform sampler2D bed_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bed_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D bed_arm : filter_linear_mipmap;
uniform sampler2D crust_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D crust_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D crust_roughness : filter_linear_mipmap;
uniform float snow_load = .42;
varying vec3 world;
varying vec3 surface;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// MultiMesh has non-uniform survey fits. Transform normals by the
	// cofactor matrix to keep snow off vertical faces even on a tall slab.
	mat3 t = mat3(MODEL_MATRIX);
	mat3 cof = mat3(cross(t[1],t[2]),cross(t[2],t[0]),cross(t[0],t[1]));
	surface = normalize(cof*NORMAL);
}

void fragment() {
	vec3 n = normalize(surface);
	vec3 w = pow(abs(n),vec3(5.));
	w /= max(.001,w.x+w.y+w.z);
	vec3 p = world/2.7;
	vec3 bed = texture(bed_diffuse,p.zy).rgb*w.x + texture(bed_diffuse,p.xz).rgb*w.y + texture(bed_diffuse,p.xy).rgb*w.z;
	vec2 yz = texture(bed_nor_gl,p.zy).rg*2.-1.;
	vec2 xz = texture(bed_nor_gl,p.xz).rg*2.-1.;
	vec2 xy = texture(bed_nor_gl,p.xy).rg*2.-1.;
	vec2 quartz = texture(bed_arm,p.xz).rg;
	vec3 seams = vec3(0.,-yz.y,yz.x)*w.x+vec3(xz.x,0.,-xz.y)*w.y+vec3(xy.x,-xy.y,0.)*w.z;
	vec3 color = texture(talus_diffuse,UV).rgb;
	vec3 arm = texture(talus_arm,UV).rgb;
	// Use the scan's own relief for chipped edges. Overprint large faces
	// with metre-scale breakup, including on the outer headwalls.
	float gray = dot(bed,vec3(.28,.54,.18));
	vec3 rock = dot(color,vec3(.33,.53,.14))*vec3(.91,.94,.99)*(.58+gray*2.4);
	vec2 cap_uv = (world.xz + world.y*vec2(.47,.27))*.4;
	vec3 frost = texture(crust_diffuse,cap_uv).rgb;
	vec2 snow = texture(crust_nor_gl,cap_uv).rg*2.-1.;
	float rough = texture(crust_roughness,cap_uv).r;
	float cap = smoothstep(.61,.89,n.y+.115*n.x+(gray-.23)*.83+(snow_load-.42)*.53+.09*seams.y);
	ALBEDO = mix(rock, frost*vec3(.71,.8,.87),cap);
	AO = mix(arm.r*mix(.81,1.,quartz.r),1.,cap);
	ROUGHNESS = mix(arm.g*.79+quartz.g*.21,max(.71,rough),cap);
	seams = mix(.93*seams,vec3(snow.x,0.,-snow.y)*.73,cap);
	seams -= n*dot(seams,n);
	NORMAL = normalize(mat3(VIEW_MATRIX)*(n+seams));
	NORMAL_MAP = texture(talus_nor_gl,UV).rgb;
	NORMAL_MAP_DEPTH = .84-.72*cap;
}
