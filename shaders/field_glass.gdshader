shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
uniform sampler2D screen : source_color, filter_linear, repeat_disable;
uniform float gain = 1.;
uniform float sweep = -1.;
uniform float raster = 0.;
uniform float fault = 0.;
uniform bool detailed = false;
void fragment() {
	vec2 pos = UV;
	float band = exp(-abs(pos.y - sweep)*22.);
	float segment = floor(pos.y * 75.);
	float jitter = fract(sin(segment*42.113 + floor(TIME*16.))*4612.4)-0.5;
	// A transient line fault, less than a GUI pixel. No barrel warp on LCDs.
	pos.x += step(0.32,jitter)*fault*0.001;
	vec3 phosphor = texture(screen,pos).rgb;
	if (detailed) {
		phosphor += texture(screen,pos-vec2(0.0013,0.)).rgb * (0.018 + fault*0.08);
		phosphor += vec3(0.004,0.007,0.005)*pow(1.-pos.y,4.)*(1.-pos.x);
	}
	float edge = max(abs(pos.x - 0.5), abs(pos.y - 0.5));
	float lines = 0.5 + 0.5*cos(pos.y*400.*6.283185);
	ALBEDO = phosphor * gain * (1. - raster*lines - smoothstep(0.475,0.5,edge)*0.14 + band*0.4);
}
