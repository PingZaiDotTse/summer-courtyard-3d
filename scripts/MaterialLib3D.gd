class_name MaterialLib3D
extends RefCounted

var surface_shader: Shader
var foliage_shader: Shader
var terrain_shader: Shader
var water_shader: Shader
var sky_shader: Shader
var contact_shadow_shader: Shader

var mats: Dictionary = {}
var _solid_cache: Dictionary = {}
var _shadow_mat_cache: Dictionary = {}
var foliage_mats: Array[ShaderMaterial] = []
var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var window_mat: ShaderMaterial
var lantern_mat: ShaderMaterial
var headlight_mat: ShaderMaterial
var soil_dry_mat: ShaderMaterial
var soil_wet_mat: ShaderMaterial

func _init() -> void:
	surface_shader        = load("res://shaders/ghibli_surface_3d.gdshader")
	foliage_shader        = load("res://shaders/ghibli_foliage_card.gdshader")
	terrain_shader        = load("res://shaders/ghibli_terrain.gdshader")
	water_shader          = load("res://shaders/ghibli_water_3d.gdshader")
	sky_shader            = load("res://shaders/ghibli_sky.gdshader")
	contact_shadow_shader = load("res://shaders/contact_shadow.gdshader")
	_build_all_materials()

func _tex(fname: String) -> Texture2D:
	return load("res://assets/textures3d/" + fname) as Texture2D

