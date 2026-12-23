shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap;
uniform sampler2D bearing_normals : filter_linear_mipmap;
uniform bool horizon;
uniform bool leaves;
uniform bool mantle;
uniform float snow_load = .42;
varying vec3 branch;
varying vec3 side;
varying vec2 next_view;
varying float bearing_blend;
varying float collected;
varying float height;

void vertex() {
	vec3 eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	fade_shown = fade_amount(MODEL_MATRIX,eye,PROJECTION_MATRIX,IN_SHADOW_PASS);
	height = VERTEX.y;
	collected = clamp(snow_load+.14*sin(dot(base.xz,vec2(.113,-.137)))+.05*cos(base.z*1.17),.12,.95);
	if (horizon) {
		// Match the eight orthographic views of this exact stem and its
		// loaded branches to the surveyed instance yaw and scale.
		side = normalize(cross(vec3(0.,1.,0.),eye-base));
		vec2 local = vec2(dot(side,MODEL_MATRIX[0].xyz),-dot(side,MODEL_MATRIX[2].xyz));
		float bearing = mod(atan(local.y,local.x)*4./PI,8.);
		float index = floor(bearing);
		float adjacent = mod(index+1.,8.);
		bearing_blend = smoothstep(.24,.76,fract(bearing));
		VERTEX = vec3(local.x,0.,-local.y)*VERTEX.x/length(local)+vec3(0.,VERTEX.y,0.);
		vec2 frame = clamp(UV,vec2(.003),vec2(.997));
		next_view = (frame+vec2(mod(adjacent,4.),floor(adjacent/4.)))/vec2(4.,2.);
		UV = (frame+vec2(mod(index,4.),floor(index/4.)))/vec2(4.,2.);
	} else {
		float wind = sin(dot(base.xz,vec2(.29,.6))+TIME*1.28)*.047;
		float tip = sin(dot(VERTEX,vec3(1.31,.73,.32))+TIME*2.34+base.z)*.016;
		VERTEX.x += smoothstep(0.,11.,height)*(wind+(leaves ? tip : 0.));
		branch = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	}
	VERTEX = fade_collapse(VERTEX,fade_shown);
}

void fragment() {
	if (fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 texel = texture(pigment,UV);
	vec3 n = branch;
	if (horizon) {
		vec4 other = texture(pigment,next_view);
		float alpha = mix(texel.a,other.a,bearing_blend);
		vec3 a = texture(bearing_normals,UV).rgb*2.-1.;
		vec3 b = texture(bearing_normals,next_view).rgb*2.-1.;
		vec3 basis = mix(a*texel.a,b*other.a,bearing_blend);
		vec3 up = vec3(0.,1.,0.);
		n = normalize(side*basis.x+up*basis.y+cross(side,up)*basis.z+up*.001);
		texel = vec4(mix(texel.rgb*texel.a,other.rgb*other.a,bearing_blend)/max(alpha,.001),alpha);
		NORMAL = normalize(mat3(VIEW_MATRIX)*n);
	}
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = horizon ? .42 : .265;
	float root = smoothstep(-.2,3.2,height);
	float shade = .56+.44*root;
	vec3 color = texel.rgb;
	float gloss = .88;
	if (leaves || horizon) {
		float key = .42*n.y + .45*collected + color.g*.87 + .07*sin(height*3.8);
		float load = smoothstep(.48,.82,key);
		if (horizon) {
			load = max(load*.74,smoothstep(.11,.42,color.r));
		} else {
			vec3 channel = texture(arm,UV).rgb;
			AO = channel.r;
			gloss = max(.75,channel.g);
			NORMAL_MAP = texture(relief,UV).rgb;
			NORMAL_MAP_DEPTH = .18;
		}
		vec3 green = color * vec3(.46,.61,.70);
		color = mix(green,vec3(.57,.64,.71)*(.57+.43*max(0.,n.y)),load)*shade;
		BACKLIGHT = color*.15;
	} else {
		NORMAL_MAP = texture(relief,UV).rgb;
		NORMAL_MAP_DEPTH = mantle ? .29 : .92;
		if (mantle) {
			color *= mix(vec3(.36,.45,.56),vec3(.91,.96,1.),smoothstep(-.53,.61,n.y))*shade;
			gloss = .96;
		} else {
			color *= vec3(.59,.72,.87)*(.67+.33*root);
			color = mix(color,vec3(.39,.45,.55),smoothstep(.62,.95,n.y+collected*.18)*.72);
		}
	}
	ALBEDO = color;
	ROUGHNESS = gloss;
}
