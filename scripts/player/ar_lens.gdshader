shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// The direct display replaces only SightGlass. A paired display is drawn
// instead on the existing circular exit pupil. No world material is changed.
uniform sampler2D scope_tex : filter_linear;
uniform sampler2D legends : filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool dot_active = false;
uniform bool magnified = false;
uniform vec3 aim_view = vec3(0.,0.,-1.);
uniform vec2 eye_offset;
uniform float half_angle_tan;
uniform vec4 tint : source_color;
uniform float gain;
uniform float charge;
uniform float health;
uniform bool labels;
uniform bool spectre;
uniform float boot;
uniform int mode;
uniform int reticle;
uniform int count;
uniform vec4 contacts[3]; // centre and extent in the observing camera
uniform vec4 probe[3]; // main viewport depth sample, eye distance, label row

float word(vec2 p, int row) {
	if (abs(p.y) > 4.5 || abs(p.x) > 31.) return 0.;
	return texture(legends, (p + vec2(32.,float(row)*10.+4.5)) / vec2(64.,100.)).r;
}

float stroke(float d) {
	return 1. - smoothstep(.2,1.35,abs(d));
}

float reticle_ink(vec2 p) {
	float d = length(p);
	float dot_ink = 1. - smoothstep(.8,2.1,d);
	if (reticle == 1) return dot_ink;
	if (reticle == 2) {
		return max(dot_ink, stroke(p.y-abs(p.x)*.85-3.) * (1.-smoothstep(6.,7.,abs(p.x))));
	}
	float ring = abs(d-8.);
	float ticks = max(min(abs(p.x), abs(p.y)),ring-2.5);
	return max(dot_ink,.78*stroke(min(ring,ticks)));
}

// A return has no pose or limb coordinates. Quantise it into interrupted bands.
float return_ink(vec2 p) {
	vec2 q = floor(p * vec2(8.,12.)+.5) / vec2(8.,12.);
	float width = .32 + .38 * smoothstep(-.78,-.43,q.y) - .26 * smoothstep(-.35,.35,q.y);
	float body = max(abs(q.x)-width,abs(q.y+.12)-.5);
	float base = max(abs(abs(q.x)-.29)-.19,abs(q.y-.59)-.38);
	float head = length((q+vec2(0.,.78))*vec2(1.,1.7))-.36;
	return (1.-step(.0,min(base,min(body,head)))) * (.08+.41*step(.43,fract(p.y*9.-TIME*.78)));
}

void fragment() {
	vec2 pupil = (UV-.5)*2.;
	float r = length(pupil);
	vec3 picture = vec3(.033,.105,.105);
	float alpha = .048;
	float transmission = 1.;
	if (magnified) {
		if (r > .94) discard;
		picture = texture(scope_tex,UV).rgb;
		alpha = 1.;
		transmission = (1.-smoothstep(.81,.94,r))*(1.-smoothstep(.78,1.04,length(pupil+eye_offset)));
	}
	vec2 screen = magnified ? UV : SCREEN_UV;
	// Coordinates in projected pixels, independent of scope texture size.
	vec2 scale = 1. / max(fwidth(screen),vec2(.00001));
	vec2 angular = VERTEX.xy/max(.0001,-VERTEX.z) - aim_view.xy/max(.0001,-aim_view.z);
	vec2 aim_delta = magnified ? (UV-.5)*scale : angular/max(fwidth(angular),vec2(.00001));
	vec2 plate = pupil * vec2(magnified ? 99. : 89.,magnified ? 99. : 61.);
	vec2 units = max(fwidth(plate),vec2(.0001));
	float ink = 0.;
	float amber = 0.;
	if (dot_active && (health >= .25 || fract(TIME*2.4) > .12)) {
		if (boot > 0.) {
			ink = word(plate/1.35,spectre ? 6 : 5);
			ink = max(ink, stroke(plate.y-11.)*step(abs(plate.x),max(0.,1.-boot*1.6)*29.));
		} else {
			ink = reticle_ink(aim_delta);
			vec2 status = plate - vec2(0.,magnified ? 62. : 39.);
			float battery = stroke(max(abs(status.x-23.)-9.,abs(status.y)-4.));
			battery = max(battery,step(abs(status.y),2.)*step(16.,status.x)*step(status.x,16.+14.*charge));
			battery = max(battery,step(length(status-vec2(34.,0.)),1.55));
			if (charge <= .10) amber = battery*(.77+.23*sin(TIME*6.));
			else ink = max(ink,battery*.76);
			float tag = word(status+vec2(19.,0.),mode == 0 ? 9 : 5+mode+1);
			if (mode == 2) amber = max(amber,tag);
			else ink = max(ink,.74*tag);
			vec2 previous = vec2(1000.);
			for (int i=0; i<count; i++) {
				vec4 test = probe[i];
				float z = texture(scene_depth,test.xy).r;
				#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
				z = z*2.-1.;
				#endif
				vec4 v = INV_PROJECTION_MATRIX * vec4(0.,0.,z,1.);
				// Opaque leaves and dressing can hide a physics-visible torso.
				if (-v.z / max(v.w,.00001) < test.z-.55) continue;
				vec2 delta = (screen-contacts[i].xy)*scale;
				int row = int(test.w);
				// Reserve room for the status strip and a full word on the
				// narrowest window. Scan has no true target dimensions.
				vec2 limit = row == 4 ? vec2(18.,29.) : vec2(40.,32.);
				if (magnified) limit *= 1.45;
				vec2 extent = clamp(contacts[i].zw*scale*.55,vec2(7.,10.),limit/units);
				if (abs(status.x) < 38. && abs(status.y) < 7.) continue;
				vec2 edge = extent - abs(delta);
				float corners = stroke(min(edge.x,edge.y))*(1.-smoothstep(4.,6.,max(edge.x,edge.y)));
				float text = 0.;
				if (labels) {
					vec2 centre = plate - delta*units;
					float half_width = row == 4 ? 36. : 29.;
					float bound = (magnified ? 66. : 75.) - half_width;
					vec2 pos = vec2(clamp(centre.x,-bound,bound),centre.y-extent.y*units.y-8.);
					float high = magnified ? -48. : -42.;
					if (pos.y < high && centre.y < -12.) pos.y = centre.y+extent.y*units.y+8.;
					pos.y = clamp(pos.y,high,magnified ? 49. : 26.);
					if (abs(pos.y)<12. && abs(pos.x)<half_width+10.) pos.y = -15.;
					if (abs(previous.y-pos.y)>10. || abs(previous.x-pos.x)>2.*half_width) {
						text = word((plate-pos)/1.12,row);
						previous = pos;
					}
				}
				if (row == 4) amber = max(amber,max(text,return_ink(delta/extent)));
				else ink = max(ink,.77*max(corners,text));
			}
		}
	}
	float weight = max(ink,amber);
	vec3 light = (amber > ink ? vec3(1.,.40,.051) : tint.rgb)*gain*3.4;
	// Attenuate the transmitted image only at the strokes. Keep the rest
	// of the glass clear even against bright snow and backlit fog.
	float rim = smoothstep(.04,.55,fwidth(weight))*.69;
	float opacity = mix(alpha,1.,rim);
	vec3 base = mix(picture,vec3(.004,.009,.011),rim);
	ALBEDO = mix(base,light,weight)*transmission;
	ALPHA = mix(opacity,1.,weight);
}
