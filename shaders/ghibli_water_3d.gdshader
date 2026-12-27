shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec4 shallow_color : source_color = vec4(0.08, 0.44, 0.45, 0.88);
uniform vec4 deep_color : source_color = vec4(0.03, 0.24, 0.35, 0.95);
uniform vec4 sky_reflect_color : source_color = vec4(0.16, 0.54, 0.68, 1.0);
uniform float sun_sparkle : hint_range(0.0, 1.5) = 0.32;
uniform float wave_speed : hint_range(0.2, 3.0) = 1.0;

varying vec3 w_pos;

float wave_h(vec2 p, float t) {
	float w1 = sin(p.x * 1.4 + t * 1.6 + sin(p.y * 0.9 + t));
	float w2 = cos(p.y * 1.7 - t * 1.3 + cos(p.x * 1.1 - t * 0.8));
	float w3 = sin((p.x + p.y) * 2.4 + t * 2.2) * 0.45;
	return (w1 + w2 + w3) * 0.025;
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_h(w_pos.xz, TIME * wave_speed);
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 p = w_pos.xz;
	float eps = 0.14;
	float h0 = wave_h(p, t);
	float hx = wave_h(p + vec2(eps, 0.0), t);
	float hz = wave_h(p + vec2(0.0, eps), t);
	vec3 n_pert = normalize(vec3((h0 - hx) * 4.5, 1.0, (h0 - hz) * 4.5));

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);

	float caustics = smoothstep(0.68, 0.97, sin(p.x * 3.1 + t * 1.9) * cos(p.y * 2.9 - t * 1.5) * 0.5 + 0.5);
	float ripple_ring = smoothstep(0.82, 0.98, sin(length(p - vec2(12.0, 4.0)) * 2.4 - t * 2.1) * 0.5 + 0.5);

	vec3 base_col = mix(shallow_color.rgb, deep_color.rgb, clamp(1.0 - ndv * 0.72, 0.0, 1.0));
	base_col += vec3(0.10, 0.28, 0.26) * caustics * 0.24;
	base_col = mix(base_col, sky_reflect_color.rgb, clamp(fresnel * 0.42, 0.0, 0.45));
	base_col += vec3(0.95, 0.98, 0.92) * (caustics * 0.34 + ripple_ring * 0.14) * sun_sparkle;

	ALBEDO = base_col;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(n_pert, 0.0)).xyz, 0.55));
	ROUGHNESS = 0.24;
	SPECULAR = 0.35;
	ALPHA = mix(shallow_color.a, deep_color.a, fresnel * 0.45 + 0.40);
}
