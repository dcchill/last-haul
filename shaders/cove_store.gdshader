shader_type spatial;

uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color = vec3(1.);
uniform float span = 1.;
uniform float metal = 0.;
uniform float depth = 1.;
uniform float finish = 1.;
uniform float sun_rain = 0.;
uniform float coating = 0.;
uniform float traffic = 0.;
uniform float rain = 0.;
varying vec3 lot;

void vertex(){
	lot = VERTEX;
}

void fragment(){
	vec2 st = UV / span;
	vec3 pigment = texture(base,st).rgb;
	vec3 response = texture(arm,st).rgb;
	vec3 marks = texture(wear,UV*.79).rgb;
	float foot = 1.-smoothstep(0.,.54,abs(lot.y));
	float exposed = max(step(7.08,lot.z),step(4.91,max(abs(lot.x),-lot.z)));
	float wet = exposed*rain*sun_rain;
	// The recessed apron stays dry except for tracked water at the threshold.
	float track = (1.-smoothstep(.21,1.56,abs(lot.x)))*smoothstep(-2.,4.,lot.z);
	float rub = traffic * track * (.4+.6*marks.b);
	float patina = smoothstep(.48,.91,marks.r)*coating*(.12+.38*foot);
	float damp = sun_rain * foot * (.13+.32*marks.g);
	pigment = mix(pigment,vec3(dot(pigment,vec3(.29,.58,.13))),traffic*.47);
	vec3 paint = mix(pigment*tone,vec3(.245,.164,.096),patina);
	ALBEDO = paint*COLOR.rgb*(1.-damp)*(1.-wet*.28)*(1.-rub*.23);
	METALLIC = metal;
	ROUGHNESS = clamp(finish*response.g + patina*.35 - rub*.15 - wet*.32,.19,.99);
	AO = response.r;
	NORMAL_MAP = texture(relief,st).rgb;
	NORMAL_MAP_DEPTH = depth;
}
