// Richmond security leaf. UV projection and painted-metal calibration follow
// Last Haul shaders/pbr.gdshader. Contact wear uses hinge-relative coordinates.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/psx.gdshaderinc"

uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color;
uniform vec4 substrate : source_color;
uniform float repeats;
uniform float normal_depth;
uniform float roughness_add;
uniform float metallic_v;
uniform float specular_v;
uniform float dust;
uniform float grime;
uniform float value_mul;
uniform float desaturate;
uniform float substrate_roughness;
uniform float substrate_metallic;
uniform vec2 shift;
uniform bool plate;
uniform bool service;

varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

float contact(vec2 loc, vec2 center, vec2 reach) {
	return 1.0 - smoothstep(.1, 1.0, length((loc-center)/reach));
}

void fragment() {
	vec2 loc = local_point.xy;
	vec2 side = (local_point.z < 0.) ? vec2(.16,.67) : vec2(0.);
	vec2 uv = UV * repeats;
	vec3 base = texture(albedo_tex,uv).rgb;
	vec3 orm = texture(orm_tex,uv).rgb;
	vec3 paint = 2.0 * tint.rgb * base;
	paint = mix(paint, vec3(dot(paint, vec3(.2126,.7152,.0722))), desaturate) * value_mul;
	float rough = orm.g + roughness_add;
	float metal = metallic_v * orm.b;
	vec3 broad = texture(wear_tex, loc*.76 + shift + side).rgb;
	vec3 marks = texture(wear_tex, loc*2.05 + shift.yx + side).rgb;
	vec3 grain = texture(wear_tex, loc*vec2(.84,4.6) + shift + side).rgb;
	float hard = service ? 1.0 : .64;

	// Hand contact on both sides. Keys nick a narrow area below the bolt.
	float fingers = contact(loc,vec2(1.35,1.018),vec2(.214,.15));
	float key = contact(loc,vec2(1.394,1.217),vec2(.121,.133));
	float touch = max(fingers,key*.82);
	float rub = touch * (.43 + .42*marks.b + .26*broad.g);
	float seam = 1.0 - smoothstep(.0,.028,min(abs(1.535-loc.x),abs(loc.x-.005)));
	float heel = 1.0 - smoothstep(.1,.48,loc.y + (broad.b-.5)*.19);
	float grime_line = 1.0 - smoothstep(.0,.044,abs(loc.y-.317) + grain.b*.016);
	float stain = (1.0-smoothstep(.19,.87,broad.b*.68+marks.b*.32)) * grime;
	stain += (.26*heel + .33*grime_line + .24*seam + .50*rub) * hard;
	paint *= mix(vec3(1.),vec3(.30,.24,.18),min(stain,.85));
	rough = mix(rough,.84,clamp(stain*.67,0.,1.));
	rough -= .31*rub;
	float loss = 0.0;
	if (plate) {
		// Scuffed stainless at boot height. Keep the elevated lever clean.
		float boot = contact(loc,vec2(.86 + shift.x*.27,.155),vec2(.64,.188));
		float scratch = smoothstep(.20,.71,grain.r) * boot * hard;
		paint *= 1.0 - scratch*.49;
		rough += scratch*.37;
	} else {
		float scuff = max(marks.r,grain.r*.78);
		float width = fwidth(scuff);
		float area = min(1., seam*.6 + heel*.53 + touch*.95 + grime_line*.16);
		loss = hard * area * smoothstep(.16-width,.71+width,scuff);
		paint = mix(paint,substrate.rgb*(.52+.34*base.r),loss);
		rough = mix(rough,substrate_roughness,loss);
		metal = mix(metal,substrate_metallic,loss);
	}
	float settled = dust*smoothstep(.74,.98,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y);
	ALBEDO = gi_albedo(mix(paint,vec3(.19,.165,.13),settled)*COLOR.rgb,PROJECTION_MATRIX);
	ROUGHNESS = clamp(rough,.09,.95);
	METALLIC = clamp(metal,0.,1.);
	NORMAL_MAP = vec3(texture(normal_tex,uv).rg,1.);
	NORMAL_MAP_DEPTH = normal_depth*(1.-loss*.5);
	SPECULAR = specular_v;
	AO = orm.r;
	AO_LIGHT_AFFECT = .4;
}
