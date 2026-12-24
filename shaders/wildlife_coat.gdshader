shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D coat : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nap : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;
uniform float patch;
uniform float phase;
uniform float wet;
uniform bool apex;
uniform vec3 shoulder;
uniform float tone;
varying vec3 bind_pos;

float grain(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec4 a = vec4(0., 1., 57., 58.) + dot(cell, vec3(1.,57.,113.));
	vec4 v = mix(fract(sin(a)*43758.5453), fract(sin(a+113.)*43758.5453), f.z);
	return mix(mix(v.x,v.y,f.x),mix(v.z,v.w,f.x),f.y);
}

void vertex() {
	bind_pos = (COLOR.rgb - vec3(.5,0.,.5)) / vec3(.65,.5,.42);
}

void fragment() {
	vec3 fur = texture(coat, UV).rgb * tone;
	float gloss = texture(finish, UV).g;
	vec3 p = bind_pos;
	float loss = 0.;
	if (patch > .0) {
		// Bare shoulder and a narrower break in the far haunch. Keep the
		// edges in bind space so the pattern deforms with the skin.
		vec3 d = p - shoulder;
		d.x *= phase > .5 ? 1. : -1.;
		float a = length((d - vec3(.14, .04, .0)) * vec3(2.8, 3.9, 3.));
		float b = length((d + vec3(.15, .01, .48)) * vec3(3.8, 5.7, 4.2));
		float rim = min(a,b+.19) + grain(p*16.+phase)*.43 + grain(p*51.)*.20;
		if (apex) {
			// One diagonal scar down the left edge of the ruff.
			float slash = length(vec2(d.y + d.z*.74 - .26, d.z*.19));
			rim = min(rim,slash*13.+.15 + smoothstep(-.10,.06,p.x));
		}
		loss = 1. - smoothstep(.15+patch*.64,.36+patch*.65,rim);
		float fringe = 1.-smoothstep(.37+patch*.65,.47+patch*.68,rim);
		fur = mix(fur, mix(fur*.45,vec3(.23,.18,.139),.35), fringe);
		vec3 hide = mix(vec3(.075,.033,.023),vec3(.28,.152,.105),grain(p*36.));
		fur = mix(fur, hide*(.5+gloss*.55), loss*.86);
	}
	ALBEDO = fur * (1.-.22*wet);
	ROUGHNESS = clamp(mix(gloss,.62,loss)-wet*.16,.39,.95);
	NORMAL_MAP = texture(nap, UV).xyz;
	NORMAL_MAP_DEPTH = .78 - .39*loss;
	SPECULAR = .28;
}
