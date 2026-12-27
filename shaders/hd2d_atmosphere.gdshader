shader_type canvas_item;

uniform float time_hour : hint_range(0.0, 24.0) = 14.2;
uniform int season_idx = 1;
uniform float rain_amount : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec4 src = texture(SCREEN_TEXTURE, SCREEN_UV);
	vec3 col = src.rgb;

	// 1. Subtle 4-Season natural watercolor palette shift (Summer = untouched original painting!)
	if (season_idx == 0) {
		// Spring: fresh blossom pink-mint airy warmth
		col = mix(col, col * vec3(1.03, 1.04, 1.01) + vec3(0.025, 0.012, 0.018), 0.45);
	} else if (season_idx == 2) {
		// Autumn: transform lush green paddies & foliage into warm golden harvest amber!
		float greenness = clamp(col.g - max(col.r, col.b) * 0.85, 0.0, 1.0);
		vec3 golden = vec3(col.g * 1.12, col.g * 0.78, col.b * 0.52);
		col = mix(col, golden, clamp(greenness * 2.1, 0.0, 0.78));
		col *= vec3(1.04, 0.98, 0.90);
	} else if (season_idx == 3) {
		// Winter: crisp frosted sky & soft snowy pastel desaturation
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 frost = mix(vec3(lum), col, 0.52) * vec3(0.94, 0.99, 1.08) + vec3(0.04, 0.06, 0.09);
		col = mix(col, frost, 0.62);
	}

	// 2. Smooth 24-hour time-of-day cinematic grading
	vec3 grade = vec3(1.0);
	vec3 add_tint = vec3(0.0);
	if (time_hour >= 19.2 || time_hour < 5.2) {
		// Starry summer night moonlight blue
		grade = vec3(0.32, 0.42, 0.66);
		add_tint = vec3(0.01, 0.02, 0.06);
	} else if (time_hour >= 16.5 && time_hour < 19.2) {
		// Sunset golden coral glow
		float f = clamp((time_hour - 16.5) / 1.5, 0.0, 1.0);
		float n = clamp((time_hour - 18.0) / 1.2, 0.0, 1.0);
		vec3 sunset_g = mix(vec3(1.0), vec3(1.06, 0.78, 0.60), f);
		grade = mix(sunset_g, vec3(0.32, 0.42, 0.66), n);
		add_tint = mix(vec3(0.06, 0.02, 0.0) * f, vec3(0.01, 0.02, 0.06), n);
	} else if (time_hour >= 5.2 && time_hour < 8.5) {
		// Rosy golden morning mist
		float m = 1.0 - clamp((time_hour - 5.2) / 3.3, 0.0, 1.0);
		grade = mix(vec3(1.0), vec3(0.96, 0.88, 0.94), m * 0.65);
		add_tint = vec3(0.05, 0.03, 0.02) * m;
	}

	col = col * grade + add_tint;

	// 3. Soft diagonal sunlit god-rays in clear afternoon/morning
	if (rain_amount < 0.2 && time_hour >= 7.0 && time_hour <= 17.5) {
		float ray = sin((SCREEN_UV.x * 3.8 + SCREEN_UV.y * 2.4) * 3.14159 + TIME * 0.35) * 0.5 + 0.5;
		float top_left = clamp(1.0 - length(SCREEN_UV - vec2(0.28, 0.15)) * 1.15, 0.0, 1.0);
		col += vec3(1.0, 0.95, 0.76) * ray * top_left * 0.07;
	}

	// 4. Rainy overcast cool wash
	if (rain_amount > 0.01) {
		float l = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 rainy = mix(col, vec3(l) * vec3(0.80, 0.88, 0.96), 0.38);
		col = mix(col, rainy, rain_amount);
	}

	// Subtle cinematic vignette at extreme screen corners
	float vig = smoothstep(0.98, 0.42, length(SCREEN_UV - vec2(0.5)));
	col *= mix(0.88, 1.0, vig);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
