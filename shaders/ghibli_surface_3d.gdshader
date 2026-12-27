shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_tex = true;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal_tex = false;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float uv_scale : hint_range(0.1, 8.0) = 1.0;
uniform float rough_val : hint_range(0.05, 1.0) = 0.80;
uniform float metal_val : hint_range(0.0, 1.0) = 0.0;
uniform vec3 emit_color : source_color = vec3(1.0, 0.78, 0.40);
uniform float emit_strength : hint_range(0.0, 4.0) = 0.0;
uniform float normal_depth : hint_range(0.0, 2.0) = 0.55;
uniform float rim_boost : hint_range(0.0, 0.5) = 0.14;

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 col = tint_color.rgb;
	if (use_albedo_tex) {
		col *= texture(albedo_tex, uv).rgb;
	}
	ALBEDO = col;
	if (use_normal_tex) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ROUGHNESS = rough_val;
	METALLIC = metal_val;
	SPECULAR = 0.18;
	EMISSION = emit_color * emit_strength;
}

void light() {
	// Proper 1/PI energy-conserving Studio Ghibli wrapped-cel painterly lighting!
	const float INV_PI = 0.31830988;
	float ndl = dot(NORMAL, LIGHT);
	float wrapped = smoothstep(-0.20, 0.52, ndl);
	float lit = wrapped * ATTENUATION;

	// Warm sunlit key + subtle cool turquoise-sky bounce in shadows (zero blown-out whites!)
	vec3 key_term = LIGHT_COLOR * INV_PI * (lit * 0.92);
	vec3 shadow_term = LIGHT_COLOR * INV_PI * vec3(0.14, 0.22, 0.32) * (1.0 - lit);

	// Delicate sunlit silhouette rim highlight
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.6) * lit * rim_boost * INV_PI;

	DIFFUSE_LIGHT += ALBEDO * (key_term + shadow_term) + LIGHT_COLOR * vec3(1.0, 0.96, 0.84) * rim;
}
