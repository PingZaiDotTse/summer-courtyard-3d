class_name MaterialLib3D
extends RefCounted

var surface_shader: Shader
var foliage_shader: Shader
var terrain_shader: Shader
var water_shader: Shader
var sky_shader: Shader

var mats: Dictionary = {}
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
	surface_shader = load("res://shaders/ghibli_surface_3d.gdshader")
	foliage_shader = load("res://shaders/ghibli_foliage_card.gdshader")
	terrain_shader = load("res://shaders/ghibli_terrain.gdshader")
	water_shader   = load("res://shaders/ghibli_water_3d.gdshader")
	sky_shader     = load("res://shaders/ghibli_sky.gdshader")
	_build_all_materials()

func _tex(fname: String) -> Texture2D:
	return load("res://assets/textures3d/" + fname) as Texture2D

func _surf(albedo_file: String, normal_file: String = "", tint: Color = Color.WHITE, uv_sc: float = 1.0, rough: float = 0.82, metal: float = 0.0, emit_col: Color = Color.BLACK, emit_str: float = 0.0) -> ShaderMaterial:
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
	return m

func make_foliage_card_mat(card_file: String, anchor_mode: int, wind_str: float = 0.14, tint: Color = Color.WHITE) -> ShaderMaterial:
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
	# 1. Architecture & Props hand-painted PBR materials (mapped directly to Blender material names!)
	mats["mat_wall"]        = _surf("tex_white_wall.jpg", "tex_white_wall_normal.png", Color(1.0, 0.99, 0.96), 1.0, 0.90)
	mats["mat_roof"]        = _surf("tex_roof_tiles.jpg", "tex_roof_tiles_normal.png", Color(0.96, 0.98, 1.0), 1.0, 0.78)
	mats["mat_wood"]        = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(1.0, 0.96, 0.90), 1.0, 0.80)
	mats["mat_dark_wood"]   = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.56, 0.42, 0.30), 1.0, 0.82)
	mats["mat_stone"]       = _surf("tex_carved_stone.jpg", "tex_carved_stone_normal.png", Color(1.0, 0.98, 0.94), 1.0, 0.88)
	mats["mat_bark"]        = _surf("tex_tree_bark.jpg", "tex_tree_bark_normal.png", Color(1.0, 0.98, 0.95), 1.0, 0.92)
	mats["mat_bamboo"]      = _surf("tex_woven_bamboo.jpg", "tex_woven_bamboo_normal.png", Color(1.0, 0.98, 0.92), 1.0, 0.78)
	mats["mat_bamboo_pole"] = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.92, 0.84, 0.56), 1.0, 0.78)
	mats["mat_rope"]        = _surf("tex_woven_bamboo.jpg", "", Color(0.88, 0.80, 0.62), 1.5, 0.90)
	mats["mat_brick"]       = _surf("tex_carved_stone.jpg", "tex_carved_stone_normal.png", Color(0.76, 0.54, 0.44), 1.2, 0.90)
	mats["mat_soil"]        = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(1.0, 0.98, 0.96), 1.0, 0.95)
	mats["mat_watermelon"]  = _surf("tex_watermelon.jpg", "", Color.WHITE, 1.0, 0.42)

	# Glowing glass & lanterns (intensity animated dynamically by time_hours!)
	window_mat = _surf("", "", Color(0.24, 0.36, 0.46), 1.0, 0.22, 0.10, Color(1.0, 0.78, 0.38), 0.15)
	lantern_mat = _surf("", "", Color(1.0, 0.90, 0.68), 1.0, 0.45, 0.0, Color(1.0, 0.72, 0.28), 0.45)
	headlight_mat = _surf("", "", Color(1.0, 0.97, 0.84), 1.0, 0.18, 0.0, Color(1.0, 0.92, 0.62), 0.35)
	mats["mat_window_glass"] = window_mat
	mats["mat_lantern_glow"] = lantern_mat
	mats["mat_headlight"]    = headlight_mat

	# Character & White Cat Hand-Painted Face Decals + Deep Black Scooter!
	mats["mat_face_hero"]    = _surf("face_hero.jpg", "", Color(0.96, 0.92, 0.88), 1.0, 0.82)
	mats["mat_face_cat"]     = _surf("face_cat.jpg", "", Color(0.98, 0.97, 0.95), 1.0, 0.82)
	mats["mat_face_grandma"] = _surf("face_grandma.jpg", "", Color(0.96, 0.92, 0.88), 1.0, 0.82)
	mats["mat_face_npc"]     = _surf("face_npc.jpg", "", Color(0.96, 0.92, 0.88), 1.0, 0.82)
	mats["mat_scooter_black"] = _surf("", "", Color(0.10, 0.11, 0.13), 1.0, 0.42, 0.18)

	# Garden soil dry & wet variants
	soil_dry_mat = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.92, 0.84, 0.76), 1.8, 0.94)
	soil_wet_mat = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.52, 0.42, 0.34), 1.8, 0.48)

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
						var sm := orig.duplicate() as StandardMaterial3D
						sm.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
						sm.albedo_color = Color(sm.albedo_color.r * 0.78, sm.albedo_color.g * 0.78, sm.albedo_color.b * 0.78, sm.albedo_color.a)
						sm.metallic_specular = 0.22
						sm.roughness = maxf(sm.roughness, 0.52)
						mi.set_surface_override_material(i, sm)
	for c in root.get_children():
		apply_materials_to_glb(c)

func update_season_and_weather(season_idx: int, is_rain: bool) -> void:
	terrain_mat.set_shader_parameter("season_idx", season_idx)
	terrain_mat.set_shader_parameter("wetness", 0.72 if (is_rain and season_idx != 3) else 0.0)
	for fm in foliage_mats:
		fm.set_shader_parameter("season_idx", season_idx)

func update_night_glow(glow_factor: float, scooter_on: bool) -> void:
	window_mat.set_shader_parameter("emit_strength", lerpf(0.08, 2.25, glow_factor))
	lantern_mat.set_shader_parameter("emit_strength", lerpf(0.28, 2.80, glow_factor))
	headlight_mat.set_shader_parameter("emit_strength", 2.8 if (scooter_on and glow_factor > 0.25) else 0.25)
