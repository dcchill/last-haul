shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/regional_clouds.gdshaderinc"
#include "res://shaders/distance_fade.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap;
uniform float rain;
uniform bool live;
uniform bool mature;
uniform bool distant;
uniform bool swath;
uniform bool meadow;
varying vec3 tint;
varying vec3 world;
varying float shade;

void vertex() {
	fade_shown = fade_amount(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX,IN_SHADOW_PASS);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float vitality = sin(dot(origin.xz,vec2(1.39,.80)));
	float vigor = .5+.5*sin(dot(origin.xz,vec2(.06,.19))+vitality);
	tint = mix(vec3(1.08,.88,.68),vec3(.73,1.01,.91),vigor);
	if (swath) VERTEX *= vec3(1.45,1.21,1.45);
	if (distant) {
		// Choose a baked bearing per tree. Project its width horizontally
		// toward the main camera so no edge-on slice crosses the crown.
		float panel = mod(round(atan(VERTEX.z,VERTEX.x)*3./PI)+3.,3.);
		float selected = floor(fract(sin(dot(floor(origin.xz),vec2(.82,.037)))*97.22)*3.);
		float width = length(VERTEX.xz)*sign(UV.x*3.-panel-.5);
		vec3 facing = normalize(MAIN_CAM_INV_VIEW_MATRIX[3].xyz-origin);
		vec3 side = normalize(cross(vec3(0.,1.,0.),facing));
		VERTEX = vec3(dot(side,normalize(MODEL_MATRIX[0].xyz))*width,VERTEX.y,
			dot(side,normalize(MODEL_MATRIX[2].xyz))*width)*float(abs(panel-selected)<.5);
	}
	float growth = smoothstep(0.,mature ? 9. : .44,VERTEX.y);
	shade = mix(mature ? .59 : .47,1.,smoothstep(0.,.68,growth));
	if (live) {
		float wave = sin(dot(origin.xz,vec2(.44,.21))+TIME*1.47)+.38*sin(TIME*2.7+origin.z);
		VERTEX.x += growth*wave*lh_air.w*(mature ? .024 : .011);
	}
	VERTEX = fade_collapse(fade_shape(VERTEX,fade_shown),fade_shown);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	if (fade_hides(FRAGCOORD.xy,fade_shown)) discard;
	vec4 base = texture(pigment,UV);
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = distant ? .28 : (mature ? .21 : .18);
	vec3 color = base.rgb * (1.-.23*rain);
	if (distant) {
		color *= tint*1.12;
		NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(.04,1.,.03));
		ROUGHNESS = .92;
	} else {
		vec3 packed = texture(arm,UV).rgb;
		AO = packed.r;
		ROUGHNESS = clamp(packed.g - rain*.24,.26,.99);
		NORMAL_MAP = texture(relief,UV).rgb;
		NORMAL_MAP_DEPTH = live ? .47 : .89;
		if (live) {
			color *= shade*tint;
			if (meadow) {
				color *= mix(vec3(2.06,1.73,1.41),vec3(1.46,1.43,1.26),shade);
				NORMAL_MAP_DEPTH = .18;
				NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(.07,1.,.08));
			} else if (!mature) NORMAL = normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.),.72));
			BACKLIGHT = color*.52;
		}
	}
	ALBEDO = color*cloud_shadow(world);
	SPECULAR = .19;
}
