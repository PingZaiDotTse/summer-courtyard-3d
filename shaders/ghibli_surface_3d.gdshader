shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_tex = true;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal_tex = false;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float uv_scale : hint_range(0.1, 8.0) = 1.0;
uniform float rough_val : hint_range(0.05, 1.0) = 0.82;
uniform float metal_val : hint_range(0.0, 1.0) = 0.0;
uniform vec3 emit_color : source_color = vec3(1.0, 0.76, 0.36);
uniform float emit_strength : hint_range(0.0, 4.0) = 0.0;
uniform float normal_depth : hint_range(0.0, 2.0) = 0.55;
uniform float rim_boost : hint_range(0.0, 0.5) = 0.08;
uniform float ground_ao : hint_range(0.0, 0.55) = 0.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 col = tint_color.rgb;
	if (use_albedo_tex) {
		col *= texture(albedo_tex, uv).rgb;
	}
	// Subtle grounded base ambient occlusion near the floor/courtyard (eliminates floating walls/props)
	if (ground_ao > 0.001) {
		float h_ao = smoothstep(0.0, 0.95, max(v_world_pos.y, 0.0));
		col *= mix(1.0 - ground_ao, 1.0, h_ao);
	}
	ALBEDO = col;
	if (use_normal_tex) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ROUGHNESS = rough_val;
	METALLIC = metal_val;
	SPECULAR = 0.14;
	EMISSION = emit_color * emit_strength;
}

void light() {
	// Film-calibrated sculptural wrapped Lambert (zero blown-out flat whites, airy sunlit watercolor shadows!)
	const float INV_PI = 0.31830988;
	float ndl = dot(NORMAL, LIGHT);
	float wrapped = smoothstep(-0.26, 0.82, ndl);
	float lit = wrapped * ATTENUATION;

	// Warm direct sun key + luminous airy sky-bounce in shadows (keeps p10 ~ 0.14 like photo-1.jpg!)
	vec3 key_term = LIGHT_COLOR * INV_PI * (lit * 0.86);
	vec3 shadow_bounce = LIGHT_COLOR * INV_PI * vec3(0.16, 0.22, 0.26) * (1.0 - lit);

	// Delicate warm sunlit rim accent
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.8) * lit * rim_boost * INV_PI;

	DIFFUSE_LIGHT += ALBEDO * (key_term + shadow_bounce) + LIGHT_COLOR * vec3(1.0, 0.95, 0.82) * rim;
}
