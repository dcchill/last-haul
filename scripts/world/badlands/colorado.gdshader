shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D ripple : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
void vertex() {
	p=VERTEX.xz;
}
void fragment() {
	vec2 drift=vec2(.072,-.058)*TIME;
	vec2 a=texture(ripple,p*vec2(.14,.31)+drift).rg-.5;
	vec2 b=texture(ripple,vec2(.057*(p.x+p.y),.044*(p.y-p.x))+drift*.39).rg-.5;
	vec2 curl=texture(ripple,p*.013+drift*.095).rg-.5;
	float fade=1.-smoothstep(.16,1.45,length(fwidth(p)));
	float r=sin(.37*p.x+3.13*p.y+TIME+a.y*2.+35.*curl.y)*fade;
	float g=sin(1.04*p.y-.82*p.x+TIME*1.1+b.x*3.+27.*curl.x)*fade;
	vec2 swell = vec2(r+g, g-r) * .016+curl*.31;
	float depth=smoothstep(-.25,2.7,UV.x);
	vec3 silt=mix(vec3(.207,.125,.068),vec3(.116,.08,.044),depth);
	ALBEDO=silt*(1.+.42*b.x+.024*g+.54*curl.y);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(a.x+b.x+swell.x,1.23,a.y+b.y+swell.y)),0.)).xyz);
	ROUGHNESS=mix(.42,.22,depth);
	SPECULAR=.235;
}
