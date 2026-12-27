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
	// COLOR.r = stone courtyard, COLOR.g = dirt road, COLOR.b = pond mud / paddy bank, remainder = lush grass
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

	vec2 uv_g = world_pos.xz * 0.24;
	vec2 uv_s = world_pos.xz * 0.34;
	vec2 uv_d = world_pos.xz * 0.26;
	vec2 uv_m = world_pos.xz * 0.28;

	vec3 c_grass = texture(tex_grass, uv_g).rgb * 0.74;
	vec3 c_stone = texture(tex_stone, uv_s).rgb * 0.72;
	vec3 c_dirt  = texture(tex_dirt,  uv_d).rgb * 0.76;
	vec3 c_mud   = texture(tex_soil,  uv_m).rgb * vec3(0.68, 0.72, 0.66);

	// Macro painterly sunlit patches across the meadow so huge terrain never looks tiled!
	float macro_n = vnoise(world_pos.xz * 0.055);
	c_grass *= mix(vec3(0.84, 0.94, 0.82), vec3(1.06, 1.04, 0.84), macro_n);

	// 4-Season grass & hillside transformation
	if (season_idx == 0) {
		c_grass = mix(c_grass, c_grass * vec3(1.06, 1.10, 0.94), 0.55);
	} else if (season_idx == 2) {
		c_grass = mix(c_grass, vec3(c_grass.g * 1.24, c_grass.g * 0.80, c_grass.b * 0.42), 0.76);
	} else if (season_idx == 3) {
		float snow_mask = smoothstep(0.28, 0.68, macro_n);
		c_grass = mix(c_grass * vec3(0.80, 0.86, 0.94), vec3(0.76, 0.82, 0.88), 0.58 + snow_mask * 0.22);
		c_stone = mix(c_stone, vec3(0.76, 0.80, 0.86), 0.30 * snow_mask);
	}

	vec3 albedo = c_grass * w_grass + c_stone * w_stone + c_dirt * w_dirt + c_mud * w_mud;
	albedo *= mix(1.0, 0.78, wetness);

	vec3 n_g = texture(tex_grass_n, uv_g).rgb;
	vec3 n_s = texture(tex_stone_n, uv_s).rgb;
	vec3 n_d = texture(tex_dirt_n,  uv_d).rgb;
	vec3 n_m = texture(tex_soil_n,  uv_m).rgb;

	ALBEDO = albedo;
	NORMAL_MAP = normalize(n_g * w_grass + n_s * w_stone + n_d * w_dirt + n_m * w_mud);
	NORMAL_MAP_DEPTH = 0.78;
	ROUGHNESS = mix(0.95, 0.48, wetness);
	SPECULAR = mix(0.06, 0.32, wetness);
}
