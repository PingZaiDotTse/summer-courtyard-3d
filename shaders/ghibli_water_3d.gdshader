shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

// Style-4 nostalgic warm cerulean-jade lotus pond with soft cream cloud reflections!
uniform vec4 shallow_color : source_color = vec4(0.24, 0.52, 0.46, 0.90);
uniform vec4 deep_color : source_color = vec4(0.22, 0.46, 0.52, 0.96);
uniform vec4 sky_reflect_color : source_color = vec4(0.60, 0.78, 0.80, 1.0);
uniform float sun_sparkle : hint_range(0.0, 1.5) = 0.46;
uniform float wave_speed : hint_range(0.2, 3.0) = 0.75;
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 w_pos;

float wave_h(vec2 p, float t) {
	float w1 = sin(p.x * 1.1 + t * 1.3 + sin(p.y * 0.8 + t * 0.8));
	float w2 = cos(p.y * 1.4 - t * 1.0 + cos(p.x * 0.9 - t * 0.7));
	float w3 = sin((p.x + p.y) * 2.0 + t * 1.7) * 0.35;
	return (w1 + w2 + w3) * 0.014;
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
	float fresnel = pow(1.0 - ndv, 2.6);

	float shore_dist = max(0.0, p.x - pond_shore_x(p.y));
	float depth_t = smoothstep(0.0, 8.2, shore_dist);

	float w1 = sin(p.x * 2.1 + t * 1.3 + sin(p.y * 1.4 - t * 0.8)) * 0.5 + 0.5;
	float w2 = cos(p.y * 2.3 - t * 1.1 + cos(p.x * 1.6 + t * 0.7)) * 0.5 + 0.5;
	float ripple = w1 * w2;
	float caustics = smoothstep(0.56, 0.94, ripple * 1.22);

	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, clamp(depth_t * 0.80, 0.0, 1.0));
	float bank_shade = 1.0 - smoothstep(0.0, 3.0, shore_dist);
	water_col = mix(water_col, vec3(0.20, 0.34, 0.24), bank_shade * 0.40);
	water_col += vec3(0.06, 0.14, 0.11) * caustics * 0.34;
	// Deepen into tranquil moonlit indigo-jade at night so pond matches dark starry sky!
	water_col *= mix(vec3(1.0), vec3(0.24, 0.32, 0.46), night_amount);

	float cloud_ref = smoothstep(0.56, 0.88, sin(p.x * 0.30 + t * 0.16) * cos(p.y * 0.24 - t * 0.14) * 0.5 + 0.5);
	vec3 sky_r = mix(sky_reflect_color.rgb, sky_reflect_color.rgb * 1.14 + vec3(0.12, 0.11, 0.08) * (1.0 - night_amount * 0.75), cloud_ref * 0.58);
	water_col = mix(water_col, sky_r, clamp(fresnel * 0.42 + 0.20, 0.0, 0.54));

	float sparkle = pow(smoothstep(0.76, 0.99, ripple * 1.16), 3.0);
	vec3 sp_col = mix(vec3(0.96, 0.92, 0.76), vec3(0.76, 0.86, 1.0), night_amount);
	water_col += sp_col * sparkle * sun_sparkle * 0.58;
	float shore_foam = (1.0 - smoothstep(0.0, 0.55, shore_dist)) * (0.35 + 0.65 * sin(p.y * 3.2 + t * 1.8));
	vec3 foam_col = mix(vec3(0.62, 0.70, 0.58), vec3(0.18, 0.24, 0.34), night_amount);
	water_col = mix(water_col, foam_col, clamp(shore_foam * 0.28, 0.0, 0.32));

	ALBEDO = water_col;
	ALPHA = mix(0.88, 0.97, clamp(depth_t * 0.75 + fresnel * 0.25, 0.0, 1.0));
}
