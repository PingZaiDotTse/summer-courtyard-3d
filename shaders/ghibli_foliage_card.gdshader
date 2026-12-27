shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert;

uniform sampler2D card_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float wind_strength : hint_range(0.0, 0.5) = 0.13;
uniform float wind_speed : hint_range(0.2, 4.0) = 1.5;
uniform int anchor_mode = 0; // 0 = bottom anchored (flowers/reeds), 1 = top anchored (willow), 2 = canopy puff
uniform int season_idx = 1;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.42;
uniform float backlit_boost : hint_range(0.0, 0.6) = 0.14;

varying float v_height_grad;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway_w = 0.0;
	if (anchor_mode == 0) {
		sway_w = clamp(1.0 - UV.y, 0.0, 1.0);
		v_height_grad = sway_w;
	} else if (anchor_mode == 1) {
		sway_w = clamp(UV.y, 0.0, 1.0);
		v_height_grad = 1.0 - sway_w * 0.35;
	} else {
		sway_w = 0.42;
		v_height_grad = clamp(1.0 - UV.y, 0.0, 1.0);
	}
	float phase = TIME * wind_speed + wp.x * 0.38 + wp.z * 0.31;
	VERTEX.x += sin(phase) * wind_strength * sway_w;
	VERTEX.z += cos(phase * 0.85) * wind_strength * 0.65 * sway_w;
}

void fragment() {
	vec4 tex = texture(card_tex, UV);
	if (tex.a < alpha_cut) {
		discard;
	}
	// Grounded sunlit camphor & willow foliage matching photo-1.jpg (rich emerald shade -> warm sunlit leaf tips!)
	vec3 col = tex.rgb * tint_color.rgb * 0.88;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, 0.84);

	float sun_grad = clamp(v_height_grad * 0.85 + 0.15, 0.0, 1.0);
	col *= mix(vec3(0.64, 0.78, 0.64), vec3(1.06, 1.04, 0.82), sun_grad);

	// 4-Season Studio Ghibli foliage transformation
	if (season_idx == 0) {
		if (anchor_mode == 2) {
			col = mix(col, vec3(0.90, 0.68, 0.76), 0.32 * sun_grad);
		} else {
			col *= vec3(1.02, 1.04, 0.92);
		}
	} else if (season_idx == 2) {
		float gness = clamp(col.g - max(col.r, col.b) * 0.68, 0.0, 1.0);
		vec3 aut = vec3(col.g * 1.18, col.g * 0.74, col.b * 0.34);
		col = mix(col, aut, clamp(gness * 2.4, 0.0, 0.86));
	} else if (season_idx == 3) {
		col = mix(col, vec3(0.80, 0.84, 0.90), 0.44 * sun_grad + 0.14);
	}

	ALBEDO = col;
	ROUGHNESS = 0.90;
	SPECULAR = 0.03;
	BACKLIGHT = col * backlit_boost;
}

void light() {
	const float INV_PI = 0.31830988;
	float ndl = abs(dot(NORMAL, LIGHT)) * 0.65 + 0.35;
	float lit = mix(0.42, 1.0, smoothstep(0.08, 0.84, ndl) * ATTENUATION);
	vec3 shadow_forest = vec3(0.18, 0.28, 0.22) * (1.0 - lit);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * INV_PI * (lit * 0.86 + shadow_forest);
}
