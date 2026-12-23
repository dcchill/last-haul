shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tidal_bed.gdshaderinc"
uniform float rain;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
varying vec3 pos;
void vertex(){
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
// Crosswind wave trains. Integrate the two partial derivatives so the
// highlight travels down the channel, even across cell boundaries.
vec2 train(vec2 p, vec2 dir, float k, float speed) {
	float phase = k*dot(dir,p)+TIME*speed;
	return dir*(cos(phase)+.24*cos(2.1*phase+1.7));
}
void fragment() {
	vec2 p = pos.xz;
	vec4 info = district(p);
	float column = max(0.,info.a*2.55-.30);
	float shoal = 1.-smoothstep(.0,1.12,column);
	float wind = mix(.95,.26,info.b)*smoothstep(-.17,.73,column);
	vec2 swell = train(p,vec2(.8,.6),5.2,-2.1)*.013 + train(p,vec2(.57,-.82),8.1,-1.84)*.009;
	vec2 wave = train(p+swell,vec2(.87,.49),32.5,4.73)*.022+train(p-swell,vec2(.4,.916),41.2,-6.3)*.016;
	vec2 ripple = train(p+wave,vec2(.31,-.95),73.1,7.2)*.009+train(p,vec2(-.79,.61),97.4,9.4)*.008;
	vec2 slope = (swell+wave+ripple)*(wind+.21+rain*.61);
	vec3 n = normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y));
	NORMAL = FRONT_FACING ? n : -n;
	float grazing = pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	vec3 tea = mix(vec3(.009,.025,.023),vec3(.071,.057,.025),shoal);
	tea *= 1.-info.b*.64;
	// Trace the reflected view against the opaque scene. Fall back to the
	// environment beyond the bank or outside the viewport.
	vec3 ray = reflect(-VIEW,n);
	float hit = 0.;
	vec2 uv = SCREEN_UV;
	float stride = max(.2,-VERTEX.z*.044);
	for (int i=0; i<15; i++) {
		vec3 q = VERTEX + ray*stride;
		if(q.z>-.1) break;
		vec4 clip = PROJECTION_MATRIX*vec4(q,1.);
		vec2 c = clip.xy/clip.w*.5+.5;
		if(any(lessThanEqual(c,vec2(0.))) || any(greaterThanEqual(c,vec2(1.)))) break;
		float d = textureLod(depth_tex,c,0.).r;
		vec4 s = INV_PROJECTION_MATRIX * vec4(c*2.-1.,d,1.);
		float diff = s.z/s.w-q.z;
		if(diff>0. && diff<.28+stride*.39) {
			vec2 edge = min(c,1.-c);
			hit = smoothstep(.0,.048,min(edge.x,edge.y))*smoothstep(.08,.65,stride);
			uv = c;
			break;
		}
		stride *= 1.36;
	}
	vec3 sky = textureLod(screen_tex,uv,.9+wind*.55).rgb;
	float f = (.085+grazing*.68)*hit;
	// The survey is coarser than individual emergent grass blades.
	// Recover the last twenty centimetres optically from the actual bed.
	float scene_depth = textureLod(depth_tex,SCREEN_UV,0.).r;
	vec4 below = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,scene_depth,1.);
	float delta = max(0.,VERTEX.z-below.z/below.w);
	float through = exp(-delta*3.3)*(.86-.52*grazing);
	vec3 bottom = textureLod(screen_tex,SCREEN_UV,0.).rgb;
	ALBEDO = tea*(1.-f)*(1.-through);
	EMISSION = mix(sky*f,bottom*vec3(.92,.93,.82),through);
	ROUGHNESS = .136+wind*.104+rain*.095;
	SPECULAR = .31*(1.-.82*hit)*(1.-through);
}
