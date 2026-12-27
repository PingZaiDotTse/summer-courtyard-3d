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
uniform float normal_depth : hint_range(0.0, 2.0) = 0.65;

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 col = tint_color.rgb;
	if (use_albedo_tex) {
		col *= texture(albedo_tex, uv).rgb;
	}
	col *= 0.84;
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 4.0) * 0.03;
	ALBEDO = col + vec3(1.0, 0.96, 0.88) * rim;
	if (use_normal_tex) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ROUGHNESS = rough_val;
	METALLIC = metal_val;
	SPECULAR = 0.22;
	EMISSION = emit_color * emit_strength;
}
