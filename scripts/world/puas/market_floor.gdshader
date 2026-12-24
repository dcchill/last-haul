shader_type spatial;
// Vitreous quarry tile, patched along the counter lines. Darker joints retain dirt.
uniform sampler2D tile : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform sampler2D wear : filter_linear_mipmap_anisotropic;
uniform bool checker;
varying vec2 plan;
void vertex() {
	plan = VERTEX.xz;
}
void fragment() {
	vec2 uv = UV*(checker ? .35 : .48);
	vec2 unit = floor(uv*8.);
	float tone = fract(sin(dot(unit, vec2(15.271,41.868)))*119.4);
	vec3 lye = texture(wear,plan*vec2(.192,.229)).rgb;
	vec3 grit = texture(wear,plan*vec2(.78,.63)+.18).rgb;
	float splash = 1.-smoothstep(.07,1.,min(abs(plan.x+6.93),abs(plan.y+9.82)));
	float spill = 1.-smoothstep(.31,1.33,distance(plan,vec2(-2.02,-12.66)));
	float track = 1.-smoothstep(.36,1.465,abs(plan.x-.783));
	float traffic = max(track*(1.-smoothstep(-1.,-0.15,-plan.y-6.46)),spill);
	float grime = (.39*lye.b+.13*lye.g+.32*grit.g)*max(.38,max(splash,traffic));
	grime += smoothstep(.64,.83,grit.r*.41+lye.g*.62)*.23;
	vec3 tint = mix(vec3(.668,.576,.441),vec3(.506,.446,.342),tone);
	// Two courses of darker tile edge the display and the worn counter route.
	float row = abs(unit.y+6.);
	float band = step(1.,row)*step(row,2.);
	band = max(band,step(23.,abs(unit.x)));
	if (checker) {
		vec3 light = vec3(1.22,1.148,.97);
		vec3 dark = vec3(.29,.367,.349);
		float square = mod(unit.x+unit.y,2.);
		tint = mix(light,dark,square)*(.92+.17*tone);
		band = step(12.,abs(unit.x));
	}
	vec3 orm = texture(arm,uv).rgb;
	ALBEDO = texture(tile,uv).rgb*mix(tint,vec3(.319,.212,.142),band)*(1.-grime);
	ROUGHNESS = clamp(orm.g+.23*grime-.19*traffic+.07*lye.g,.25,.96);
	AO = orm.r;
	NORMAL_MAP = texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH = .867;
}
