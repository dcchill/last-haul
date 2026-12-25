shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/distance_fade.gdshaderinc"
#include "res://shaders/regional_clouds.gdshaderinc"
// The overhead bake is the same tree that supplies the ground-level
// model and the eight horizontal bearings. The band is flight-only.
uniform sampler2D crown : source_color, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying flat float tint;
void vertex() {
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 delta=eye-base;
	float range=length(delta);
	float elevation=delta.y/max(range,1.);
	fade_shown=smoothstep(105.,165.,delta.y)*smoothstep(.30,.52,elevation)
		*(1.-smoothstep(1080.,1380.,range));
	tint=.85+.23*fract(sin(dot(base.xz,vec2(.321,.179)))*6431.21);
	VERTEX=fade_collapse(VERTEX,fade_shown);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	if (fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 leaf=texture(crown,UV);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.40;
	ALBEDO=leaf.rgb*tint*.63*cloud_shadow(world);
	ROUGHNESS=.93;
	SPECULAR=.02;
	BACKLIGHT=leaf.rgb*.15;
}
