class_name MaterialLib3D
extends RefCounted

var surface_shader: Shader
var ink_outline_shader: Shader
var foliage_shader: Shader
var terrain_shader: Shader
var water_shader: Shader
var sky_shader: Shader
var contact_shadow_shader: Shader

var ink_mat_arch: ShaderMaterial
var ink_mat_char: ShaderMaterial

var mats: Dictionary = {}
var _solid_cache: Dictionary = {}
var _shadow_mat_cache: Dictionary = {}
var foliage_mats: Array[ShaderMaterial] = []
var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var window_mat: ShaderMaterial
var lattice_mat: ShaderMaterial
var lantern_mat: ShaderMaterial
var headlight_mat: ShaderMaterial
var soil_dry_mat: ShaderMaterial
var soil_wet_mat: ShaderMaterial
var cloud_card_mat: StandardMaterial3D

func _init() -> void:
	surface_shader        = load("res://shaders/ghibli_surface_3d.gdshader")
	ink_outline_shader    = load("res://shaders/ink_outline.gdshader")
	foliage_shader        = load("res://shaders/ghibli_foliage_card.gdshader")
	terrain_shader        = load("res://shaders/ghibli_terrain.gdshader")
	water_shader          = load("res://shaders/ghibli_water_3d.gdshader")
	sky_shader            = load("res://shaders/ghibli_sky.gdshader")
	contact_shadow_shader = load("res://shaders/contact_shadow.gdshader")

	# Delicate Style-4 warm sepia-brown 3D ink outline passes!
	ink_mat_arch = ShaderMaterial.new()
	ink_mat_arch.shader = ink_outline_shader
	ink_mat_arch.set_shader_parameter("ink_color", Color(0.22, 0.16, 0.11))
	ink_mat_arch.set_shader_parameter("outline_scale", 0.0014)
	ink_mat_arch.set_shader_parameter("min_width", 0.005)
	ink_mat_arch.set_shader_parameter("max_width", 0.017)

	ink_mat_char = ShaderMaterial.new()
	ink_mat_char.shader = ink_outline_shader
	ink_mat_char.set_shader_parameter("ink_color", Color(0.24, 0.16, 0.11))
	ink_mat_char.set_shader_parameter("outline_scale", 0.0011)
	ink_mat_char.set_shader_parameter("min_width", 0.004)
	ink_mat_char.set_shader_parameter("max_width", 0.012)

	_build_all_materials()

func _tex(fname: String) -> Texture2D:
	return load("res://assets/textures3d/" + fname) as Texture2D

func _surf(albedo_file: String, normal_file: String = "", tint: Color = Color.WHITE, uv_sc: float = 1.0, rough: float = 0.84, metal: float = 0.0, emit_col: Color = Color.BLACK, emit_str: float = 0.0, rim: float = 0.10, ground_ao: float = 0.0, ink_pass: ShaderMaterial = null) -> ShaderMaterial:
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
	if ink_pass != null:
		m.next_pass = ink_pass
	return m

func make_contact_shadow_mat(alpha: float = 0.42) -> ShaderMaterial:
	var key := int(round(alpha * 100.0))
	if _shadow_mat_cache.has(key):
		return _shadow_mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = contact_shadow_shader
	m.set_shader_parameter("shadow_tint", Color(0.14, 0.15, 0.10))
	m.set_shader_parameter("shadow_alpha", alpha)
	_shadow_mat_cache[key] = m
	return m

