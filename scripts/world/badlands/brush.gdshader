shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform vec4 lh_air;
uniform sampler2D sprig : source_color, filter_linear_mipmap, repeat_disable;
uniform float reach;
uniform bool grass;
uniform bool willow;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ridges : hint_normal, filter_linear_mipmap, repeat_enable;
varying float hue;
varying float range;
void vertex() {
	vec3 origin=MODEL_MATRIX[3].xyz;
	// Both sides of a stool share the same root. Vary spread and habit
	// per crown, letting a broken side admit daylight through the forks.
	if (!willow && !grass) {
		float open = sin(dot(origin.xz,vec2(1.34,2.31)));
		float side = smoothstep(-.28,.28,VERTEX.z*sign(open));
		VERTEX.y *= 1.03 + .19*open - .32*side*abs(open);
		VERTEX.x *= 1.03 - .18*open;
	}
	hue=fract(dot(origin.xz,vec2(.1234,.8273)));
	range=distance(CAMERA_POSITION_WORLD,origin);
	// Lean the crown and every connected stem together. A willow's base
	// stays anchored inside its solid trunk. Smaller shrubs lean from soil.
	float height=max(VERTEX.y-(willow ? 1.4 : 0.),0.);
	VERTEX.xz+=vec2(hue-.5,fract(hue*5.)-.5)*height*.32;
	if ((UV.x>=0.0 || grass) && range<120.0) {
		float gust=sin(dot(origin.xz,vec2(.3,.17))+TIME*1.7)+.35*sin(4.3*TIME+origin.z);
		float bend=grass ? height*height*3. : (1.-UV.y)*min(1.,VERTEX.y);
		VERTEX.x+=.026*lh_air.w*gust*bend*(1.-smoothstep(75.,120.,range));
	}
}
void fragment() {
	vec3 albedo=COLOR.rgb;
	float alpha=1.0;
	if (UV.x>=0.0) {
		vec4 leaf=texture(sprig,UV);
		albedo*=leaf.rgb;
		alpha=leaf.a;
		// Thin stems carry many differently oriented leaves. Soften the
		// broad planar highlight of each fan without flattening its twigs.
		vec3 crown = normalize((FRONT_FACING ? NORMAL : -NORMAL) + VIEW_MATRIX[1].xyz*1.25);
		NORMAL = normalize(mix(crown,VIEW_MATRIX[1].xyz,.29));
		// Sun-bleached tips above sheltered, woodier growth.
		albedo *= mix(vec3(.76,.77,.72),vec3(1.31,1.22,1.04),1.-UV.y);
		float dry = willow ? .08 : .28;
		albedo = mix(albedo,vec3(1.07,.97,.78)*dot(albedo,vec3(.23,.64,.13)),dry);
		BACKLIGHT=albedo*.22;
	} else if (willow && range<85.) {
		// Borrow the longitudinal furrows from the existing bark set.
		// Desaturate them and retain the red-grey willow stem colour.
		vec2 uv=vec2(-UV.x,-UV.y);
		float grain=dot(texture(bark,uv).rgb,vec3(.24,.64,.12));
		float detail=1.-smoothstep(55.,85.,range);
		albedo*=mix(1.,clamp(grain*8.8,.28,1.7),detail);
		vec2 slope=texture(ridges,uv).rg-.5;
		vec3 side=cross(NORMAL,VIEW_MATRIX[1].xyz);
		NORMAL=normalize(NORMAL+(side*slope.x+cross(NORMAL,side)*slope.y)*detail);
	}
	ALBEDO=albedo*mix(vec3(.80,.76,.75),vec3(1.23,1.18,.97),hue);
	ROUGHNESS=.91;
	SPECULAR=.19;
	ALPHA=alpha;
	ALPHA_SCISSOR_THRESHOLD=mix(.54,.33,smoothstep(9.,64.,range))+smoothstep(reach*.7,reach,range);
}
