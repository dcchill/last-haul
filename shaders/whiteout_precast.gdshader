shader_type spatial;
// Cast returns and cores are in building metres. Motifs stay registered on
// both sides of a joint and across lintels split by glazing.
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(.47,.49,.51);
uniform float pitch = 4.0;
uniform vec2 extent = vec2(8.0,8.0);
varying vec3 p;
varying vec3 n;
varying vec3 site;

void vertex(){
	p = VERTEX;
	n = NORMAL;
	site = NODE_POSITION_WORLD;
}

float hash2(vec2 v){
	vec3 s = fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
	s += dot(s, s.yzx + 33.33);
	return fract((s.x + s.y) * s.z);
}

void fragment(){
	vec2 uv = abs(n.y) > .65 ? p.xz : (abs(n.x) > .5 ? p.zy : p.xy);
	float outboard = step(.9,max(abs(p.x)/extent.x,abs(p.z)/extent.y)) * step(.1,dot(n.xz,p.xz));
	vec2 panel = uv/vec2(2.55,pitch*.5);
	vec2 f = fract(panel);
	vec2 edge = min(f,1.-f)*vec2(2.55,pitch*.5);
	vec2 w = max(fwidth(uv),vec2(.0001));
	vec2 joint = 1.-smoothstep(.005-w*.55,.013+w*.55,edge);
	vec2 uvw = uv + site.xz*.13;
	float stone = texture(aggregate,uvw*.29).r;
	float patina = texture(aggregate,uvw*.074).g;
	float rain = texture(aggregate,uvw * vec2(.84,.065)).r;
	float pores = texture(aggregate,uvw * vec2(1.8,2.2)).r;
	float runoff = smoothstep(.53,.82,1.-rain*.8+patina*.2) * (f.y*.57+.38);
	float seams = max(joint.x,joint.y);
	float bolt = length(abs(f-.5)*vec2(2.55,pitch*.5) - vec2(1.10,pitch*.25-.23));
	float tie = (1.-smoothstep(.014,.032+min(.022,w.x),bolt))*(1.-smoothstep(.026,.10,w.x));
	float waterline = (1.-smoothstep(0.,.96+patina*.6,p.y))*outboard;
	vec3 col = tint*(.86+.21*hash2(floor(panel)+site.xz));
	col *= clamp(.38+.63*stone+.37*patina+.24*pores,.52,1.48);
	col *= 1.-.44*seams-.34*tie;
	// Concentrate iron bleed below form ties and at rough joints.
	float bleed = 1.-smoothstep(.018,.093+patina*.09,abs(edge.x-.175+.041*(pores-.5)));
	bleed *= outboard*smoothstep(.21,.25,(1.-f.y)*pitch*.5)*smoothstep(.12,.76,f.y)*smoothstep(.26,.65,patina+.33*rain);
	col *= 1.-.49*waterline-.51*runoff*outboard;
	col *= 1.-.32*smoothstep(.43,.69,rain)*smoothstep(.06,.62,f.y)*outboard;
	col *= vec3(1.)-bleed*vec3(.26,.39,.46);
	col += vec3(.032,.012,.002)*outboard*runoff;
	ALBEDO = col;
	ROUGHNESS = .92-.20*runoff;
	SPECULAR = .25;
}
