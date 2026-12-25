// Opt-in for River Bend and Cove only. Planks023A contains 12 staggered
// courses. Keep the same board in all three maps, even across cutouts.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/psx.gdshaderinc"

uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 paint : source_color;
uniform vec4 accent : source_color;
uniform float pitch;
uniform bool vertical;
uniform bool floorboards;
uniform bool woodland;
global uniform float lh_cove_wet;
uniform bool study = false;
uniform bool cove_weather = false;
uniform sampler2D study_grade : filter_nearest, repeat_disable;
uniform vec4 study_bounds;
varying vec3 world;
varying vec3 pos;
varying vec3 face;
varying mat3 to_view;
varying flat vec2 seed;

void vertex() {
	pos = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face = NORMAL;
	to_view = mat3(MODELVIEW_MATRIX);
	seed = fract(MODEL_MATRIX[3].xz * vec2(.3791,.7117));
}

float board_id(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1321,.1649,.1257));
	a += dot(a, a.zxy + 19.19);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	bool cap = abs(face.y) > .65;
	vec3 horizontal = cap || abs(face.z) > .55 ? vec3(1.,0.,0.) : vec3(0.,0.,1.);
	vec3 rise = cap ? vec3(0.,0.,-1.) : vec3(0.,1.,0.);
	vec3 u = vertical ? rise : horizontal;
	vec3 v = vertical ? horizontal : rise;
	vec2 p = vec2(dot(pos,u),dot(pos,v));
	vec2 px = max(.0001 * vec2(1.),.55 * fwidth(p));
	float row = floor(p.y / pitch);
	float id = board_id(vec2(row,seed.x));
	float length_m = floorboards ? 1.96 : (vertical ? 3.5 : 3.67);
	vec2 scale = vec2(1./length_m, -1./(12.*pitch));
	vec2 uv = p * scale + vec2(seed.y+id,floor(12.*seed.x)/12.);
	// Gradients must not include jumps between the randomized atlas rows.
	vec2 dx = dFdx(p)*scale;
	vec2 dy = dFdy(p)*scale;
	vec3 grain = 2. * textureGrad(albedo_tex,uv,dx,dy).rgb;
	vec3 orm = textureGrad(orm_tex,uv,dx,dy).rgb;
	vec2 fine = textureGrad(normal_tex,uv,dx,dy).rg*2.-1.;
	vec3 wear = texture(wear_tex,p*vec2(.76,1.35)+seed).rgb;
	float wash = texture(wear_tex,vec2(dot(pos,horizontal)*.62,pos.y*.12)+seed.yx).b;
	float broad = texture(wear_tex,p*vec2(.18,.14)-seed).b;
	float d = (fract(p.y/pitch+.5)-.5)*pitch;
	float show = 1.-smoothstep(.023,.091,px.y);
	float gap = 1.-smoothstep(.001-px.y,.002+px.y,abs(d));
	float lip = 1.-smoothstep(.001-px.y,.011+px.y,abs(d+.006));
	float strip = 1.-smoothstep(.026-px.y,.029+px.y,abs(d));
	float height = pos.y;
	float condition = 1.;
	if (study) {
		vec4 grade = texture(study_grade,(world.xz-study_bounds.xy)/study_bounds.zw);
		height = world.y-grade.r;
		condition = grade.g>0.?grade.g:1.;
	}
	float foot = 1.-smoothstep(.06,.97,height+.25*(wash-.5));
	float rough = orm.g;
	float cavity = gap;
	float fade = .11*broad;
	vec3 col = paint.rgb;
	if (floorboards) {
		// Scuffed lacquer at the centre line of the entrance and hall.
		float traffic = (1.-smoothstep(.1,1.38,abs(pos.x)+.58*(broad-.5)))*(.43+.57*wear.b);
		rough = .38+.23*orm.g+.1*wear.g-.14*traffic;
		col = mix(col,accent.rgb,.18*traffic);
		col *= (.94+.13*id)*(.94+.13*broad);
	} else {
		// The lower lip sheds water. Exposed fibres and nail cups interrupt the paint.
		vec2 fix = vec2((fract(p.x/.61+.5)-.5)*.61,d-(vertical ? 0. : .029));
		float nail = (1.-smoothstep(.002,.004+px.x,length(fix)))*(1.-smoothstep(.002,.009,max(px.x,px.y)));
		float edge = vertical ? strip : lip;
		float bare = smoothstep(.29,.58,wear.r*(.51+.29*foot+.51*edge)*(1.-.74*broad));
		col = mix(col,accent.rgb,bare);
		float splash = foot*(.26+.50*(1.-wash)+.24*wear.r);
		if (woodland) {
			col *= mix(vec3(1.),vec3(.37,.42,.28),splash);
			col *= .97+.12*(wash-.5);
			if (study) {
				vec2 board = vec2(dot(world,horizontal),height);
				float drip = texture(wear_tex,board*vec2(.85,.075)).g;
				float flake = smoothstep(.48,.82,wear.r*.44+wear.g*.21+drip*.26+foot*.28+edge*.16);
				col = mix(col,accent.rgb*vec3(.82,.76,.65),flake*.74*condition);
				col *= 1.-smoothstep(.5,.87,drip)*(.18+.31*foot)*condition;
			}
		} else {
			col = mix(col,vec3(.36,.239,.148),splash*.24);
			fade += .068*smoothstep(.34,2.4,pos.y);
		}
		col = mix(col,col*.84+vec3(.113,.103,.081),fade);
		col *= (1.+(id-.5)*.23*show)*(1.-.56*nail);
		cavity = vertical ? .58*(1.-smoothstep(.001,.007+px.y,abs(abs(d)-.029))) : max(lip,.65*gap);
		if (vertical) {
			col *= 1.-.13*strip;
		}
		rough = .48+.32*orm.g+.16*bare+.12*splash+.08*(id-.5)-.19*nail;
	}
	// Projection basis follows the slopes of the actual bevels and laps.
	vec3 detail = u*fine.x + v*fine.y;
	NORMAL = normalize(to_view*(face+(detail-face*dot(face,detail))*(floorboards ? .45 : .68)));
	ALBEDO = gi_albedo(max(col*grain*(1.-.21*cavity*show),vec3(.002)),PROJECTION_MATRIX);
	ROUGHNESS = clamp(rough,.23,.96);
	if (cove_weather && !floorboards) {
		float wet = lh_cove_wet*(.42+.35*foot+.15*wash);
		ALBEDO *= 1.-wet*.22;
		ROUGHNESS = mix(ROUGHNESS,.42,wet*.72);
	}
	AO = orm.r*(1.-.27*cavity*show);
	AO_LIGHT_AFFECT = .32;
}
