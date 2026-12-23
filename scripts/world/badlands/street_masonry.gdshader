// Local metre coordinates run continuously across cut openings, gables
// and coping returns. Supplied OpenGL normal maps use positive Y up.
shader_type spatial;
#include "res://shaders/psx.gdshaderinc"

uniform sampler2D diffuse_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 paint : source_color;
uniform bool render_coat;

varying vec3 local;
varying vec3 face;
varying flat vec2 seed;
varying mat3 to_view;

void vertex() {
	local = VERTEX;
	face = NORMAL;
	to_view = mat3(MODELVIEW_MATRIX);
	seed = fract(MODEL_MATRIX[3].xz*vec2(.317,.563));
}

void fragment() {
	bool cap = abs(face.y) > .69;
	vec3 right = abs(face.x) > abs(face.z) ? vec3(0.,0.,-sign(face.x)) : vec3(sign(face.z),0.,0.);
	if (cap) right = vec3(1.,0.,0.);
	vec3 up = cap ? vec3(0.,0.,-sign(face.y)) : vec3(0.,1.,0.);
	vec2 plane = vec2(dot(local,right),-dot(local,up));
	vec2 uv = plane / (render_coat ? 2.23 : 1.19) + seed;
	vec3 color = texture(diffuse_tex,uv).rgb;
	vec3 arm = texture(arm_tex,uv).rgb;
	vec2 bump = texture(normal_tex,uv).rg*2.-1.;
	vec3 stains = texture(wear_tex,plane*vec2(.167,.091)+seed).rgb;
	float runoff = texture(wear_tex,plane*vec2(.91,.081)+seed.yx).r;
	float foot = 1.-smoothstep(.22,1.13,local.y + .44*stains.b);
	if (render_coat) {
		// The aggregate shows through the lime and earth washes, especially
		// below the splash line. Keep large fissures from reading as tile.
		float grit = dot(color,vec3(.27,.59,.14));
		float ground = texture(diffuse_tex,plane.yx*vec2(-.33,.24)+seed).g;
		color = paint.rgb*clamp(.28+grit*4.8+ground*1.98,.36,1.42);
		bump *= .64;
	} else {
		// Retain the pale pointing and fired variation under patchy lime.
		color *= .93+paint.rgb*vec3(.81,1.82,2.14);
		color = mix(color,vec3(.33,.262,.193),.28*smoothstep(.52,.79,stains.g+foot*.22));
	}
	float dirt = clamp(.14*runoff + foot*(.38+.61*stains.r),0.,.82);
	color *= mix(vec3(1.),vec3(.49,.343,.255),dirt);
	color *= .866+.226*stains.b;
	vec3 relief = right*bump.x + up*bump.y;
	NORMAL = normalize(to_view*(face + relief - face*dot(face,relief)));
	ALBEDO = gi_albedo(color,PROJECTION_MATRIX);
	ROUGHNESS = clamp(.17+.79*arm.g+.13*dirt,.62,.98);
	AO = arm.r;
	AO_LIGHT_AFFECT = .31;
}
