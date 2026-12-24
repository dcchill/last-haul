shader_type spatial;
uniform sampler2D diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform sampler2D other_diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D other_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D other_arm : filter_linear_mipmap_anisotropic;
uniform sampler2D wear : filter_linear_mipmap;
uniform vec3 tone : source_color;
uniform float span;
uniform int grade;
varying vec3 p;
varying vec3 slope;
void vertex() {
	p = VERTEX;
	slope = NORMAL;
	TANGENT = normalize(cross(NORMAL, abs(NORMAL.z) < .88 ? vec3(0.,0.,1.) : vec3(0.,1.,0.)));
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}
void fragment() {
	vec2 plane = p.xz;
	if (abs(slope.y)<.5) {
		plane = abs(slope.x)>.5 ? p.zy : p.xy;
	}
	vec2 uv = plane / span;
	vec2 uvb = mat2(vec2(.71,.49),vec2(-.49,.71))*uv + vec2(.38,.19);
	vec2 survey = vec2(dot(p.xz,vec2(.779,.627)),dot(p.xz,vec2(-.627,.779)));
	vec3 marks = texture(wear, plane*.294).rgb;
	vec3 scale = texture(wear, plane*.038).rgb;
	vec3 color = texture(diffuse,uv).rgb * tone;
	vec3 rough = texture(arm,uv).rgb;
	vec3 normal = texture(nor_gl,uv).rgb;
	float steel = 0.;
	if (grade == 0 || grade == 6) {
		float blend = smoothstep(.09,.64, scale.r*.72 + scale.b*.36);
		float dirt = 0.;
		if (grade == 0) {
			// Keep the 3 m cracked scan in worn patches and along the gutter.
			dirt = smoothstep(.77,.99,UV.y);
			float weathered = smoothstep(.23,.71,scale.g*.53 + marks.g*.47);
			blend = .88-.63*weathered-.21*dirt;
			uvb = plane / 2.;
		}
		vec3 fine = texture(other_diffuse,uvb).rgb;
		if (grade == 0) {
			// Match the mid-grey normalized scan to the darker road exposure.
			fine = .105 + (fine-.215)*.28;
		}
		color = mix(color,fine*tone,blend) * (1.-dirt*(.13+.26*marks.b));
		rough = mix(rough,texture(other_arm,uvb).rgb,blend);
		normal = mix(normal,texture(other_nor_gl,uvb).rgb,blend);
		if (grade == 0 && UV.x > .5) {
			float mark = smoothstep(.1,.44,.81*marks.b+.25*marks.g-.21*marks.r);
			color = mix(color, UV.x < 1.5 ? vec3(.86,.53,.071) : vec3(.78,.74,.66), .81*mark);
			rough.g = mix(rough.g,.73,mark);
		}
	} else if (grade >= 1 && grade <= 4) {
		vec2 step_m = grade==1 ? vec2(.255,.167) : grade==2 ? vec2(1.05) :
			grade==3 ? vec2(.212,.103) : vec2(1.65,1.72);
		vec2 run = survey;
		if (grade == 1 || grade == 3) {
			run.x += step_m.x*.5*mod(floor(run.y/step_m.y),2.);
		}
		vec2 unit = run / step_m;
		vec2 cell = floor(unit);
		vec2 local = fract(unit)-.5;
		vec2 edge = step_m * (.5-abs(local));
		float width = max(.0006, length(fwidth(survey))*.55);
		float joint = grade == 1 ? .008 : grade == 3 ? .0034 : .005;
		float crack = min(edge.x,edge.y) - .0019*marks.g;
		float mortar = (1.-smoothstep(joint-width*.4,joint+width,crack))*min(1.,joint*1.8/width);
		float fleck = fract(52.982 * fract(dot(cell,vec2(.06711,.005837))));
		color *= mix(.84+fleck*.26,1.,smoothstep(.023,.08,width));
		if (grade == 3) {
			color *= vec3(1.07, .85+.33*fleck,.81+.34*fleck);
			float clay = fract(7.832 * fract(dot(cell, vec2(.172443,.382929))));
			color *= mix(.86+.28*clay,1.,smoothstep(.009,.038,width));
			color = mix(color,vec3(.08,.061,.045),mortar*.64);
		}
		color *= 1.-mortar*.51;
		float lip = (1.-smoothstep(joint,joint+.004,crack))*min(1.,.002/width);
		normal.xy += lip*.29*(edge.x<edge.y ? vec2(.779,.627)*sign(local.x) : vec2(-.627,.779)*sign(local.y));
	} else if (grade >= 8) {
		steel = grade==10 ? 0. : .48;
		color *= .62+.37*marks.g;
	}
	ALBEDO = color * (.85+.15*marks.r) * (.88+.17*scale.g);
	ROUGHNESS = clamp(rough.g*.9 + .08 + marks.b*.07, .22,.98);
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = .95;
	AO = rough.r;
	METALLIC = steel;
}