func _surf(albedo_file: String, normal_file: String = "", tint: Color = Color.WHITE, uv_sc: float = 1.0, rough: float = 0.82, metal: float = 0.0, emit_col: Color = Color.BLACK, emit_str: float = 0.0, rim: float = 0.08, ground_ao: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = surface_shader
	if albedo_file != "":
		m.set_shader_parameter("albedo_tex", _tex(albedo_file))
		m.set_shader_parameter("use_albedo_tex", true)
	else:
		m.set_shader_parameter("use_albedo_tex", false)
	if normal_file != "":
		m.set_shader_parameter("normal_tex", _tex(normal_file))
		m.set_shader_parameter("use_normal_tex", true)
	else:
		m.set_shader_parameter("use_normal_tex", false)
	m.set_shader_parameter("tint_color", tint)
	m.set_shader_parameter("uv_scale", uv_sc)
	m.set_shader_parameter("rough_val", rough)
	m.set_shader_parameter("metal_val", metal)
	m.set_shader_parameter("emit_color", Vector3(emit_col.r, emit_col.g, emit_col.b))
	m.set_shader_parameter("emit_strength", emit_str)
	m.set_shader_parameter("rim_boost", rim)
	m.set_shader_parameter("ground_ao", ground_ao)
	return m

func make_contact_shadow_mat(alpha: float = 0.42) -> ShaderMaterial:
	var key := int(round(alpha * 100.0))
	if _shadow_mat_cache.has(key):
		return _shadow_mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = contact_shadow_shader
	m.set_shader_parameter("shadow_tint", Color(0.11, 0.15, 0.11))
	m.set_shader_parameter("shadow_alpha", alpha)
	_shadow_mat_cache[key] = m
	return m

func make_foliage_card_mat(card_file: String, anchor_mode: int, wind_str: float = 0.13, tint: Color = Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = foliage_shader
	m.set_shader_parameter("card_tex", _tex(card_file))
	m.set_shader_parameter("tint_color", tint)
	m.set_shader_parameter("anchor_mode", anchor_mode)
	m.set_shader_parameter("wind_strength", wind_str)
	m.set_shader_parameter("season_idx", GameState.season_idx)
	foliage_mats.append(m)
	return m

func _build_all_materials() -> void:
	# 1. Architecture & Props calibrated directly to photo-1.jpg's warm film watercolor palette (zero blown-out whites!)
	mats["mat_wall"]        = _surf("tex_white_wall.jpg", "tex_white_wall_normal.png", Color(0.95, 0.94, 0.90), 1.0, 0.90, 0.0, Color.BLACK, 0.0, 0.06, 0.24)
	mats["mat_roof"]        = _surf("tex_roof_tiles.jpg", "tex_roof_tiles_normal.png", Color(0.84, 0.88, 0.90), 1.0, 0.78, 0.0, Color.BLACK, 0.0, 0.08, 0.0)
	mats["mat_wood"]        = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.82, 0.73, 0.59), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.07, 0.18)
	mats["mat_dark_wood"]   = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.52, 0.39, 0.27), 1.0, 0.84, 0.0, Color.BLACK, 0.0, 0.06, 0.18)
	mats["mat_stone"]       = _surf("tex_carved_stone.jpg", "tex_carved_stone_normal.png", Color(0.84, 0.81, 0.74), 1.0, 0.88, 0.0, Color.BLACK, 0.0, 0.07, 0.16)
	mats["mat_bark"]        = _surf("tex_tree_bark.jpg", "tex_tree_bark_normal.png", Color(0.92, 0.84, 0.74), 1.0, 0.92, 0.0, Color.BLACK, 0.0, 0.06, 0.18)
	mats["mat_bamboo"]      = _surf("tex_woven_bamboo.jpg", "tex_woven_bamboo_normal.png", Color(0.84, 0.78, 0.64), 1.0, 0.80, 0.0, Color.BLACK, 0.0, 0.08, 0.12)
	mats["mat_bamboo_pole"] = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.80, 0.72, 0.48), 1.0, 0.78, 0.0, Color.BLACK, 0.0, 0.08, 0.16)
	mats["mat_rope"]        = _surf("tex_woven_bamboo.jpg", "", Color(0.78, 0.70, 0.54), 1.5, 0.90)
	mats["mat_brick"]       = _surf("tex_carved_stone.jpg", "tex_carved_stone_normal.png", Color(0.72, 0.50, 0.38), 1.2, 0.90, 0.0, Color.BLACK, 0.0, 0.06, 0.22)
	mats["mat_soil"]        = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.76, 0.68, 0.58), 1.0, 0.95, 0.0, Color.BLACK, 0.0, 0.04, 0.0)
	mats["mat_watermelon"]  = _surf("tex_watermelon.jpg", "", Color(0.88, 0.86, 0.82), 1.0, 0.46, 0.0, Color.BLACK, 0.0, 0.12, 0.0)

	# Authentic dark recessed interior windows in daytime (zero cartoon cyan glare!), warm amber glow at dusk/night!
	window_mat = _surf("", "", Color(0.11, 0.16, 0.15), 1.0, 0.18, 0.10, Color(1.0, 0.74, 0.34), 0.0, 0.10)
	lantern_mat = _surf("", "", Color(0.88, 0.80, 0.62), 1.0, 0.50, 0.0, Color(1.0, 0.74, 0.30), 0.12, 0.10)
	headlight_mat = _surf("", "", Color(0.86, 0.84, 0.76), 1.0, 0.24, 0.0, Color(1.0, 0.88, 0.58), 0.10, 0.12)
	mats["mat_window_glass"] = window_mat
	mats["mat_lantern_glow"] = lantern_mat
	mats["mat_headlight"]    = headlight_mat

	# Warm organic peach-bisque skin & warm soft cream cat fur (zero stark white blowout!)
	mats["mat_face_hero"]    = _surf("face_hero.jpg", "", Color(0.98, 0.95, 0.92), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.10)
	mats["mat_face_cat"]     = _surf("face_cat.jpg", "", Color(0.96, 0.95, 0.92), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.12)
	mats["mat_face_grandma"] = _surf("face_grandma.jpg", "", Color(0.98, 0.95, 0.92), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.10)
	mats["mat_face_npc"]     = _surf("face_npc.jpg", "", Color(0.96, 0.92, 0.88), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.10)
	mats["mat_scooter_black"] = _surf("", "", Color(0.16, 0.17, 0.19), 1.0, 0.42, 0.18, Color.BLACK, 0.0, 0.18)

	# Rich organic garden soil dry & wet variants
	soil_dry_mat = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.72, 0.62, 0.50), 1.8, 0.95, 0.0, Color.BLACK, 0.0, 0.04)
	soil_wet_mat = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.42, 0.34, 0.25), 1.8, 0.48, 0.0, Color.BLACK, 0.0, 0.06)

	# Terrain 4-layer splatting ShaderMaterial
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = terrain_shader
	terrain_mat.set_shader_parameter("tex_grass", _tex("tex_grass.jpg"))
	terrain_mat.set_shader_parameter("tex_grass_n", _tex("tex_grass_normal.png"))
	terrain_mat.set_shader_parameter("tex_stone", _tex("tex_courtyard_stone.jpg"))
	terrain_mat.set_shader_parameter("tex_stone_n", _tex("tex_courtyard_stone_normal.png"))
	terrain_mat.set_shader_parameter("tex_dirt", _tex("tex_dirt_path.jpg"))
	terrain_mat.set_shader_parameter("tex_dirt_n", _tex("tex_dirt_path_normal.png"))
	terrain_mat.set_shader_parameter("tex_soil", _tex("tex_garden_soil.jpg"))
	terrain_mat.set_shader_parameter("tex_soil_n", _tex("tex_garden_soil_normal.png"))

	# Water & Sky ShaderMaterials
	water_mat = ShaderMaterial.new()
	water_mat.shader = water_shader

	sky_mat = ShaderMaterial.new()
	sky_mat.shader = sky_shader

