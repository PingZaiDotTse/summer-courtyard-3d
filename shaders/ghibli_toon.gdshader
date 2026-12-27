shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 base_color : source_color = vec4(0.86, 0.83, 0.76, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.52, 0.64, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.94, 0.78, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.14;
uniform float grain_strength : hint_range(0.0, 0.15) = 0.045;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.88;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float emissive_strength : hint_range(0.0, 4.0) = 0.0;
uniform vec4 emissive_color : source_color = vec4(1.0, 0.78, 0.36, 1.0);
uniform float tile_grid : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float painterly = (hash31(floor(v_world_pos * 4.5)) - 0.5) * grain_strength;
	vec3 col = base_color.rgb + vec3(painterly);
	if (tile_grid > 0.5) {
		vec2 g = abs(fract(v_world_pos.xz * 0.65) - 0.5);
		float seam = smoothstep(0.45, 0.49, max(g.x, g.y));
		col = mix(col, col * 0.76, seam);
	}
	ALBEDO = clamp(col, 0.0, 1.0);
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val;
	EMISSION = emissive_color.rgb * emissive_strength;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float cel = smoothstep(-0.08, 0.18, ndotl) * 0.68 + smoothstep(0.45, 0.70, ndotl) * 0.32;
	vec3 lit = mix(ALBEDO * shadow_tint.rgb * 0.55, ALBEDO * 0.78, cel);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.4);
	vec3 rim = rim_color.rgb * fresnel * rim_strength * clamp(ndotl, 0.0, 1.0);
	DIFFUSE_LIGHT += (lit + rim) * LIGHT_COLOR * ATTENUATION;
}
