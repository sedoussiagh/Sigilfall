shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;
// Every effect of the spells, drawn without a texture. Works on particles and on single pieces.

// 0 halo, 1 puff of smoke, 2 flame, 3 streak, 4 star, 5 wave on the ground, 6 cut, 7 stain on the ground, 8 column of light,
// 9 sigil on the ground (circles, runes and a star that draw themselves, turn, flare and fade), 10 petal, 11 feather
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

// A line of width w around the value d, smooth on screen.
float line_at(float d, float w) {
	float soft = fwidth(d) * 1.2 + 0.002;
	return 1.0 - smoothstep(w - soft, w + soft, abs(d));
}

// Magic circle: drawn along its turn while age goes to 0.3, bright at 0.66 (the hit), gone at 1.
float sigil(vec2 p, float grown, float seed) {
	float r = length(p);
	float a = atan(p.y, p.x);
	float drawn = clamp(grown / 0.3, 0.0, 1.0);
	// Each part appears along the turn, starting at its own angle.
	float sweep = fract((a + 3.14159) / 6.28318 + seed);
	float shown = step(sweep, drawn);
	float spin = TIME * 0.35 + seed * 6.28;
	float rings = line_at(r - 0.95, 0.018) + line_at(r - 0.84, 0.008) + line_at(r - 0.42, 0.01) * 0.8;
	// Runes between the two outer circles: short bars and dots, a new pattern for each cell.
	float cells = 28.0;
	float u = (a + spin) / 6.28318 * cells;
	float cell = floor(u);
	float h = fract(sin(cell * 91.7 + seed * 37.0) * 43758.5);
	float h2 = fract(h * 13.1);
	float x = fract(u) - 0.5;
	float bar = line_at(x, 0.07) * line_at(r - 0.895, 0.02 + 0.02 * h2) * step(0.3, h);
	float dot_ = (1.0 - smoothstep(0.02, 0.035, length(vec2(x * 0.2, r - 0.895)))) * step(h, 0.3);
	// Two triangles that turn the other way: a star of six points.
	float star = 0.0;
	for (int k = 0; k < 6; k++) {
		float t = float(k) * 1.0472 - spin * 1.4;
		star += line_at(dot(p, vec2(cos(t), sin(t))) - 0.42, 0.008);
	}
	star *= step(r, 0.84);
	// Small marks at the six points.
	float points = 0.0;
	for (int k = 0; k < 6; k++) {
		float t = float(k) * 1.0472 + 0.5236 - spin * 1.4;
		points += 1.0 - smoothstep(0.03, 0.05, length(p - vec2(cos(t), sin(t)) * 0.84));
	}
	float glyphs = clamp(rings + bar + dot_ + star * 0.85 + points, 0.0, 1.0);
	return glyphs * shown;
}

void vertex() {
	age = life < 0.0 ? clamp(INSTANCE_CUSTOM.y, 0.0, 1.0) : life;
	own = fract(sin(float(INSTANCE_ID) * 12.9898 + dot(NODE_POSITION_WORLD, vec3(3.1, 1.7, 5.3))) * 43758.5453);
	if (shape != 5 && shape != 7 && shape != 9) {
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
		// Three bands, toon-like but soft: a deep red rim, the color, a warm yellow heart low in the flame
		// (a white one read as a hole).
		vec3 heart = mix(color, vec3(1.0, 0.78, 0.32), 0.75);
		float low = 1.0 - smoothstep(-0.2, 0.6, p.y);
		color = mix(color * vec3(0.75, 0.28, 0.22), color, smoothstep(0.12, 0.24, body));
		color = mix(color, heart, smoothstep(0.42, 0.6, body) * (0.55 + 0.45 * low));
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
	} else if (shape == 9) {
		float glyphs = sigil(p, age, own);
		// A haze inside, the flare when the spell goes, the fade at the end.
		float haze = (1.0 - smoothstep(0.2, 0.98, r)) * 0.22 * clamp(age / 0.3, 0.0, 1.0);
		float flare = exp(-pow((age - 0.66) * 9.0, 2.0));
		float fade = 1.0 - smoothstep(0.72, 1.0, age);
		alpha = (glyphs * (0.8 + flare * 1.2) + haze * step(r, 0.95)) * fade;
		color = mix(color, vec3(1.0), glyphs * (0.25 + flare * 0.6));
	} else if (shape >= 10) {
		// Turns over while it falls: seen from the edge, then flat again.
		float high = p.y * 0.5 + 0.5;
		float x = p.x / (0.3 + 0.7 * abs(cos(age * 9.0 + own * 6.28)));
		float wide = shape == 10 ? sin(pow(high, 0.65) * 3.14159) * 0.68 : pow(sin(clamp(high * 1.05, 0.0, 1.0) * 3.14159), 0.55) * 0.3;
		if (shape == 10) {
			// The notch at the tip.
			high += max(0.0, 0.14 - abs(x)) * 0.9 * step(0.8, high);
		}
		float edge = wide - abs(x);
		alpha = smoothstep(0.0, 0.06 + fwidth(x), edge) * step(high, 1.0) * (1.0 - smoothstep(0.75, 1.0, age));
		color = mix(color * 0.72, mix(color, vec3(1.0), 0.45), smoothstep(0.0, 0.9, high));
		if (shape == 11) {
			// The quill, and barbs on both sides.
			color *= 0.86 + 0.14 * step(0.45, fract((high - abs(x) * 1.4) * 7.0));
			color = mix(color, vec3(1.0), 1.0 - smoothstep(0.02, 0.06, abs(x)));
		}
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
