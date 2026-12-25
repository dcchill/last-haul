shader_type canvas_item;
// Retain the inventory silhouette and seam contrast. The miniature shows
// the selected fabric family, with the exact pattern on the operator.
uniform vec3 dye : source_color;
uniform int pattern;
void fragment() {
	vec4 source = texture(TEXTURE,UV);
	float light = dot(source.rgb,vec3(.2126,.7152,.0722));
	float mottling = sin(UV.y*32.+sin(UV.x*68.)*2.) + cos(UV.x*27.+sin(UV.y*52.)*2.);
	float print_factor = pattern > 0 ? mix(.53,1.44,smoothstep(-.15,.22,mottling)) : 1.;
	COLOR = vec4(dye*clamp(light*1.86,.19,1.45)*print_factor,source.a);
}