func make_foliage_card_mat(card_file: String, anchor_mode: int, wind_str: float = 0.11, tint: Color = Color.WHITE) -> ShaderMaterial:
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
	# 1. Style-4 Hand-Painted Jiangnan Architecture & Props (with delicate warm sepia 3D ink contours!)
	mats["mat_wall"]        = _surf("tex_white_wall.jpg", "tex_white_wall_normal.png", Color(0.96, 0.94, 0.88), 1.0, 0.90, 0.0, Color.BLACK, 0.0, 0.07, 0.22, ink_mat_arch)
	mats["mat_roof"]        = _surf("tex_roof_tiles.jpg", "tex_roof_tiles_normal.png", Color(0.92, 0.92, 0.90), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.08, 0.0, ink_mat_arch)
	mats["mat_wood"]        = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.94, 0.86, 0.74), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.08, 0.16, ink_mat_arch)
	mats["mat_dark_wood"]   = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.62, 0.48, 0.34), 1.0, 0.84, 0.0, Color.BLACK, 0.0, 0.06, 0.16, ink_mat_arch)
	mats["mat_stone"]          = _surf("tex_carved_stone.jpg", "tex_carved_stone_normal.png", Color(0.90, 0.87, 0.78), 1.0, 0.88, 0.0, Color.BLACK, 0.0, 0.07, 0.18, ink_mat_arch)
	mats["mat_bluestone_top"]  = _surf("tex_bluestone.jpg", "tex_bluestone_normal.png", Color(0.95, 0.96, 0.98), 0.85, 0.72, 0.0, Color.BLACK, 0.0, 0.14, 0.08, ink_mat_arch)
	mats["mat_bluestone_base"] = _surf("tex_bluestone.jpg", "tex_bluestone_normal.png", Color(0.68, 0.71, 0.75), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.08, 0.34, ink_mat_arch)
	mats["mat_cobble"]         = _surf("tex_cobble_wall.jpg", "tex_cobble_wall_normal.png", Color(0.90, 0.86, 0.78), 1.0, 0.90, 0.0, Color.BLACK, 0.0, 0.06, 0.22, ink_mat_arch)
	mats["mat_bark"]        = _surf("tex_tree_bark.jpg", "tex_tree_bark_normal.png", Color(0.96, 0.88, 0.76), 1.0, 0.92, 0.0, Color.BLACK, 0.0, 0.06, 0.18, ink_mat_arch)
	mats["mat_bamboo"]      = _surf("tex_woven_bamboo.jpg", "tex_woven_bamboo_normal.png", Color(0.92, 0.86, 0.70), 1.0, 0.80, 0.0, Color.BLACK, 0.0, 0.08, 0.10, ink_mat_char)
	mats["mat_bamboo_pole"] = _surf("tex_wood_planks.jpg", "tex_wood_planks_normal.png", Color(0.86, 0.78, 0.54), 1.0, 0.78, 0.0, Color.BLACK, 0.0, 0.08, 0.14, ink_mat_char)
	mats["mat_rope"]        = _surf("tex_woven_bamboo.jpg", "", Color(0.84, 0.76, 0.58), 1.5, 0.90, 0.0, Color.BLACK, 0.0, 0.06, 0.0, ink_mat_char)
	mats["mat_brick"]       = _surf("tex_cobble_wall.jpg", "tex_cobble_wall_normal.png", Color(0.84, 0.60, 0.44), 1.2, 0.90, 0.0, Color.BLACK, 0.0, 0.06, 0.20, ink_mat_arch)
	mats["mat_soil"]        = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.82, 0.74, 0.64), 1.0, 0.95, 0.0, Color.BLACK, 0.0, 0.04)
	mats["mat_watermelon"]  = _surf("tex_watermelon.jpg", "", Color(0.90, 0.88, 0.82), 1.0, 0.42, 0.0, Color.BLACK, 0.0, 0.12, 0.0, ink_mat_char)

	# High-Detail v6.1 Hand-Painted Gourmet Food, Porcelain, Dried Fish, Botanical Leaf & Glazed Ceramic Materials!
	mats["mat_porcelain_blue"]   = _surf("tex_porcelain_blue.jpg", "", Color(0.98, 0.98, 0.96), 1.0, 0.24, 0.0, Color.BLACK, 0.0, 0.14, 0.0, ink_mat_char)
	mats["mat_watermelon_slice"] = _surf("tex_watermelon_slice.jpg", "", Color(0.98, 0.96, 0.94), 1.0, 0.26, 0.0, Color.BLACK, 0.0, 0.14, 0.0, ink_mat_char)
	mats["mat_scallion_pancake"] = _surf("tex_scallion_pancake.jpg", "", Color(0.98, 0.94, 0.88), 1.0, 0.40, 0.0, Color.BLACK, 0.0, 0.12, 0.0, ink_mat_char)
	mats["mat_dried_fish"]       = _surf("tex_dried_fish.jpg", "", Color(0.96, 0.92, 0.84), 1.0, 0.56, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	mats["mat_leaf_bokchoy"]     = _surf("tex_leaf_bokchoy.jpg", "", Color(0.96, 0.96, 0.90), 1.0, 0.68, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	mats["mat_leaf_cabbage"]     = _surf("tex_leaf_cabbage.jpg", "", Color(0.96, 0.96, 0.90), 1.0, 0.72, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	mats["mat_leaf_vine"]        = _surf("tex_leaf_vine.jpg", "", Color(0.94, 0.94, 0.86), 1.0, 0.74, 0.0, Color.BLACK, 0.0, 0.08, 0.0, ink_mat_char)
	mats["mat_ceramic_glaze"]    = _surf("tex_ceramic_glaze.jpg", "", Color(0.95, 0.90, 0.84), 1.0, 0.30, 0.04, Color.BLACK, 0.0, 0.14, 0.0, ink_mat_char)
	mats["mat_ember_glow"]       = _surf("", "", Color(1.0, 0.44, 0.12), 1.0, 0.45, 0.0, Color(1.0, 0.38, 0.08), 2.4, 0.0)

	# Carved Traditional Wooden Lattice Windows + Cozy Shaded Interior Glass (glows golden amber at dusk & night!)
	lattice_mat = _surf("tex_window_lattice.jpg", "tex_window_lattice_normal.png", Color(0.94, 0.88, 0.78), 1.0, 0.76, 0.0, Color(1.0, 0.74, 0.34), 0.0, 0.08, 0.0, ink_mat_char)
	window_mat  = _surf("", "", Color(0.16, 0.13, 0.10), 1.0, 0.22, 0.08, Color(1.0, 0.74, 0.34), 0.0, 0.08)
	lantern_mat = _surf("", "", Color(0.92, 0.84, 0.64), 1.0, 0.50, 0.0, Color(1.0, 0.74, 0.30), 0.12, 0.10, 0.0, ink_mat_char)
	headlight_mat = _surf("", "", Color(0.88, 0.86, 0.76), 1.0, 0.24, 0.0, Color(1.0, 0.88, 0.58), 0.10, 0.12)
	mats["mat_window_lattice"] = lattice_mat
	mats["mat_window_glass"]   = window_mat
	mats["mat_lantern_glow"]   = lantern_mat
	mats["mat_headlight"]      = headlight_mat

	# Style-4 Warm Anime-Storybook Cast Face Decals (matched directly to sculpted skin & cream cat fur!)
	mats["mat_face_hero"]    = _surf("face_hero.jpg", "", Color(0.98, 0.96, 0.94), 1.0, 0.80, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	mats["mat_face_cat"]     = _surf("face_cat.jpg", "", Color(0.98, 0.97, 0.95), 1.0, 0.80, 0.0, Color.BLACK, 0.0, 0.12, 0.0, ink_mat_char)
	mats["mat_face_grandma"] = _surf("face_grandma.jpg", "", Color(0.98, 0.96, 0.94), 1.0, 0.80, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	mats["mat_face_npc"]     = _surf("face_npc.jpg", "", Color(0.98, 0.96, 0.94), 1.0, 0.80, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	mats["mat_scooter_black"] = _surf("", "", Color(0.18, 0.19, 0.21), 1.0, 0.42, 0.18, Color.BLACK, 0.0, 0.18, 0.0, ink_mat_char)

	# Rich organic garden soil dry & wet variants
	soil_dry_mat = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.84, 0.74, 0.60), 1.8, 0.95, 0.0, Color.BLACK, 0.0, 0.04)
	soil_wet_mat = _surf("tex_garden_soil.jpg", "tex_garden_soil_normal.png", Color(0.48, 0.38, 0.28), 1.8, 0.48, 0.0, Color.BLACK, 0.0, 0.06)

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

	# Towering Hand-Painted Style-4 Horizon Cumulus Cloud Billboards!
	cloud_card_mat = StandardMaterial3D.new()
	cloud_card_mat.albedo_texture = _tex("card_cumulus_cloud.png")
	cloud_card_mat.albedo_color = Color(0.98, 0.95, 0.88, 0.94)
	cloud_card_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_card_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_card_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloud_card_mat.disable_fog = true

var _no_outline_cache: Dictionary = {}

func _get_no_outline_variant(m: ShaderMaterial) -> ShaderMaterial:
	if m == null or m.next_pass == null:
		return m
	var id := m.get_instance_id()
	if _no_outline_cache.has(id):
		return _no_outline_cache[id]
	var dup := m.duplicate(false) as ShaderMaterial
	dup.next_pass = null
	_no_outline_cache[id] = dup
	return dup

func _get_styled_solid(orig: StandardMaterial3D, use_outline: bool = true) -> ShaderMaterial:
	var c := orig.albedo_color
	var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var desat := Color(
		lerpf(lum, c.r, 0.82),
		lerpf(lum, c.g, 0.82),
		lerpf(lum, c.b, 0.82),
		1.0
	)
	var max_ch := maxf(c.r, maxf(c.g, c.b))
	var min_ch := minf(c.r, minf(c.g, c.b))
	if c.b > 0.52 and c.b > c.r * 1.75 and c.b > c.g * 1.15:
		desat = Color(0.24, 0.39, 0.46, 1.0)
	elif lum > 0.86 and (max_ch - min_ch) < 0.12:
		desat = Color(0.90, 0.87, 0.81, 1.0)
	var styled_col := Color(
		clampf(desat.r * 0.94, 0.05, 0.88),
		clampf(desat.g * 0.93, 0.05, 0.86),
		clampf(desat.b * 0.89, 0.05, 0.82),
		1.0
	)
	var key := "%d_%d_%d_%d_%d" % [int(styled_col.r * 255), int(styled_col.g * 255), int(styled_col.b * 255), int(orig.roughness * 100), 1 if use_outline else 0]
	if _solid_cache.has(key):
		return _solid_cache[key]
	var m := _surf("", "", styled_col, 1.0, maxf(orig.roughness, 0.70), orig.metallic, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char if use_outline else null)
	_solid_cache[key] = m
	return m

func apply_materials_to_glb(root: Node, use_outline: bool = true, cast_shadows: bool = true) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if not cast_shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
						var mat: ShaderMaterial = mats[mname]
						mi.set_surface_override_material(i, mat if use_outline else _get_no_outline_variant(mat))
					elif orig is StandardMaterial3D:
						mi.set_surface_override_material(i, _get_styled_solid(orig as StandardMaterial3D, use_outline))
	for c in root.get_children():
		apply_materials_to_glb(c, use_outline, cast_shadows)

func apply_hero_outfit(root: Node, spec: Dictionary) -> void:
	var shirt_m := _surf("", "", spec.get("shirt", Color(0.94, 0.92, 0.86)), 1.0, 0.80, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	var pants_m := _surf("", "", spec.get("pants", Color(0.44, 0.62, 0.74)), 1.0, 0.82, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	var rib_m   := _surf("", "", spec.get("ribbon", Color(0.84, 0.44, 0.38)), 1.0, 0.68, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	var shoe_m  := _surf("", "", spec.get("shoe", Color(0.58, 0.42, 0.28)), 1.0, 0.72, 0.0, Color.BLACK, 0.0, 0.10, 0.0, ink_mat_char)
	_apply_outfit_recursive(root, shirt_m, pants_m, rib_m, shoe_m)

func _apply_outfit_recursive(node: Node, shirt_m: ShaderMaterial, pants_m: ShaderMaterial, rib_m: ShaderMaterial, shoe_m: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for i in range(mi.mesh.get_surface_count()):
				var orig := mi.mesh.surface_get_material(i)
				if orig and orig.resource_name != "":
					var mname := orig.resource_name
					var dot := mname.find(".")
					if dot != -1:
						mname = mname.substr(0, dot)
					if mname == "mat_shirt":
						mi.set_surface_override_material(i, shirt_m)
					elif mname == "mat_pants":
						mi.set_surface_override_material(i, pants_m)
					elif mname == "mat_ribbon":
						mi.set_surface_override_material(i, rib_m)
					elif mname == "mat_shoe":
						mi.set_surface_override_material(i, shoe_m)
	for c in node.get_children():
		_apply_outfit_recursive(c, shirt_m, pants_m, rib_m, shoe_m)

func update_season_and_weather(season_idx: int, is_rain: bool) -> void:
	terrain_mat.set_shader_parameter("season_idx", season_idx)
	terrain_mat.set_shader_parameter("wetness", 0.72 if (is_rain and season_idx != 3) else 0.0)
	for fm in foliage_mats:
		fm.set_shader_parameter("season_idx", season_idx)

func update_night_glow(glow_factor: float, scooter_on: bool) -> void:
	window_mat.set_shader_parameter("emit_strength", lerpf(0.0, 2.35, glow_factor))
	lattice_mat.set_shader_parameter("emit_strength", lerpf(0.0, 1.25, glow_factor))
	lantern_mat.set_shader_parameter("emit_strength", lerpf(0.08, 2.65, glow_factor))
	headlight_mat.set_shader_parameter("emit_strength", 2.6 if (scooter_on and glow_factor > 0.25) else 0.08)
	if cloud_card_mat:
		var c_day := Color(0.98, 0.95, 0.86, 0.92)
		var c_night := Color(0.18, 0.25, 0.38, 0.55)
		cloud_card_mat.albedo_color = c_day.lerp(c_night, glow_factor)
