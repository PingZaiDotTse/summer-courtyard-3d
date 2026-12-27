shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 shallow_color : source_color = vec4(0.08, 0.48, 0.46, 0.88);
uniform vec4 deep_color : source_color = vec4(0.03, 0.28, 0.44, 0.95);
uniform vec4 sky_reflect_color : source_color = vec4(0.18, 0.58, 0.82, 1.0);
uniform float sun_sparkle : hint_range(0.0, 1.5) = 0.48;
uniform float wave_speed : hint_range(0.2, 3.0) = 0.85;

varying vec3 w_pos;

float wave_h(vec2 p, float t) {
	float w1 = sin(p.x * 1.2 + t * 1.4 + sin(p.y * 0.8 + t * 0.9));
	float w2 = cos(p.y * 1.5 - t * 1.1 + cos(p.x * 1.0 - t * 0.7));
	float w3 = sin((p.x + p.y) * 2.2 + t * 1.9) * 0.40;
	return (w1 + w2 + w3) * 0.018;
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

	// Distance from curved western shoreline -> lush jade shallows to deep azure-emerald pond!
	float shore_dist = max(0.0, p.x - pond_shore_x(p.y));
	float depth_t = smoothstep(0.0, 8.5, shore_dist);

	// Painterly animated underwater caustics & gentle breeze ripples
	float w1 = sin(p.x * 2.2 + t * 1.4 + sin(p.y * 1.5 - t * 0.9)) * 0.5 + 0.5;
	float w2 = cos(p.y * 2.5 - t * 1.2 + cos(p.x * 1.7 + t * 0.8)) * 0.5 + 0.5;
	float ripple = w1 * w2;
	float caustics = smoothstep(0.55, 0.95, ripple * 1.25);

	// Subtle willow-green shadow tint right near the overhanging bank + sky blue mirror further out
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, clamp(depth_t * 0.82, 0.0, 1.0));
	// Translucent sunlit emerald glow in the shallows (matching photo-1.jpg!)
	water_col += vec3(0.04, 0.22, 0.16) * (1.0 - depth_t) * 0.55;
	water_col += vec3(0.06, 0.24, 0.22) * caustics * 0.38;

	// Crisp blue sky & soft cloud reflection (never blown out white!)
	float cloud_ref = smoothstep(0.62, 0.92, sin(p.x * 0.34 + t * 0.22) * cos(p.y * 0.26 - t * 0.16) * 0.5 + 0.5);
	vec3 sky_r = mix(sky_reflect_color.rgb, sky_reflect_color.rgb * 1.28 + vec3(0.14, 0.18, 0.20), cloud_ref * 0.55);
	water_col = mix(water_col, sky_r, clamp(fresnel * 0.42 + 0.14, 0.0, 0.52));

	// Delicate diamond sunlit water sparkles + subtle soft shoreline rim
	float sparkle = pow(smoothstep(0.76, 0.99, ripple * 1.18), 3.0);
	water_col += vec3(0.96, 0.98, 0.88) * sparkle * sun_sparkle * 0.72;
	float shore_foam = (1.0 - smoothstep(0.0, 0.65, shore_dist)) * (0.35 + 0.65 * sin(p.y * 3.4 + t * 2.0));
	water_col = mix(water_col, vec3(0.62, 0.86, 0.82), clamp(shore_foam * 0.36, 0.0, 0.40));

	ALBEDO = water_col;
	ALPHA = mix(0.84, 0.96, clamp(depth_t * 0.75 + fresnel * 0.25, 0.0, 1.0));
}
