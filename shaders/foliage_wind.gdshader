shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec4 leaf_color : source_color = vec4(0.18, 0.48, 0.16, 1.0);
uniform vec4 tip_color : source_color = vec4(0.42, 0.72, 0.22, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.24, 0.38, 0.42, 1.0);
uniform float wind_strength : hint_range(0.0, 1.2) = 0.20;
uniform float wind_speed : hint_range(0.2, 5.0) = 1.8;

varying float v_height_factor;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_factor = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float sway = sin(TIME * wind_speed + wp.x * 0.65 + wp.z * 0.52) * wind_strength * v_height_factor;
	float gust = cos(TIME * wind_speed * 0.6 + wp.z * 0.35) * wind_strength * 0.45 * v_height_factor;
	VERTEX.x += sway;
	VERTEX.z += gust;
}

void fragment() {
	ALBEDO = mix(leaf_color.rgb, tip_color.rgb, clamp(v_height_factor * 0.85, 0.0, 1.0));
	ROUGHNESS = 0.85;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float step_lit = smoothstep(-0.1, 0.28, ndotl);
	vec3 col = mix(ALBEDO * shadow_tint.rgb * 0.55, ALBEDO * 0.78, step_lit);
	DIFFUSE_LIGHT += col * LIGHT_COLOR * ATTENUATION;
}
