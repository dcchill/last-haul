// The tractor is stationary. Local coordinates follow the axle and hood
// stations in farm_tractor.py, even when baked into the building's prop batch.
shader_type spatial;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pitting : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D damage : filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color;
uniform bool tire;
uniform bool iron;
uniform bool casting;

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 p = local_pos;
	float x = abs(p.x);
	float rear = length(p.yz - vec2(0.764, -0.956));
	float front = length(p.yz - vec2(0.405, 1.130));
	vec2 uv = UV * (tire ? 1.95 : 1.1);
	vec3 patina = texture(damage, uv * 0.61).rgb;
	vec3 chips = texture(damage, uv * 2.11).rgb;
	vec3 surface = texture(orm, uv).rgb;
	vec3 normal_map = texture(relief, uv).rgb;
	vec3 col = tint.rgb * texture(paint, uv).rgb * 4.65;
	float roughness = surface.g;
	float metal = iron ? surface.b * 0.86 : 0.0;
	float low = 1.0 - smoothstep(0.10, 0.86, p.y);
	float mud;
	if (tire) {
		// A rubbed tread crest, chalky sidewall and soil caught at the
		// shoulder where the traction bar runs into the carcass.
		float shoulder = p.z < 0.0 ? rear / 0.783 : front / 0.447;
		float band = smoothstep(0.71, 0.93, shoulder);
		float contact = smoothstep(0.948, 0.995, shoulder);
		mud = (0.04 + 0.36 * band + 0.18 * low) * (1.0 - 0.64 * contact);
		mud *= 0.21 + 0.76 * patina.g + 0.65 * chips.g;
		roughness -= contact * 0.14;
	} else {
		// Enamel wears through first at the rolled skirt, rim beads and the
		// lip under the driver's elbow. Keep broad painted panels intact.
		float seam = 1.0 - smoothstep(0.009, 0.045, abs(p.y - 1.253 - 0.009 * p.z));
		float cowl = seam * smoothstep(0.26, 0.352, x);
		float fender = 1.0 - smoothstep(0.006, 0.041, abs(rear - 0.82));
		float bead = 1.0 - smoothstep(0.001, 0.026, min(abs(rear - 0.405), abs(front - 0.231)));
		float wheel = smoothstep(0.56, 0.69, x) * max(bead, fender);
		float exposed = max(cowl,wheel) + low * 0.55;
		float stress = exposed + (iron || casting ? 0.37 : 0.0);
		float weathered = smoothstep(0.62, 0.82, chips.r*0.45 + patina.r*0.47 + stress*0.50);
		float fade = smoothstep(1.22,1.66,p.y) * (0.18 + 0.55 * patina.b);
		col = mix(col,col * vec3(1.07,1.21,1.22) + vec3(0.016,0.009,0.004),fade);
		col = mix(col, texture(oxide, uv).rgb * 0.37, weathered);
		// Baked-on oil around the block and transmission. Keep the
		// sun-facing heat shield a dry, discoloured steel.
		float drive = (1.0 - smoothstep(0.41,0.52,x)) * (1.0 - smoothstep(1.06,1.23,p.y));
		float oil = drive * (iron || casting ? 1.0 : 0.0) * (0.3 + 0.5 * patina.g);
		col *= 1.0 - oil;
		metal *= 1.0 - weathered;
		roughness += fade*0.11 + patina.g*0.11 + (casting ? 0.09 : 0.0);
		roughness = mix(roughness - oil * 0.35, 0.92, weathered);
		normal_map = mix(normal_map, texture(pitting, uv).rgb, weathered);
		float shelf = max(local_normal.y,0.0) * smoothstep(0.45,0.83,x);
		mud = (low * 0.44 + wheel * 0.27 + shelf * 0.15) * (0.14 + patina.g + chips.g);
	}
	mud = clamp(mud,0.0,0.82);
	ALBEDO = mix(col, vec3(0.128,0.086,0.046), mud);
	METALLIC = metal * (1.0 - mud);
	ROUGHNESS = mix(min(roughness,0.94),0.91,mud);
	AO = surface.r;
	NORMAL_MAP = normal_map;
	NORMAL_MAP_DEPTH = tire ? 0.32 : 0.68;
}
