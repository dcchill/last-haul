shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 pigment : source_color;
void fragment() {
	vec3 base = texture(atlas,UV).rgb;
	float warm = smoothstep(.022,.09,base.r-base.g)*smoothstep(.01,.04,base.g-base.b);
	float line = sin(UV.x*215.0+sin(UV.y*51.0)*2.1+sin(UV.x*28.0+UV.y*18.0)*6.0);
	ALBEDO = pigment.rgb * (.45+base.r);
	ROUGHNESS = .61;
	ALPHA = warm*pigment.a*(.64+.36*smoothstep(.75,.99,line));
}
