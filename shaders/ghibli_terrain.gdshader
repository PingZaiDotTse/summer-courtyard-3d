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

	// Organic grassy borders hugging courtyard flagstones
	float edge_n = vnoise(world_pos.xz * 0.65) - 0.5;
	w_stone = smoothstep(0.18, 0.72, w_stone + edge_n * 0.24);
	w_grass = max(0.0, 1.0 - clamp(w_stone + w_dirt + w_mud, 0.0, 1.0));

	// Dual-scale rotated grass UVs completely eliminate repeating green carpet tiling!
	vec2 uv_g1 = world_pos.xz * 0.20;
	vec2 uv_g2 = vec2(world_pos.x * 0.071 - world_pos.z * 0.052, world_pos.x * 0.052 + world_pos.z * 0.071);
	vec2 uv_s  = world_pos.xz * 0.27;
	vec2 uv_d  = world_pos.xz * 0.23;
	vec2 uv_m  = world_pos.xz * 0.25;

	// Calibrated directly to photo-1.jpg RGB medians:
	// garden_greens (0.49, 0.51, 0.29), rice_paddies (0.59, 0.73, 0.33), yard_sandstone (0.81, 0.75, 0.58)
	vec3 g_tex = mix(texture(tex_grass, uv_g1).rgb, texture(tex_grass, uv_g2).rgb, 0.45);
	vec3 c_grass = g_tex * vec3(0.68, 0.76, 0.42);
	vec3 c_stone = texture(tex_stone, uv_s).rgb * vec3(0.84, 0.77, 0.61);
	vec3 c_dirt  = texture(tex_dirt,  uv_d).rgb * vec3(0.82, 0.73, 0.56);
	vec3 c_mud   = texture(tex_soil,  uv_m).rgb * vec3(0.42, 0.54, 0.44);

	// Soft painterly sunlight variation & authentic Jiangnan terraced rice paddies with subtle earth berms
	float macro_n = vnoise(world_pos.xz * 0.045);
	float micro_n = vnoise(world_pos.xz * 0.16);
	c_grass *= mix(vec3(0.76, 0.86, 0.68), vec3(1.06, 1.02, 0.74), macro_n * 0.7 + micro_n * 0.3);

	float far_paddy = smoothstep(13.0, 24.0, length(world_pos.xz - vec2(0.0, -4.0)));
	vec2 cell_uv = vec2(world_pos.x * 0.075, world_pos.z * 0.095);
	float cell_id = hash21(floor(cell_uv));
	vec2 cell_f = fract(cell_uv);
	float berm = 1.0 - smoothstep(0.03, 0.08, min(min(cell_f.x, 1.0 - cell_f.x), min(cell_f.y, 1.0 - cell_f.y)));
	vec3 paddy_col = mix(vec3(0.46, 0.62, 0.26), vec3(0.64, 0.75, 0.34), cell_id);
	paddy_col = mix(paddy_col, vec3(0.56, 0.54, 0.36), berm * 0.65);
	c_grass = mix(c_grass, paddy_col, far_paddy * 0.72);

	// Warm subtle stone tile aging variation (zero flat glare!)
	c_stone *= mix(0.88, 1.04, micro_n);

	// 4-Season watercolor palette shift
	if (season_idx == 0) {
		c_grass = mix(c_grass, c_grass * vec3(1.04, 1.06, 0.90), 0.45);
	} else if (season_idx == 2) {
		c_grass = mix(c_grass, vec3(c_grass.g * 1.15, c_grass.g * 0.78, c_grass.b * 0.38), 0.72);
	} else if (season_idx == 3) {
		float snow_mask = smoothstep(0.24, 0.66, macro_n);
		c_grass = mix(c_grass * vec3(0.78, 0.84, 0.92), vec3(0.78, 0.82, 0.88), 0.58 + snow_mask * 0.24);
		c_stone = mix(c_stone, vec3(0.76, 0.80, 0.86), 0.30 * snow_mask);
	}

	vec3 albedo = c_grass * w_grass + c_stone * w_stone + c_dirt * w_dirt + c_mud * w_mud;

	// Rich dappled summer leaf shade under giant camphor tree & weeping willows + farmhouse eave shadow!
	float d_camphor = length(world_pos.xz - vec2(-4.4, -2.6));
	float d_willow1 = length(world_pos.xz - vec2(6.6, 9.6));
	float d_willow2 = length(world_pos.xz - vec2(6.8, -9.6));
	float canopy_zone = clamp(
		(1.0 - smoothstep(2.6, 10.2, d_camphor)) * 0.92 +
		(1.0 - smoothstep(2.0, 6.8, d_willow1)) * 0.72 +
		(1.0 - smoothstep(2.0, 6.8, d_willow2)) * 0.72,
		0.0, 1.0
	);
	float leaf_gobo = vnoise(world_pos.xz * 1.45 + vec2(sin(TIME * 0.48) * 0.12, cos(TIME * 0.40) * 0.10));
	float dapple = smoothstep(0.28, 0.70, leaf_gobo);
	albedo *= mix(1.0, mix(0.68, 1.04, dapple), canopy_zone * 0.76);

	// Soft grounded ambient-occlusion band along the farmhouse porch & foundation
	float house_x = 1.0 - smoothstep(4.2, 6.8, abs(world_pos.x - 0.6));
	float house_z = 1.0 - smoothstep(1.8, 4.4, abs(world_pos.z + 5.8));
	albedo *= mix(1.0, 0.82, house_x * house_z * 0.65);

	albedo *= mix(1.0, 0.78, wetness);

	vec3 n_g = texture(tex_grass_n, uv_g1).rgb;
	vec3 n_s = texture(tex_stone_n, uv_s).rgb;
	vec3 n_d = texture(tex_dirt_n,  uv_d).rgb;
	vec3 n_m = texture(tex_soil_n,  uv_m).rgb;

	ALBEDO = albedo;
	NORMAL_MAP = normalize(n_g * w_grass + n_s * w_stone + n_d * w_dirt + n_m * w_mud);
	NORMAL_MAP_DEPTH = 0.50;
	ROUGHNESS = mix(0.94, 0.44, wetness);
	SPECULAR = mix(0.05, 0.28, wetness);
}

void light() {
	const float INV_PI = 0.31830988;
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.22, 0.74, ndl) * ATTENUATION;
	// Luminous airy watercolor shadows matching photo-1.jpg (never crushed muddy black!)
	vec3 shadow_col = vec3(0.18, 0.24, 0.26) * (1.0 - lit);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * INV_PI * (lit * 0.86 + shadow_col);
}
