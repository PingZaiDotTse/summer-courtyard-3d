shader_type sky;

// Style-4 nostalgic warm summer afternoon sky: soft misty cerulean top -> warm cream-apricot sunlit horizon!
uniform vec3 zenith_color : source_color = vec3(0.36, 0.62, 0.78);
uniform vec3 horizon_color : source_color = vec3(0.84, 0.88, 0.80);
uniform vec3 cloud_lit_color : source_color = vec3(0.98, 0.95, 0.86);
uniform vec3 cloud_shade_color : source_color = vec3(0.72, 0.78, 0.80);
uniform vec3 sun_dir = vec3(-0.42, 0.55, -0.68);
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.2, 0.85) = 0.44;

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
	float a = 0.56;
	for (int i = 0; i < 3; i++) {
		v += a * noise2(p);
		p = p * 2.04 + vec2(13.2, 7.7);
		a *= 0.48;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, pow(h, 0.42));

	// Warm nostalgic late-afternoon golden sun glow
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(dir, sdir), 0.0);
	col += vec3(0.98, 0.88, 0.64) * pow(sdot, 10.0) * (1.0 - night_amount) * 0.28;
	col += vec3(1.0, 0.95, 0.80) * smoothstep(0.996, 0.9993, sdot) * (1.0 - night_amount) * 0.65;

	// Soft upper clouds complementing our 3D painted Style-4 horizon cumulus domes
	if (dir.y > 0.02) {
		vec2 high_uv = dir.xz / (dir.y + 0.24) * 0.72 + vec2(TIME * 0.005, TIME * 0.002);
		float nh = fbm(high_uv);
		float nl = fbm(high_uv + vec2(0.16, 0.14));
		float high_mask = smoothstep(cloud_cover + 0.08, cloud_cover + 0.20, nh) * smoothstep(0.04, 0.18, dir.y) * (1.0 - smoothstep(0.48, 0.84, dir.y));
		float lit_fac = smoothstep(-0.08, 0.12, nh - nl + 0.08);
		vec3 ccol = mix(cloud_shade_color, cloud_lit_color, lit_fac);
		col = mix(col, ccol, high_mask * 0.88 * (1.0 - night_amount * 0.68));
	}

	if (night_amount > 0.15 && dir.y > 0.05) {
		vec2 suv = floor(dir.xz / (dir.y + 0.1) * 105.0);
		float st = hash21(suv);
		if (st > 0.992) {
			float tw = sin(TIME * 3.0 + st * 90.0) * 0.35 + 0.65;
			col += vec3(0.94, 0.96, 1.0) * night_amount * tw * smoothstep(0.05, 0.28, dir.y);
		}
	}

	COLOR = col;
}
