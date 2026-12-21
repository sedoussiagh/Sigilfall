// Two light bands and a rim (docs/05 section 5). COLOR = color painted on the model x color of
// the copy (MultiMesh). Alpha of COLOR below 1 = the part glows.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float glow_energy = 0.0;
uniform float rim_strength = 0.35;
// Grass bends with the wind: 0 = rigid.
uniform float sway = 0.0;
// Where the heroes stand (xz, y unused): the grass bends away from them. Only with sway.
uniform vec3 pushers[2];
// All the materials of one mesh share these numbered places: the same name must keep the same one everywhere.
#ifdef FADES
instance uniform float fade : hint_range(0.0, 1.0), instance_index(0) = 1.0;
#endif
instance uniform float flash : hint_range(0.0, 1.0), instance_index(1) = 0.0;
// Color of the blow: the hero takes it on, its shading stays so its shape still reads.
instance uniform vec4 flash_tint : source_color, instance_index(2) = vec4(1.0);
// Color of the rim, alpha = how much of it: the heroes take their team's, so they stand out from the scenery.
instance uniform vec4 rim_tint : source_color, instance_index(3) = vec4(0.0);
// Light sent back by the floor (on what faces down or sideways) and by the sky (on what faces up), linear.
// Only the heroes take it (WorldMap.bounce): on the floor it would light the chasms.
instance uniform vec3 bounce_ground : instance_index(4) = vec3(0.0);
instance uniform vec3 bounce_sky : instance_index(5) = vec3(0.0);

const float BAYER[16] = { 0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34 };

void vertex() {
	if (sway > 0.0) {
		vec3 base = MODEL_MATRIX[3].xyz;
		float height = max(0.0, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y);
		VERTEX.x += sin(TIME * 1.7 + base.x * 1.3 + base.z) * sway * height;
		vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 push = vec3(0.0);
		for (int i = 0; i < 2; i++) {
			vec2 away = world.xz - pushers[i].xz;
			float near = 1.0 - smoothstep(0.15, 0.75, length(away));
			push += vec3(normalize(away + vec2(0.0001)).x, -0.5, normalize(away + vec2(0.0001)).y) * near * height * 0.45;
		}
		VERTEX += inverse(mat3(MODEL_MATRIX)) * push;
	}
}

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
#ifdef FADES
	// See-through: one pixel in two is kept, and the faces seen from the side stay whole, so the shape still shows.
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	float keep = fade < 1.0 ? max(fade, smoothstep(0.55, 0.8, edge)) : 1.0;
	if (keep < BAYER[cell.y * 4 + cell.x]) {
		discard;
	}
#endif
	ALBEDO = mix(albedo.rgb * COLOR.rgb, flash_tint.rgb, flash * 0.6);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float rim = smoothstep(0.62, 0.72, edge);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 bounce = bounce_ground * smoothstep(0.5, -0.6, up.y) + bounce_sky * smoothstep(0.3, 1.0, up.y);
	vec3 rim_light = mix(ALBEDO * rim_strength, rim_tint.rgb * 0.6, rim_tint.a);
	EMISSION = ALBEDO * bounce + glow.rgb * glow_energy + rim_light * rim + ALBEDO * (1.0 - COLOR.a) * 0.9 + flash_tint.rgb * flash * 0.3;
#ifdef FADES
	// A pale, cold light on what is see-through: it reads as "something is here", the hero behind stays readable.
	float ghost = (1.0 - fade) * 1.6;
	ALBEDO = mix(ALBEDO, vec3(0.75, 0.88, 1.0), 0.15 * clamp(ghost, 0.0, 1.0));
	EMISSION += vec3(0.12, 0.17, 0.22) * clamp(ghost, 0.0, 1.0) * (0.3 + 0.7 * edge);
#endif
}

void light() {
	float facing = smoothstep(0.02, 0.08, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += facing * smoothstep(0.35, 0.6, ATTENUATION) * LIGHT_COLOR / PI;
}
