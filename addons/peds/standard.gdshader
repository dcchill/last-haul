shader_type spatial;
uniform sampler2D base_tex : source_color,hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D base_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D base_orm : hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D base_mix : hint_default_white,repeat_enable;
uniform sampler2D base_stain : source_color,repeat_enable;
uniform vec4 base_color : source_color;
uniform vec3 base_scale;
uniform float base_depth;
uniform float base_rough;
uniform float base_metal;
uniform bool base_colors;
uniform bool base_tri;
uniform bool base_detail;
uniform bool base_ao;
varying vec3 pos;
varying vec3 norm;

void vertex() {
	pos = VERTEX*base_scale;
	norm = NORMAL;
}
#define BASE_SAMPLE(tex) texture(tex,coord).rgb
void fragment() {
	vec3 b = abs(norm);
	b /= max(.001,b.x+b.y+b.z);
	// Shell panels are planar. Resolve the dominant projection once for all maps.
	vec2 coord = UV*base_scale.xy;
	if (base_tri) {
		coord = b.y>=max(b.x,b.z) ? pos.xz : vec2(b.x>b.z ? pos.z : pos.x,-pos.y);
	}
	ALBEDO = BASE_SAMPLE(base_tex)*base_color.rgb*(base_colors?COLOR.rgb:vec3(1.));
	if (base_detail) {
		ALBEDO *= mix(vec3(1.),BASE_SAMPLE(base_stain),BASE_SAMPLE(base_mix).r);
	}
	vec3 orm = BASE_SAMPLE(base_orm);
	ROUGHNESS = orm.g*base_rough;
	AO = base_ao ? orm.r : 1.;
	METALLIC = base_metal;
	if (base_depth>0.) {
		vec2 v = BASE_SAMPLE(base_normal).rg*2.-1.;
		vec3 delta = base_tri ? mat3(VIEW_MATRIX*MODEL_MATRIX)*(vec3(0.,v.y,v.x)*b.x+vec3(v.x,0.,-v.y)*b.y+vec3(v.x,v.y,0.)*b.z) : TANGENT*v.x+BINORMAL*v.y;
		NORMAL = normalize(NORMAL+delta*base_depth);
	}
}
