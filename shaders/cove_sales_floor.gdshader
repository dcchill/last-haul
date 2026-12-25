shader_type spatial;
#include "res://shaders/cove_courses.gdshaderinc"

uniform sampler2D tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
varying vec2 plan;

void vertex() {
	plan = VERTEX.xz;
}

void fragment() {
	// One-foot composition tile, including the quarter-round display bay.
	// Choose a different pair of courses per cell and filter in metres.
	vec2 st = plan/(12.*.3048);
	vec2 dx = dFdx(st), dy = dFdy(st);
	vec2 sample_at = st+course_offset(floor(st*12.),vec2(6.));
	vec3 color = textureGrad(tile,sample_at,dx,dy).rgb;
	vec2 finish = textureGrad(arm,sample_at,dx,dy).rg;
	vec3 bump = textureGrad(relief,sample_at,dx,dy).rgb;
	vec2 p = plan;
	vec3 soil = texture(wear,p*.085).rgb;
	vec3 grit = texture(wear,p*.63+soil.gb*.034).rgb;
	// The two 4-bay gondolas and the till retain wax around the kick plates.
	float end = abs(p.y+4.89)-2.32;
	float side = min(abs(p.x+.6),abs(p.x-1.9))-.54;
	float edge = min(max(side,end),max(abs(p.x-4.39)-.53,abs(p.y+4.94)-2.18));
	float base = 1.-smoothstep(.0,.22,edge+.065*(grit.g-.5));
	float track = 1.-smoothstep(.14,.83,abs(p.x-.71+.36*sin(p.y*.76)));
	float queue = 1.-smoothstep(.13,.8,abs(p.x-3.15));
	float walked = max(track,queue)*(1.-smoothstep(2.4,4.6,end+2.1))*(1.-base);
	float grit_in = exp(-.58*abs(p.y))*exp(-.65*abs(p.x-1.15));
	float dirt = clamp(.15*base+.32*soil.b+.18*grit.g+.49*grit_in-.12*walked,0.,.85);
	float wax = walked*(.31+.69*soil.g);
	// Old green and ivory tiles have dulled together.
	float pale = smoothstep(.19,.39,dot(color,vec3(.21,.72,.07)));
	color *= mix(vec3(.90,.82,.72),vec3(.53,.51,.47),pale);
	color += vec3(.052,.047,.038)*finish.r;
	// The coating dulls first around the door and in the queue.
	color *= 1.-.23*walked-.13*grit_in;
	ALBEDO = mix(color,vec3(.049,.033,.021),dirt)*(.92+.15*grit.r);
	AO = finish.r*(1.-.57*base);
	ROUGHNESS = clamp(finish.g+.11*dirt-.16*wax,.44,.93);
	SPECULAR = .24+.1*wax;
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = .82;
}
