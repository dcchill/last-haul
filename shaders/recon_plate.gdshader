shader_type canvas_item;

// Local height keeps the caption shadow in place as the center crop changes.
uniform float height = 146.0;
varying float y;

void vertex() {
	y = VERTEX.y;
}

void fragment() {
	float shade = smoothstep(0.16, 0.88, y / max(height, 1.0));
	COLOR.rgb *= 1.0 - 0.8 * shade;
}
