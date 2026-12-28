shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

// Delicate Style-4 warm sepia-brown storybook ink outline (never harsh pure black!)
uniform vec3 ink_color : source_color = vec3(0.22, 0.16, 0.11);
uniform float outline_scale : hint_range(0.0005, 0.004) = 0.0014;
uniform float min_width : hint_range(0.002, 0.02) = 0.005;
uniform float max_width : hint_range(0.008, 0.04) = 0.017;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float cam_d = length(CAMERA_POSITION_WORLD - wp);
	// Smoothly fade outline thickness out past 32m so distant scenery stays soft & airy
	float dist_fade = 1.0 - smoothstep(26.0, 44.0, cam_d);
	float w = clamp(cam_d * outline_scale, min_width, max_width) * dist_fade;
	VERTEX += normalize(NORMAL) * w;
}

void fragment() {
	ALBEDO = ink_color;
}
