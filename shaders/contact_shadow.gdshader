shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 shadow_tint : source_color = vec3(0.11, 0.15, 0.11);
uniform float shadow_alpha : hint_range(0.0, 0.85) = 0.42;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r2 = dot(p, p);
	if (r2 >= 1.0) {
		discard;
	}
	float falloff = pow(1.0 - r2, 1.85);
	ALBEDO = shadow_tint;
	ALPHA = falloff * shadow_alpha;
}