func _get_styled_solid(orig: StandardMaterial3D) -> ShaderMaterial:
	var c := orig.albedo_color
	# Film-calibrated natural watercolor tone mapping (eliminates neon plastic barrels/crops & blinding whites!)
	var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var desat := Color(
		lerpf(lum, c.r, 0.74),
		lerpf(lum, c.g, 0.74),
		lerpf(lum, c.b, 0.74),
		1.0
	)
	var max_ch := maxf(c.r, maxf(c.g, c.b))
	var min_ch := minf(c.r, minf(c.g, c.b))
	# Weather electric-blue plastic barrels/buckets into photo-1.jpg dusty slate-blue!
	if c.b > 0.52 and c.b > c.r * 1.75 and c.b > c.g * 1.15:
		desat = Color(0.24, 0.39, 0.44, 1.0)
	# Warm pure-white shirts, cat fur & eggs into organic sunlit ivory/cream!
	elif lum > 0.84 and (max_ch - min_ch) < 0.14:
		desat = Color(0.84, 0.80, 0.74, 1.0)
	# Deepen bright mint-green vegetables/crops into grounded garden foliage greens matching photo-1.jpg!
	elif c.g > 0.52 and c.g > c.r * 1.18 and c.g > c.b * 1.15:
		desat = Color(desat.r * 0.76, desat.g * 0.76, desat.b * 0.62, 1.0)
	# Warm harsh skin tones slightly so faces & limbs blend seamlessly with face decals
	elif c.r > 0.78 and c.g > 0.62 and c.b > 0.48 and c.r > c.b * 1.15:
		desat = Color(0.84, 0.71, 0.60, 1.0)

	var styled_col := Color(
		clampf(desat.r * 0.88, 0.04, 0.82),
		clampf(desat.g * 0.87, 0.04, 0.80),
		clampf(desat.b * 0.83, 0.04, 0.76),
		1.0
	)
	var key := "%d_%d_%d_%d" % [int(styled_col.r * 255), int(styled_col.g * 255), int(styled_col.b * 255), int(orig.roughness * 100)]
	if _solid_cache.has(key):
		return _solid_cache[key]
	var m := _surf("", "", styled_col, 1.0, maxf(orig.roughness, 0.68), orig.metallic, Color.BLACK, 0.0, 0.09, 0.0)
	_solid_cache[key] = m
	return m

func apply_materials_to_glb(root: Node) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.mesh:
			var sc := mi.mesh.get_surface_count()
			for i in range(sc):
				var orig := mi.mesh.surface_get_material(i)
				if orig and orig.resource_name != "":
					var mname := orig.resource_name
					var dot := mname.find(".")
					if dot != -1:
						mname = mname.substr(0, dot)
					if mats.has(mname):
						mi.set_surface_override_material(i, mats[mname])
					elif orig is StandardMaterial3D:
						mi.set_surface_override_material(i, _get_styled_solid(orig as StandardMaterial3D))
	for c in root.get_children():
		apply_materials_to_glb(c)

func update_season_and_weather(season_idx: int, is_rain: bool) -> void:
	terrain_mat.set_shader_parameter("season_idx", season_idx)
	terrain_mat.set_shader_parameter("wetness", 0.72 if (is_rain and season_idx != 3) else 0.0)
	for fm in foliage_mats:
		fm.set_shader_parameter("season_idx", season_idx)

func update_night_glow(glow_factor: float, scooter_on: bool) -> void:
	window_mat.set_shader_parameter("emit_strength", lerpf(0.0, 2.20, glow_factor))
	lantern_mat.set_shader_parameter("emit_strength", lerpf(0.08, 2.65, glow_factor))
	headlight_mat.set_shader_parameter("emit_strength", 2.6 if (scooter_on and glow_factor > 0.25) else 0.08)
