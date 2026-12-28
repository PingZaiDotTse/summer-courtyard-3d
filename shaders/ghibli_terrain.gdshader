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

	// Organic mossy-grass edges hugging the irregular Style-4 courtyard flagstones
	float edge_n = vnoise(world_pos.xz * 0.65) - 0.5;
	w_stone = smoothstep(0.16, 0.70, w_stone + edge_n * 0.25);
	w_grass = max(0.0, 1.0 - clamp(w_stone + w_dirt + w_mud, 0.0, 1.0));

	// Dual-scale rotated hand-painted grass UVs -> zero tiling artifacts!
	vec2 uv_g1 = world_pos.xz * 0.19;
	vec2 uv_g2 = vec2(world_pos.x * 0.068 - world_pos.z * 0.050, world_pos.x * 0.050 + world_pos.z * 0.068);
	vec2 uv_s  = world_pos.xz * 0.26;
	vec2 uv_d  = world_pos.xz * 0.22;
	vec2 uv_m  = world_pos.xz * 0.24;

	// Warm Style-4 golden-afternoon gouache terrain palette!
	vec3 g_tex = mix(texture(tex_grass, uv_g1).rgb, texture(tex_grass, uv_g2).rgb, 0.45);
	vec3 c_grass = g_tex * vec3(0.92, 0.94, 0.72);
	vec3 c_stone = texture(tex_stone, uv_s).rgb * vec3(0.94, 0.88, 0.74);
	vec3 c_dirt  = texture(tex_dirt,  uv_d).rgb * vec3(0.96, 0.86, 0.68);
	vec3 c_mud   = texture(tex_soil,  uv_m).rgb * vec3(0.54, 0.62, 0.52);

	float macro_n = vnoise(world_pos.xz * 0.045);
	float micro_n = vnoise(world_pos.xz * 0.16);
	c_grass *= mix(vec3(0.84, 0.92, 0.78), vec3(1.06, 1.00, 0.78), macro_n * 0.7 + micro_n * 0.3);

	// Authentic Style-4 Flooded Terraced Rice Paddies in the northern/western valley (glistening sky-blue water + green shoots + earthy berms!)
	float far_paddy = smoothstep(13.0, 22.0, length(world_pos.xz - vec2(0.0, -2.0))) * (1.0 - smoothstep(38.0, 54.0, length(world_pos.xz)));
	vec2 p_uv = vec2(world_pos.x * 0.08 + sin(world_pos.z * 0.06) * 0.35, world_pos.z * 0.11);
	float cell_id = hash21(floor(p_uv));
	vec2 cell_f = fract(p_uv);
	float berm = 1.0 - smoothstep(0.04, 0.11, min(min(cell_f.x, 1.0 - cell_f.x), min(cell_f.y, 1.0 - cell_f.y)));
	float shoot_rows = smoothstep(0.35, 0.75, sin(world_pos.x * 3.8 + world_pos.z * 0.8) * 0.5 + 0.5);
	// Sky-reflecting water shimmer between green rice shoots!
	vec3 paddy_water = vec3(0.56, 0.74, 0.72);
	vec3 paddy_shoot = mix(vec3(0.42, 0.60, 0.28), vec3(0.58, 0.70, 0.32), cell_id);
	vec3 paddy_col = mix(paddy_water, paddy_shoot, 0.42 + shoot_rows * 0.42);
	paddy_col = mix(paddy_col, vec3(0.60, 0.62, 0.34), berm * 0.82);
	c_grass = mix(c_grass, paddy_col, far_paddy * 0.84);

	// Soft distant misty olive-sage hillside tint on outer mountain ring
	float far_hill = smoothstep(38.0, 56.0, length(world_pos.xz));
	c_grass = mix(c_grass, vec3(0.38, 0.52, 0.36) * mix(0.88, 1.08, macro_n), far_hill * 0.85);

	c_stone *= mix(0.92, 1.04, micro_n);

	// 4-Season watercolor palette shift
	if (season_idx == 0) {
		c_grass = mix(c_grass, c_grass * vec3(1.04, 1.06, 0.90), 0.45);
	} else if (season_idx == 2) {
		c_grass = mix(c_grass, vec3(c_grass.g * 1.18, c_grass.g * 0.80, c_grass.b * 0.36), 0.72);
	} else if (season_idx == 3) {
		float snow_mask = smoothstep(0.24, 0.66, macro_n);
		c_grass = mix(c_grass * vec3(0.80, 0.86, 0.94), vec3(0.82, 0.86, 0.92), 0.58 + snow_mask * 0.24);
		c_stone = mix(c_stone, vec3(0.80, 0.84, 0.90), 0.30 * snow_mask);
	}

	vec3 albedo = c_grass * w_grass + c_stone * w_stone + c_dirt * w_dirt + c_mud * w_mud;

	// Warm dappled golden-olive summer leaf shade under giant camphor tree & weeping willows!
	float d_camphor = length(world_pos.xz - vec2(-4.4, -2.6));
	float d_willow1 = length(world_pos.xz - vec2(6.6, 9.6));
	float d_willow2 = length(world_pos.xz - vec2(6.8, -9.6));
	float canopy_zone = clamp(
		(1.0 - smoothstep(2.6, 10.2, d_camphor)) * 0.90 +
		(1.0 - smoothstep(2.0, 6.8, d_willow1)) * 0.70 +
		(1.0 - smoothstep(2.0, 6.8, d_willow2)) * 0.70,
		0.0, 1.0
	);
	float leaf_gobo = vnoise(world_pos.xz * 1.45 + vec2(sin(TIME * 0.48) * 0.12, cos(TIME * 0.40) * 0.10));
	float dapple = smoothstep(0.28, 0.70, leaf_gobo);
	albedo *= mix(1.0, mix(0.70, 1.05, dapple), canopy_zone * 0.74);

	// Grounded ambient occlusion along farmhouse plinth & porch steps
	float house_x = 1.0 - smoothstep(4.8, 7.6, abs(world_pos.x - 0.2));
	float house_z = 1.0 - smoothstep(2.0, 4.8, abs(world_pos.z + 6.0));
	albedo *= mix(1.0, 0.80, house_x * house_z * 0.68);

	albedo *= mix(1.0, 0.78, wetness);

	vec3 n_g = texture(tex_grass_n, uv_g1).rgb;
	vec3 n_s = texture(tex_stone_n, uv_s).rgb;
	vec3 n_d = texture(tex_dirt_n,  uv_d).rgb;
	vec3 n_m = texture(tex_soil_n,  uv_m).rgb;

	ALBEDO = albedo;
	NORMAL_MAP = normalize(n_g * w_grass + n_s * w_stone + n_d * w_dirt + n_m * w_mud);
	NORMAL_MAP_DEPTH = 0.44;
	ROUGHNESS = mix(0.94, 0.42, wetness);
	SPECULAR = mix(0.05, 0.28, wetness);
}

void light() {
	const float INV_PI = 0.31830988;
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.22, 0.72, ndl) * ATTENUATION;
	vec3 shadow_col = vec3(0.20, 0.24, 0.22) * (1.0 - lit);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * INV_PI * (lit * 0.86 + shadow_col);
}
