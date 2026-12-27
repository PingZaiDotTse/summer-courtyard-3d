shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.18, 0.52, 0.90);
uniform vec3 horizon_color : source_color = vec3(0.68, 0.88, 0.98);
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_shade_color : source_color = vec3(0.74, 0.83, 0.94);
uniform vec3 sun_dir = vec3(-0.45, 0.65, -0.60);
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.2, 0.85) = 0.52;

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
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.04 + vec2(13.2, 7.7);
		a *= 0.48;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, pow(h, 0.58));

	// Sun disc & soft warm atmospheric bloom
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(dir, sdir), 0.0);
	col += vec3(1.0, 0.92, 0.72) * pow(sdot, 14.0) * (1.0 - night_amount) * 0.42;
	col += vec3(1.0, 0.98, 0.90) * smoothstep(0.9965, 0.9992, sdot) * (1.0 - night_amount) * 1.1;

	// Painterly Studio Ghibli cumulus clouds hovering above horizon
	if (dir.y > 0.02) {
		vec2 cuv = dir.xz / (dir.y + 0.22) * 1.35 + vec2(TIME * 0.012, TIME * 0.005);
		float n = fbm(cuv);
		float n_top = fbm(cuv + vec2(0.14, 0.08));
		float cmask = smoothstep(cloud_cover - 0.12, cloud_cover + 0.16, n) * smoothstep(0.02, 0.24, dir.y);
		float lit_fac = smoothstep(-0.08, 0.14, n - n_top + 0.06);
		vec3 ccol = mix(cloud_shade_color, cloud_lit_color, lit_fac);
		col = mix(col, ccol, cmask * 0.90 * (1.0 - night_amount * 0.62));
	}

	// Twinkling stars at night
	if (night_amount > 0.15 && dir.y > 0.08) {
		vec2 suv = floor(dir.xz / (dir.y + 0.1) * 95.0);
		float st = hash21(suv);
		if (st > 0.993) {
			float tw = sin(TIME * 3.0 + st * 90.0) * 0.35 + 0.65;
			col += vec3(0.96, 0.98, 1.0) * night_amount * tw * smoothstep(0.08, 0.35, dir.y);
		}
	}

	COLOR = col;
}
