shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert;

uniform sampler2D card_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float wind_strength : hint_range(0.0, 0.5) = 0.14;
uniform float wind_speed : hint_range(0.2, 4.0) = 1.6;
uniform int anchor_mode = 0; // 0 = bottom anchored (grass/reeds), 1 = top anchored (willow), 2 = center puff (canopy)
uniform int season_idx = 1;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.44;
uniform float backlit_boost : hint_range(0.0, 0.4) = 0.16;

varying float v_height_grad;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway_w = 0.0;
	if (anchor_mode == 0) {
		sway_w = clamp(1.0 - UV.y, 0.0, 1.0);
		v_height_grad = sway_w;
	} else if (anchor_mode == 1) {
		sway_w = clamp(UV.y, 0.0, 1.0);
		v_height_grad = 1.0 - sway_w * 0.4;
	} else {
		sway_w = 0.45;
		v_height_grad = clamp(1.0 - UV.y, 0.0, 1.0);
	}
	float phase = TIME * wind_speed + wp.x * 0.35 + wp.z * 0.28;
	VERTEX.x += sin(phase) * wind_strength * sway_w;
	VERTEX.z += cos(phase * 0.85) * wind_strength * 0.65 * sway_w;
}

void fragment() {
	vec4 tex = texture(card_tex, UV);
	if (tex.a < alpha_cut) {
		discard;
	}
	vec3 col = tex.rgb * tint_color.rgb * 0.78;

	// Soft painterly gradient: sunlit warm tips, rich emerald shadow base
	col *= mix(vec3(0.76, 0.88, 0.84), vec3(1.06, 1.04, 0.90), v_height_grad);

	// 4-Season Studio Ghibli foliage transform
	if (season_idx == 0) {
		if (anchor_mode == 2) {
			col = mix(col, vec3(0.92, 0.68, 0.76), 0.30 * v_height_grad);
		} else {
			col *= vec3(1.03, 1.06, 0.96);
		}
	} else if (season_idx == 2) {
		float gness = clamp(col.g - max(col.r, col.b) * 0.72, 0.0, 1.0);
		vec3 aut = vec3(col.g * 1.24, col.g * 0.76, col.b * 0.38);
		col = mix(col, aut, clamp(gness * 2.4, 0.0, 0.86));
	} else if (season_idx == 3) {
		col = mix(col, vec3(0.84, 0.89, 0.95), 0.44 * v_height_grad + 0.14);
	}

	ALBEDO = col;
	ROUGHNESS = 0.90;
	SPECULAR = 0.04;
	BACKLIGHT = col * (backlit_boost * 0.45);
}
