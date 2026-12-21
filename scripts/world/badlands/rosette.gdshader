shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform bool pad;
uniform float reach;
uniform sampler2D fibres : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying float shade;
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	float d=distance(origin,CAMERA_POSITION_WORLD);
	shade=fract(dot(origin.xz,vec2(.047,.183)));
	if (!pad) {
		float gust=sin(TIME*2.1+origin.x*.47+origin.z*.236)+.31*sin(TIME*4.7+origin.z);
		VERTEX.x+=gust*.045*VERTEX.y*VERTEX.y;
	}
	VERTEX*=1.-smoothstep(.71*reach,reach,d);
}
void fragment(){
	vec3 tone=mix(vec3(.77,.81,.74),vec3(1.33,1.13,1.19),shade)*COLOR.rgb;
	float grain=texture(fibres,UV*vec2(.11,.34)).r;
	tone*=clamp(.81+.77*grain,.77,1.32);
	if(pad){
		vec2 row=UV*vec2(6.,9.);
		row.x+=mod(floor(row.y),2.)*.5;
		float areole=length(fract(row)-.5);
		float visible=1.-smoothstep(.11,.59,length(fwidth(row)));
		tone=mix(tone,vec3(.55,.38,.19),visible*(1.-smoothstep(.041,.081,areole)));
	} else {
		tone*=.91+.24*smoothstep(.41,.49,abs(UV.x-.5));
		BACKLIGHT=tone*.28;
	}
	ALBEDO=tone;
	ROUGHNESS=clamp(.81-.19*grain,.57,.89);
	SPECULAR=.22;
}
