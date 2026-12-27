shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 shallow_color : source_color = vec4(0.16, 0.58, 0.66, 0.92);
uniform vec4 deep_color : source_color = vec4(0.06, 0.34, 0.52, 0.97);
uniform vec4 sky_reflect : source_color = vec4(0.44, 0.78, 0.92, 1.0);
uniform vec4 foam_color : source_color = vec4(0.88, 0.96, 0.98, 1.0);
uniform float wave_speed : hint_range(0.1, 3.0) = 0.85;
uniform float wave_height : hint_range(0.0, 0.3) = 0.055;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w1 = sin(wp.x * 0.85 + TIME * wave_speed * 1.8) * cos(wp.z * 0.75 + TIME * wave_speed * 1.4);
	float w2 = sin((wp.x + wp.z) * 1.6 - TIME * wave_speed * 2.2) * 0.45;
	VERTEX.y += (w1 + w2) * wave_height;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = v_world_pos.xz * 0.36;
	float ripple1 = sin(uv.x * 6.5 + TIME * 1.9 + sin(uv.y * 5.0 + TIME * 1.1));
	float ripple2 = cos(uv.y * 7.8 - TIME * 1.6 + cos(uv.x * 5.5 - TIME * 1.3));
	float caustics = smoothstep(0.68, 0.96, (ripple1 * ripple2) * 0.5 + 0.5);

	float dist_edge = length((v_world_pos.xz - vec2(18.5, 2.0)) / vec2(13.0, 17.5));
	float depth_mix = clamp(1.0 - dist_edge * 0.85, 0.0, 1.0);
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, depth_mix);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	water_col = mix(water_col, sky_reflect.rgb, fresnel * 0.32);
	water_col += vec3(0.24, 0.38, 0.36) * caustics * 0.36;

	float shore_foam = smoothstep(0.88, 1.0, dist_edge + sin(TIME * 2.0 + uv.x * 10.0) * 0.025);
	water_col = mix(water_col, foam_color.rgb, shore_foam * 0.38);

	ALBEDO = water_col;
	ALPHA = mix(0.88, 0.96, depth_mix);
}
