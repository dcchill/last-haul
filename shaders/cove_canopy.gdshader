shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/regional_clouds.gdshaderinc"
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap;
uniform sampler2D bearing_normals : filter_linear_mipmap;
uniform float rain;
uniform bool leaves;
uniform bool horizon;
varying vec3 world;
varying vec3 tint;
varying float shade;
varying vec3 tuft_normal;
varying vec2 next_view;
varying float view_weight;

void vertex() {
	vec3 eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	fade_shown = fade_amount(MODEL_MATRIX,eye,PROJECTION_MATRIX,IN_SHADOW_PASS);
	float age = .5+.5*sin(dot(base.xz,vec2(1.37,.56))+sin(base.x*.19)*1.72);
	tint = mix(vec3(.66,.88,.79),vec3(1.48,1.26,.84),age);
	if (horizon) {
		// Project the camera's right vector onto the actual scaled trunk
		// axes. Use that bearing of the same tree, including its lean.
		vec3 side = normalize(cross(vec3(0.,1.,0.),eye-base));
		vec2 angle = vec2(dot(side,MODEL_MATRIX[0].xyz),-dot(side,MODEL_MATRIX[2].xyz));
		float bearing = mod(atan(angle.y,angle.x)*4./PI,8.);
		float index = floor(bearing);
		float adjacent = mod(index+1.,8.);
		view_weight = smoothstep(.31,.69,fract(bearing));
		vec3 local = vec3(angle.x,0.,-angle.y);
		vec3 scale = vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),1.,
			dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
		VERTEX = local/scale*length(angle)*VERTEX.x + vec3(0.,VERTEX.y,0.);
		vec2 sample_uv = clamp(UV,vec2(.002),vec2(.998));
		next_view = (sample_uv+vec2(mod(adjacent,4.),floor(adjacent/4.)))/vec2(4.,2.);
		UV = (sample_uv+vec2(mod(index,4.),floor(index/4.)))/vec2(4.,2.);
		tuft_normal = side;
	}
	float growth = smoothstep(0.,10.,VERTEX.y);
	shade = mix(.56,1.09,growth);
	if (!horizon) {
		float wave = sin(dot(base.xz,vec2(.31,.5))+TIME*1.23);
		float ripple = sin(dot(VERTEX,vec3(2.31,.73,.32))+TIME*2.34+base.z);
		// Bend the middle row and keep each cutout anchored at its base.
		float flex = 1.-abs(fract(UV.y*2.)*2.-1.);
		VERTEX.x += growth*(wave*.036+(leaves ? ripple*flex*.019 : 0.))*lh_air.w;
		tuft_normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	}
	VERTEX = fade_collapse(VERTEX,fade_shown);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	if (fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 texel = texture(pigment,UV);
	if (horizon) {
		// Premultiply before combining adjacent views to avoid dark fringes.
		vec4 other = texture(pigment,next_view);
		float alpha = mix(texel.a,other.a,view_weight);
		vec3 a = texture(bearing_normals,UV).rgb*2.-1.;
		vec3 b = texture(bearing_normals,next_view).rgb*2.-1.;
		vec3 basis = mix(a*texel.a,b*other.a,view_weight);
		vec3 up = vec3(0.,1.,0.);
		vec3 n = tuft_normal*basis.x+up*basis.y+cross(tuft_normal,up)*basis.z;
		NORMAL = normalize(mat3(VIEW_MATRIX)*(n+up*.002));
		texel = vec4(mix(texel.rgb*texel.a,other.rgb*other.a,view_weight)/max(.001,alpha),alpha);
	}
	ALPHA = texel.a;
	// Preserve subpixel petioles through the crown mips without
	// thickening the outer edges of every leaf in the atlas.
	vec2 twig_uv = fract(UV*2.);
	float stem = (1.-smoothstep(.09,.28,abs(twig_uv.x-.5)))*smoothstep(.25,.78,twig_uv.y);
	ALPHA_SCISSOR_THRESHOLD = horizon ? .42 : mix(.31,.074,stem);
	vec3 color = texel.rgb;
	if (horizon) {
		color *= tint*mix(.49,.78,shade);
		BACKLIGHT = color*.24;
		ROUGHNESS = .92;
	} else {
		vec3 packed = texture(arm,UV).rgb;
		AO = packed.r;
		ROUGHNESS = clamp(packed.g-.23*rain,.34,.99);
		NORMAL_MAP = texture(relief,UV).rgb;
		NORMAL_MAP_DEPTH = leaves ? .24 : .95;
		if (leaves) {
			NORMAL = normalize(mat3(VIEW_MATRIX)*tuft_normal);
			color *= shade*tint;
			ROUGHNESS = max(ROUGHNESS,.76-rain*.13);
			BACKLIGHT = color*.32;
		}
	}
	ALBEDO = color*(1.-.21*rain)*cloud_shadow(world);
	SPECULAR = (leaves || horizon) ? .015 : .16;
}
