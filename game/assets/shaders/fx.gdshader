shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;
// Every effect of the spells, drawn without a texture. Works on particles and on single pieces.

// 0 halo, 1 puff of smoke, 2 flame, 3 streak, 4 star, 5 wave on the ground, 6 cut, 7 stain on the ground, 8 column of light
uniform int shape = 0;
// 0 = adds light, 1 = hides what is behind.
uniform float solid : hint_range(0.0, 1.0) = 0.0;
uniform float energy = 1.0;
// From 0 (born) to 1 (gone). Below 0: the age of the particle.
instance uniform float life = -1.0;
instance uniform vec4 tint : source_color = vec4(1.0);

varying float age;
varying float own;

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 corners = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(cell, vec2(1.0, 57.0))) * 43758.5453);
	return mix(mix(corners.x, corners.y, f.x), mix(corners.z, corners.w, f.x), f.y);
}

void vertex() {
	age = life < 0.0 ? clamp(INSTANCE_CUSTOM.y, 0.0, 1.0) : life;
	own = fract(sin(float(INSTANCE_ID) * 12.9898 + dot(NODE_POSITION_WORLD, vec3(3.1, 1.7, 5.3))) * 43758.5453);
	if (shape != 5 && shape != 7) {
		vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		if (shape == 3 || shape == 8) {
			// Lies along its own axis, and turns around it towards the camera.
			up = normalize(MODEL_MATRIX[1].xyz);
			right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
		} else if (shape == 2) {
			up = normalize(mix(up, vec3(0.0, 1.0, 0.0), 0.75));
		} else {
			float angle = shape == 6 ? MODEL_MATRIX[2].y : INSTANCE_CUSTOM.x;
			vec3 old = right;
			right = cos(angle) * right + sin(angle) * up;
			up = cos(angle) * up - sin(angle) * old;
		}
		vec3 at = MODEL_MATRIX[3].xyz + right * VERTEX.x * size.x + up * VERTEX.y * size.y;
		VERTEX = at;
		MODELVIEW_MATRIX = VIEW_MATRIX;
	}
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	// The colors of the particles come as they are on the screen.
	vec4 paint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a) * tint;
	vec3 color = paint.rgb;
	float alpha = 0.0;
	float r = length(p);
	if (shape == 0) {
		alpha = pow(max(0.0, 1.0 - r), 2.2) * (1.0 - age);
		color = mix(color, vec3(1.0), alpha * alpha * 0.5);
	} else if (shape == 1) {
		float n = noise(p * 1.9 + own * 17.0 + vec2(0.0, -age * 1.2 - TIME * 0.12));
		float body = 0.95 - r - n * 0.42 - age * age * 0.75;
		alpha = smoothstep(0.0, 0.07, body);
		color *= mix(0.68, 1.12, smoothstep(-0.45, 0.35, p.y * 0.8 + p.x * 0.35 + (n - 0.5) * 0.9));
	} else if (shape == 2) {
		float high = p.y * 0.5 + 0.5;
		vec2 q = vec2(p.x + sin(high * 5.0 - TIME * 9.0 + own * 9.0) * 0.2 * high, p.y * 0.9 + 0.22);
		q.x *= 1.0 + high * high * 2.6;
		float body = 0.92 - length(q) - noise(vec2(p.x * 2.4, p.y * 2.0 - TIME * 3.2) + own * 13.0) * 0.4 * high - age * age * 0.9;
		alpha = smoothstep(0.0, 0.04, body);
		vec3 heart = mix(color, vec3(1.0, 0.96, 0.72), 0.82);
		color = mix(color * vec3(0.8, 0.3, 0.25), mix(color, heart, step(0.55, body)), step(0.2, body));
	} else if (shape == 3) {
		alpha = smoothstep(0.0, 0.5, (1.0 - abs(p.x)) * (1.0 - p.y * p.y)) * (1.0 - age * age);
		color = mix(color, vec3(1.0), smoothstep(0.55, 1.0, 1.0 - abs(p.x)) * 0.7);
	} else if (shape == 4) {
		float rays = 0.05 / (abs(p.x * p.y) * 4.0 + 0.03) * max(0.0, 1.0 - r);
		alpha = clamp(rays, 0.0, 1.0) * (1.0 - age);
		color = mix(color, vec3(1.0), alpha * 0.7);
	} else if (shape == 5) {
		float n = noise(p * 5.0 + own * 9.0);
		float band = smoothstep(0.5 + age * 0.34, 0.95, r) * (1.0 - smoothstep(0.95, 1.0, r));
		alpha = band * smoothstep(0.0, 0.25, 1.0 - age - n * 0.45);
	} else if (shape == 6) {
		// Crescent swept from one end to the other.
		float angle = atan(p.x, p.y) / 2.2;
		float head = mix(-1.0, 1.5, min(age * 2.2, 1.0));
		float thin = cos(clamp(angle, -1.0, 1.0) * 1.5708);
		float band = smoothstep(0.96 - 0.4 * thin, 0.97, r) * (1.0 - smoothstep(0.97, 1.0, r));
		alpha = band * step(abs(angle), 1.0) * smoothstep(-1.4, 0.0, angle - head + 1.2 - age * 0.8) * step(angle, head) * (1.0 - smoothstep(0.55, 1.0, age));
		color = mix(color, vec3(1.0), smoothstep(0.82, 0.96, r) * 0.8);
	} else if (shape == 7) {
		float n = noise(p * 2.6 + own * 11.0) * 0.6 + noise(p * 7.0 + own * 5.0) * 0.4;
		alpha = smoothstep(0.0, 0.3, 0.9 - r - n * 0.5) * (1.0 - smoothstep(0.6, 1.0, age));
	} else {
		float high = p.y * 0.5 + 0.5;
		alpha = pow(1.0 - abs(p.x), 1.4) * pow(1.0 - high, 0.8) * (1.0 - age);
		color = mix(color, vec3(1.0), pow(1.0 - abs(p.x), 5.0) * 0.8);
	}
	alpha *= paint.a;
	if (alpha < 0.004) {
		discard;
	}
	ALBEDO = color * alpha * energy;
	ALPHA = min(alpha, 1.0) * solid;
}
