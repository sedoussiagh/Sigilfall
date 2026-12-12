shader_type spatial;
render_mode unshaded, shadows_disabled;
// Far rocks: flat faces under a sun that doesn't move. Lit once per corner, not per pixel (docs/17, M2-20).
// Same light as toon.gdshaderinc, without shadows.

uniform vec3 ambient = vec3(1.0);
uniform vec3 sun = vec3(0.0);
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
varying vec3 tone;

void vertex() {
	float facing = smoothstep(0.02, 0.08, dot(normalize(MODEL_NORMAL_MATRIX * NORMAL), to_sun));
	tone = COLOR.rgb * (ambient + sun * facing);
}

void fragment() {
	ALBEDO = tone;
}
