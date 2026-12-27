shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_grass_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_stone_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dirt  : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dirt_n  : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_soil  : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_soil_n  : hint_normal, filter_linear_mipmap, repeat_enable;

uniform int season_idx = 1;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float w_stone = clamp(COLOR.r, 0.0, 1.0);
	float w_dirt  = clamp(COLOR.g, 0.0, 1.0);
	float w_mud   = clamp(COLOR.b, 0.0, 1.0);
	float w_sum   = w_stone + w_dirt + w_mud;
	if (w_sum > 1.0) {
		w_stone /= w_sum;
		w_dirt  /= w_sum;
		w_mud   /= w_sum;
	}
	float w_grass = max(0.0, 1.0 - (w_stone + w_dirt + w_mud));

	// Organic grassy border edges around flagstones
	float edge_n = vnoise(world_pos.xz * 0.62) - 0.5;
	w_stone = smoothstep(0.18, 0.72, w_stone + edge_n * 0.24);
	w_grass = max(0.0, 1.0 - clamp(w_stone + w_dirt + w_mud, 0.0, 1.0));

	vec2 uv_g = world_pos.xz * 0.21;
	vec2 uv_s = world_pos.xz * 0.28;
	vec2 uv_d = world_pos.xz * 0.24;
	vec2 uv_m = world_pos.xz * 0.26;

	// Calibrated rich Studio Ghibli ground tones (creamy sandstone, lush Totoro emerald grass)
	vec3 c_grass = texture(tex_grass, uv_g).rgb * vec3(0.84, 0.94, 0.76);
	vec3 c_stone = texture(tex_stone, uv_s).rgb * vec3(0.92, 0.87, 0.78);
	vec3 c_dirt  = texture(tex_dirt,  uv_d).rgb * vec3(0.90, 0.82, 0.68);
	vec3 c_mud   = texture(tex_soil,  uv_m).rgb * vec3(0.52, 0.68, 0.58);

	// Soft painterly sunlight variation & distant Jiangnan terraced rice paddies!
	float macro_n = vnoise(world_pos.xz * 0.048);
	float paddy_grid = smoothstep(0.32, 0.74, sin(world_pos.x * 0.24) * sin(world_pos.z * 0.20) * 0.5 + 0.5);
	float far_paddy = smoothstep(14.0, 26.0, length(world_pos.xz - vec2(0.0, -4.0)));
	c_grass *= mix(vec3(0.82, 0.94, 0.82), vec3(1.06, 1.04, 0.80), macro_n);
	c_grass = mix(c_grass, c_grass * mix(vec3(0.86, 1.00, 0.72), vec3(1.08, 1.08, 0.68), paddy_grid), far_paddy * 0.52);

	// 4-Season Studio Ghibli transformation
	if (season_idx == 0) {
		c_grass = mix(c_grass, c_grass * vec3(1.06, 1.08, 0.94), 0.50);
	} else if (season_idx == 2) {
		c_grass = mix(c_grass, vec3(c_grass.g * 1.24, c_grass.g * 0.84, c_grass.b * 0.38), 0.74);
	} else if (season_idx == 3) {
		float snow_mask = smoothstep(0.24, 0.66, macro_n);
		c_grass = mix(c_grass * vec3(0.82, 0.88, 0.96), vec3(0.86, 0.90, 0.95), 0.62 + snow_mask * 0.24);
		c_stone = mix(c_stone, vec3(0.84, 0.88, 0.94), 0.34 * snow_mask);
	}

	vec3 albedo = c_grass * w_grass + c_stone * w_stone + c_dirt * w_dirt + c_mud * w_mud;

	// Dappled leafy afternoon sunbeams shimmering under the giant camphor tree & weeping willow!
	float d_camphor = length(world_pos.xz - vec2(-4.0, -2.4));
	float d_willow  = length(world_pos.xz - vec2(5.2, -3.2));
	float canopy_zone = clamp((1.0 - smoothstep(3.2, 9.8, d_camphor)) + (1.0 - smoothstep(2.5, 7.2, d_willow)) * 0.85, 0.0, 1.0);
	float leaf_gobo = vnoise(world_pos.xz * 1.38 + vec2(sin(TIME * 0.55) * 0.14, cos(TIME * 0.45) * 0.12));
	float dapple = smoothstep(0.30, 0.68, leaf_gobo);
	albedo *= mix(1.0, mix(0.68, 1.06, dapple), canopy_zone * 0.78);

	albedo *= mix(1.0, 0.78, wetness);

	vec3 n_g = texture(tex_grass_n, uv_g).rgb;
	vec3 n_s = texture(tex_stone_n, uv_s).rgb;
	vec3 n_d = texture(tex_dirt_n,  uv_d).rgb;
	vec3 n_m = texture(tex_soil_n,  uv_m).rgb;

	ALBEDO = albedo;
	NORMAL_MAP = normalize(n_g * w_grass + n_s * w_stone + n_d * w_dirt + n_m * w_mud);
	NORMAL_MAP_DEPTH = 0.56;
	ROUGHNESS = mix(0.94, 0.42, wetness);
	SPECULAR = mix(0.06, 0.34, wetness);
}

void light() {
	const float INV_PI = 0.31830988;
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.18, 0.46, ndl) * ATTENUATION;
	// Luminous cool-teal watercolor tree shadows + warm sunlit flagstones!
	vec3 shadow_col = vec3(0.18, 0.30, 0.42) * (1.0 - lit);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * INV_PI * (lit * 0.90 + shadow_col);
}
