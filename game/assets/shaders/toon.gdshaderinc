// Two light bands and a rim (docs/05 section 5). COLOR = color painted on the model x color of
// the copy (MultiMesh). Alpha of COLOR below 1 = the part glows.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float glow_energy = 0.0;
uniform float rim_strength = 0.35;
// Grass bends with the wind: 0 = rigid.
uniform float sway = 0.0;
// All the materials of one mesh share these numbered places: the same name must keep the same one everywhere.
#ifdef FADES
instance uniform float fade : hint_range(0.0, 1.0), instance_index(0) = 1.0;
#endif
instance uniform float flash : hint_range(0.0, 1.0), instance_index(1) = 0.0;

const float BAYER[16] = { 0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34 };

void vertex() {
	if (sway > 0.0) {
		vec3 base = MODEL_MATRIX[3].xyz;
		float height = max(0.0, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y);
		VERTEX.x += sin(TIME * 1.7 + base.x * 1.3 + base.z) * sway * height;
	}
}

void fragment() {
#ifdef FADES
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if (fade < BAYER[cell.y * 4 + cell.x]) {
		discard;
	}
#endif
	ALBEDO = mix(albedo.rgb * COLOR.rgb, vec3(1.0), flash);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float rim = smoothstep(0.62, 0.72, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	EMISSION = glow.rgb * glow_energy + ALBEDO * rim * rim_strength + ALBEDO * (1.0 - COLOR.a) * 0.9 + vec3(flash * 0.6);
}

void light() {
	float facing = smoothstep(0.02, 0.08, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += facing * smoothstep(0.35, 0.6, ATTENUATION) * LIGHT_COLOR / PI;
}
