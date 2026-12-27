shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.10, 0.46, 0.90);
uniform vec3 horizon_color : source_color = vec3(0.68, 0.91, 0.99);
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_shade_color : source_color = vec3(0.72, 0.84, 0.96);
uniform vec3 sun_dir = vec3(-0.42, 0.62, -0.64);
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.2, 0.85) = 0.46;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.54;
	for (int i = 0; i < 5; i++) {
		v += a * noise2(p);
		p = p * 2.02 + vec2(13.2, 7.7);
		a *= 0.48;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, pow(h, 0.38));

	// Warm golden summer sun glow
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(dir, sdir), 0.0);
	col += vec3(1.0, 0.92, 0.72) * pow(sdot, 12.0) * (1.0 - night_amount) * 0.36;
	col += vec3(1.0, 0.99, 0.90) * smoothstep(0.996, 0.9992, sdot) * (1.0 - night_amount) * 1.1;

	// Towering sculpted Studio Ghibli summer cumulus clouds right above the horizon!
	if (dir.y > 0.005) {
		vec2 cuv = dir.xz / (dir.y + 0.14) * 0.85 + vec2(TIME * 0.008, TIME * 0.003);
		float n = fbm(cuv);
		float n_lit = fbm(cuv + vec2(0.18, 0.14));
		float band = smoothstep(0.01, 0.09, dir.y) * (1.0 - smoothstep(0.28, 0.68, dir.y) * 0.45);
		float cmask = smoothstep(cloud_cover - 0.06, cloud_cover + 0.07, n) * band;
		float lit_fac = smoothstep(-0.08, 0.13, n - n_lit + 0.05);
		vec3 ccol = mix(cloud_shade_color, cloud_lit_color, lit_fac);
		col = mix(col, ccol, cmask * 0.96 * (1.0 - night_amount * 0.65));
	}

	// Crisp twinkling stars at night
	if (night_amount > 0.15 && dir.y > 0.06) {
		vec2 suv = floor(dir.xz / (dir.y + 0.1) * 105.0);
		float st = hash21(suv);
		if (st > 0.992) {
			float tw = sin(TIME * 3.0 + st * 90.0) * 0.35 + 0.65;
			col += vec3(0.96, 0.98, 1.0) * night_amount * tw * smoothstep(0.06, 0.30, dir.y);
		}
	}

	COLOR = col;
}
