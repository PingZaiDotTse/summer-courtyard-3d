shader_type sky;

// Calibrated to photo-1.jpg sky: serene cerulean top -> soft airy summer horizon with sculpted cumulus clouds!
uniform vec3 zenith_color : source_color = vec3(0.24, 0.56, 0.84);
uniform vec3 horizon_color : source_color = vec3(0.68, 0.84, 0.91);
uniform vec3 cloud_lit_color : source_color = vec3(0.92, 0.93, 0.89);
uniform vec3 cloud_shade_color : source_color = vec3(0.58, 0.70, 0.82);
uniform vec3 sun_dir = vec3(-0.42, 0.62, -0.64);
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
	vec3 col = mix(horizon_color, zenith_color, pow(h, 0.46));

	// Soft warm summer sun halo (restrained so highlights never clip!)
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(dir, sdir), 0.0);
	col += vec3(0.96, 0.88, 0.68) * pow(sdot, 14.0) * (1.0 - night_amount) * 0.24;
	col += vec3(0.98, 0.95, 0.84) * smoothstep(0.996, 0.9993, sdot) * (1.0 - night_amount) * 0.72;

	// Sculpted billowing Makoto Shinkai / photo-1.jpg summer cumulus clouds clearly contrasting against cerulean sky!
	if (dir.y > -0.02) {
		float elev = max(dir.y, 0.0);
		float az = atan(dir.x, -dir.z);
		vec2 bank_uv = vec2(az * 2.8 + TIME * 0.005, elev * 5.2);
		float n_bank = fbm(bank_uv + vec2(3.1, 0.7));
		float n_lit  = fbm(bank_uv + vec2(3.26, 0.94));
		float dome_h = 0.03 + max(0.0, n_bank - 0.38) * 0.62;
		float bank_mask = smoothstep(-0.01, 0.015, elev) * (1.0 - smoothstep(dome_h - 0.035, dome_h + 0.018, elev));
		float puff_mask = smoothstep(cloud_cover + 0.06, cloud_cover + 0.16, n_bank);
		float cmask = clamp(bank_mask * puff_mask * 1.35, 0.0, 1.0);

		vec2 high_uv = dir.xz / (elev + 0.24) * 0.75 + vec2(TIME * 0.005, TIME * 0.002);
		float nh = fbm(high_uv);
		float high_mask = smoothstep(cloud_cover + 0.11, cloud_cover + 0.21, nh) * smoothstep(0.05, 0.16, elev) * (1.0 - smoothstep(0.42, 0.78, elev));
		float total_c = clamp(max(cmask, high_mask * 0.85), 0.0, 1.0);

		float lit_fac = smoothstep(-0.08, 0.12, (n_bank - n_lit) + elev * 1.6 + 0.05);
		vec3 ccol = mix(cloud_shade_color, cloud_lit_color, lit_fac);
		col = mix(col, ccol, total_c * 0.94 * (1.0 - night_amount * 0.68));
	}

	// Crisp twinkling stars at night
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
