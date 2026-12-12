shader_type spatial;
render_mode shadows_disabled;
// Flat water with slow bands of light.

uniform vec4 deep : source_color = vec4(0.1, 0.28, 0.31, 1.0);
uniform vec4 light_band : source_color = vec4(0.2, 0.45, 0.46, 1.0);
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz * 0.9;
	float wave = sin(p.x + 1.6 * sin(p.y * 0.8 + TIME * 0.4)) + sin(p.y * 1.3 - 1.4 * sin(p.x * 0.7 - TIME * 0.3));
	ALBEDO = mix(deep.rgb, light_band.rgb, smoothstep(1.45, 1.55, wave) * 0.6);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
