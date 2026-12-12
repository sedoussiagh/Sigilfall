shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Snow or ash falling over the board. Each flake has its own speed and loops on its own height.

uniform vec4 color : source_color = vec4(1.0);
uniform float height = 9.0;
uniform float speed = 0.5;

varying vec2 side;

void vertex() {
	side = sign(VERTEX.xz);
	float id = float(INSTANCE_ID);
	float own = fract(sin(id * 12.9898) * 43758.5453);
	float time = TIME * speed * (0.7 + 0.6 * own);
	vec3 at = vec3(sin(time * 1.1 + id) * 0.5, height * (1.0 - fract(own * 7.0 + time / height)), cos(time * 0.8 + id * 2.0) * 0.5);
	// Faces the camera, whatever its angle.
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.z) * (0.7 + 0.6 * own), 1.0)).xyz;
}

void fragment() {
	// Round, seen from near.
	if (dot(side, side) > 1.0) {
		discard;
	}
	ALBEDO = color.rgb;
}
