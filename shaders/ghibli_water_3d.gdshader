shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

// Calibrated directly to photo-1.jpg pond_water: med=(0.37,0.55,0.45), dark=(0.26,0.38,0.22), lit=(0.53,0.66,0.63)
uniform vec4 shallow_color : source_color = vec4(0.18, 0.50, 0.40, 0.90);
uniform vec4 deep_color : source_color = vec4(0.16, 0.46, 0.52, 0.96);
uniform vec4 sky_reflect_color : source_color = vec4(0.46, 0.74, 0.84, 1.0);
uniform float sun_sparkle : hint_range(0.0, 1.5) = 0.42;
uniform float wave_speed : hint_range(0.2, 3.0) = 0.78;

varying vec3 w_pos;

float wave_h(vec2 p, float t) {
	float w1 = sin(p.x * 1.1 + t * 1.3 + sin(p.y * 0.8 + t * 0.8));
	float w2 = cos(p.y * 1.4 - t * 1.0 + cos(p.x * 0.9 - t * 0.7));
	float w3 = sin((p.x + p.y) * 2.0 + t * 1.7) * 0.35;
	return (w1 + w2 + w3) * 0.015;
}

float pond_shore_x(float z) {
	return 6.8 + sin(z * 0.14) * 1.45 + cos(z * 0.07) * 0.85;
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_h(w_pos.xz, TIME * wave_speed);
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 p = w_pos.xz;

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.8);

	float shore_dist = max(0.0, p.x - pond_shore_x(p.y));
	float depth_t = smoothstep(0.0, 8.5, shore_dist);

	// Soft painterly water ripples & subtle submerged moss/caustics
	float w1 = sin(p.x * 2.1 + t * 1.3 + sin(p.y * 1.4 - t * 0.8)) * 0.5 + 0.5;
	float w2 = cos(p.y * 2.3 - t * 1.1 + cos(p.x * 1.6 + t * 0.7)) * 0.5 + 0.5;
	float ripple = w1 * w2;
	float caustics = smoothstep(0.56, 0.94, ripple * 1.22);

	// Natural Jiangnan jade-teal pond water with overhanging willow-olive shade along the shore
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, clamp(depth_t * 0.82, 0.0, 1.0));
	float bank_shade = 1.0 - smoothstep(0.0, 3.2, shore_dist);
	water_col = mix(water_col, vec3(0.16, 0.27, 0.17), bank_shade * 0.42);
	water_col += vec3(0.05, 0.12, 0.09) * caustics * 0.36;

	// Calm soft sky & cloud reflection (no electric cyan glare!)
	float cloud_ref = smoothstep(0.60, 0.90, sin(p.x * 0.32 + t * 0.18) * cos(p.y * 0.24 - t * 0.14) * 0.5 + 0.5);
	vec3 sky_r = mix(sky_reflect_color.rgb, sky_reflect_color.rgb * 1.16 + vec3(0.08, 0.10, 0.09), cloud_ref * 0.50);
	water_col = mix(water_col, sky_r, clamp(fresnel * 0.38 + 0.18, 0.0, 0.48));

	// Gentle sunlit water glints & delicate muted shoreline edge
	float sparkle = pow(smoothstep(0.78, 0.99, ripple * 1.16), 3.2);
	water_col += vec3(0.84, 0.88, 0.78) * sparkle * sun_sparkle * 0.55;
	float shore_foam = (1.0 - smoothstep(0.0, 0.55, shore_dist)) * (0.35 + 0.65 * sin(p.y * 3.2 + t * 1.8));
	water_col = mix(water_col, vec3(0.46, 0.58, 0.48), clamp(shore_foam * 0.28, 0.0, 0.32));

	ALBEDO = water_col;
	ALPHA = mix(0.86, 0.97, clamp(depth_t * 0.75 + fresnel * 0.25, 0.0, 1.0));
}
