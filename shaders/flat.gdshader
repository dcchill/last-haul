// Plain-colour surfaces (painted marks, puddles, stains, lamps): the StandardMaterial3D
// look, plus the PSX vertex snap of the surfaces they lie on.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/psx.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness_v : hint_range(0.0, 1.0) = 0.9;
uniform float metallic_v : hint_range(0.0, 1.0) = 0.0;
uniform float specular_v : hint_range(0.0, 1.0) = 0.3;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
// False on architecture, which must not wobble (Mats.still).
uniform bool snap = true;

void vertex() {
	if (!IN_SHADOW_PASS) {
		if (snap) {
			VERTEX = psx_snap(VERTEX, MODELVIEW_MATRIX, PROJECTION_MATRIX, vec2(8.0, 25.0), 0.012);
		} else if (PROJECTION_MATRIX[3][3] == 0.0) {
			// No wobble, but still drawn over the paving: many marks lie just below its top.
			vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
			p.xyz *= 1.0 - 0.012 * (1.0 - smoothstep(8.0, 25.0, -p.z));
			VERTEX = (inverse(MODELVIEW_MATRIX) * p).xyz;
		}
	}
}

void fragment() {
	ALBEDO = gi_albedo(albedo.rgb, PROJECTION_MATRIX);
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
	SPECULAR = specular_v;
	EMISSION = emission * emission_energy;
}
