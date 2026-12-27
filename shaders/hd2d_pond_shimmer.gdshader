shader_type canvas_item;

uniform float speed : hint_range(0.2, 3.0) = 1.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.55;
uniform vec4 shimmer_color : source_color = vec4(0.82, 0.98, 1.0, 1.0);

void fragment() {
	vec2 uv = UV;
	// Soft elliptical feathered mask so shimmer blends seamlessly into the painted pond
	vec2 d = (uv - vec2(0.54, 0.52)) / vec2(0.48, 0.46);
	float mask = 1.0 - smoothstep(0.55, 1.0, length(d));

	float w1 = sin(uv.x * 26.0 + TIME * 1.9 * speed + sin(uv.y * 14.0 + TIME * 1.1));
	float w2 = cos(uv.y * 34.0 - TIME * 1.5 * speed + cos(uv.x * 18.0 - TIME * 1.3));
	float sparkle = smoothstep(0.68, 0.97, (w1 * w2) * 0.5 + 0.5);

	float wave_band = smoothstep(0.75, 0.98, sin(uv.y * 42.0 + uv.x * 8.0 + TIME * 2.2 * speed) * 0.5 + 0.5);
	float alpha = (sparkle * 0.48 + wave_band * 0.14) * mask * intensity;
	COLOR = vec4(shimmer_color.rgb, alpha);
}
