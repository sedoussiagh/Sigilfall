shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Toon flames: three flat colors, the tips sway and stretch.

uniform vec3 core : source_color = vec3(1.0, 0.93, 0.5);
uniform vec3 body : source_color = vec3(1.0, 0.56, 0.12);
uniform vec3 tip : source_color = vec3(0.88, 0.2, 0.08);

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * 7.0 + floor(place.x * 3.0) * 1.7 + floor(place.z * 3.0) * 2.3;
	VERTEX.x += sin(beat) * 0.07 * UV.y;
	VERTEX.z += cos(beat * 0.8) * 0.06 * UV.y;
	VERTEX.y *= 1.0 + 0.18 * sin(beat * 1.3) * UV.y;
}

void fragment() {
	ALBEDO = UV.y < 0.28 ? core : (UV.y < 0.6 ? body : tip);
}
