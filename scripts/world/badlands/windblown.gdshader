shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;

// A small group of leeward dust trails. Fade against the true ground depth
// so the base can pass over a rock face or through a fold in the gravel.
uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
global uniform float lh_sky_time;
uniform float opacity = .28;
uniform vec3 sunlight : source_color = vec3(.76,.58,.43);
varying float phase;
varying float strength;

float random_cell(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float dust(vec2 uv) {
	vec2 cell=floor(uv), t=fract(uv);
	t=t*t*(3.-2.*t);
	return mix(mix(random_cell(cell),random_cell(cell+vec2(1,0)),t.x),
		mix(random_cell(cell+vec2(0,1)),random_cell(cell+vec2(1,1)),t.x),t.y);
}

void vertex() {
	phase=fract(lh_sky_time*.057+INSTANCE_CUSTOM.r);
	float swell=sin(phase*PI);
	vec3 origin=MODEL_MATRIX[3].xyz+vec3(1.,.114,-.262)*(phase-.27)*33.;
	float d=distance(CAMERA_POSITION_WORLD,origin);
	strength=swell*smoothstep(1.2,8.,d)*(1.-smoothstep(218.,328.,d));
	vec3 local=VERTEX*vec3(1.+phase,1.+2.*phase,1.)*(.63+INSTANCE_CUSTOM.g*.71);
	MODELVIEW_MATRIX=mat4(1.);
	MODELVIEW_MATRIX[3]=VIEW_MATRIX*vec4(origin,1.);
	VERTEX=local;
}

void fragment() {
	vec2 uv=UV*vec2(4.27,1.58)+vec2(phase*-1.7,phase*.21);
	float n=dust(uv);
	n+=.54*dust(uv*2.26+n);
	n+=.3*dust(uv*4.79+n);
	float edge=max(0.,1.-length((UV-.5)*2.));
	float z=textureLod(depth_buffer,SCREEN_UV,0.).r;
	vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float fade=smoothstep(0.,1.74,VERTEX.z-scene.z/scene.w);
	ALBEDO=sunlight*(.73+.26*n);
	ALPHA=strength*opacity*fade*edge*smoothstep(.32,1.29,n);
}
