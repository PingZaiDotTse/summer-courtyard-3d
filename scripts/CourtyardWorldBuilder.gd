class_name CourtyardWorldBuilder
extends Node3D

var toon_shader: Shader
var water_shader: Shader
var foliage_shader: Shader

var garden_plots: Array[GardenPlot3D] = []
var drying_tray_nodes: Array[Node3D] = []
var table_dishes_root: Node3D
var window_materials: Array[ShaderMaterial] = []
var night_lights: Array[OmniLight3D] = []
var paddy_materials: Array[ShaderMaterial] = []
var tree_leaf_materials: Array[ShaderMaterial] = []
var fireflies_root: Node3D
var weather_particles: GPUParticles3D
var weather_mat: ParticleProcessMaterial

# Key interactive landmark world positions
const STOVE_POS := Vector3(4.3, 0.0, -7.2)
const STONE_TABLE_POS := Vector3(0.4, 0.0, 1.4)
const DRYING_RACK_POS := Vector3(-8.8, 0.0, 0.2)
const DOCK_FISHING_POS := Vector3(9.6, 0.0, -1.6)
const FARMHOUSE_DOOR_POS := Vector3(0.4, 0.0, -6.2)

func build_world() -> void:
	toon_shader = load("res://shaders/ghibli_toon.gdshader")
	water_shader = load("res://shaders/pond_water.gdshader")
	foliage_shader = load("res://shaders/foliage_wind.gdshader")

	_build_ground_and_paddies()
	_build_farmhouse()
	_build_big_shade_tree()
	_build_clothesline()
	_build_drying_pergola()
	_build_courtyard_stone_table()
	_build_garden_beds()
	_build_pond_dock_and_willow()
	_build_ambient_decor()
	_build_fireflies()
	_build_weather_particles()

	update_season_palette(GameState.season_idx)
	refresh_table_dishes()
	refresh_drying_trays()

func _make_toon(col: Color, rim: float = 0.2, rough: float = 0.84, emissive: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = toon_shader
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("roughness_val", rough)
	m.set_shader_parameter("emissive_strength", emissive)
	return m

func _make_foliage(leaf: Color, tip: Color, wind: float = 0.22) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = foliage_shader
	m.set_shader_parameter("leaf_color", leaf)
	m.set_shader_parameter("tip_color", tip)
	m.set_shader_parameter("wind_strength", wind)
	return m

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, with_collider: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_collider:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		mi.add_child(body)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, with_collider: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_collider:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(r_top, r_bot)
		shape.height = h
		col.shape = shape
		body.add_child(col)
		mi.add_child(body)
	return mi

func _add_sphere(parent: Node3D, radius: float, scale_v: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.scale = scale_v
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_ground_and_paddies() -> void:
	# Main walkable grassland ground plane with physics collider
	var ground_mat := _make_toon(Color(0.30, 0.58, 0.21), 0.06, 0.94)
	paddy_materials.append(ground_mat)
	_add_box(self, Vector3(130.0, 1.0, 130.0), Vector3(0.0, -0.5, 0.0), ground_mat, true)

	# Sunlit warm stone flagstone courtyard patio with crisp stone tile seams!
	var stone_mat := _make_toon(Color(0.60, 0.52, 0.40), 0.08, 0.90)
	stone_mat.set_shader_parameter("tile_grid", 1.0)
	_add_box(self, Vector3(11.0, 0.08, 10.5), Vector3(0.4, 0.04, 1.2), stone_mat, false)

	# Sandy yard apron connecting farmhouse porch, drying rack, and road
	var dirt_mat := _make_toon(Color(0.55, 0.44, 0.29), 0.06, 0.95)
	_add_box(self, Vector3(20.0, 0.05, 8.5), Vector3(-2.5, 0.025, -4.5), dirt_mat, false)

	# Country lane winding past the house & across vast terraced rice paddies (ride your scooter here!)
	var road_mat := _make_toon(Color(0.70, 0.64, 0.52), 0.08, 0.92)
	_add_box(self, Vector3(72.0, 0.06, 3.8), Vector3(0.0, 0.03, -18.5), road_mat, false)
	_add_box(self, Vector3(3.8, 0.06, 46.0), Vector3(-16.5, 0.03, 2.5), road_mat, false)
	_add_box(self, Vector3(44.0, 0.06, 3.6), Vector3(-16.0, 0.03, 23.0), road_mat, false)

	# Vast surrounding terraced rice paddies with shimmering water ridges & swaying stalks
	var paddy_specs := [
		Vector4(-28.0, -31.0, 20.0, 18.0),
		Vector4(-4.0, -31.0, 22.0, 18.0),
		Vector4(22.0, -31.0, 24.0, 18.0),
		Vector4(-32.0, -6.0, 22.0, 20.0),
		Vector4(-32.0, 14.0, 22.0, 14.0),
		Vector4(2.0, 34.0, 32.0, 16.0),
		Vector4(-28.0, 34.0, 24.0, 16.0),
		Vector4(36.0, -8.0, 18.0, 26.0)
	]
	var dike_mat := _make_toon(Color(0.56, 0.68, 0.30), 0.08, 0.92)
	for spec in paddy_specs:
		var pm := _make_foliage(Color(0.36, 0.74, 0.25), Color(0.64, 0.87, 0.32), 0.14)
		paddy_materials.append(pm)
		# Raised earthen dike frame
		_add_box(self, Vector3(spec.z + 1.4, 0.28, spec.w + 1.4), Vector3(spec.x, 0.14, spec.y), dike_mat, false)
		# Lush waving rice field carpet
		_add_box(self, Vector3(spec.z, 0.36, spec.w), Vector3(spec.x, 0.22, spec.y), pm, false)

	# Distant shimmering horizon lake & mountain silhouette
	var lake_mat := ShaderMaterial.new()
	lake_mat.shader = water_shader
	_add_box(self, Vector3(95.0, 0.15, 18.0), Vector3(0.0, 0.05, -52.0), lake_mat, false)

	var hill_mat := _make_toon(Color(0.38, 0.62, 0.56), 0.12, 0.95)
	_add_sphere(self, 22.0, Vector3(2.4, 0.48, 0.9), Vector3(-34.0, -2.0, -64.0), hill_mat)
	_add_sphere(self, 26.0, Vector3(2.8, 0.52, 0.9), Vector3(22.0, -2.0, -66.0), hill_mat)

	# Perimeter fence posts so player stays inside the scenic valley
	var fence_mat := _make_toon(Color(0.58, 0.44, 0.28), 0.1, 0.9)
	for x in range(-44, 46, 10):
		_add_cyl(self, 0.12, 0.14, 1.3, Vector3(float(x), 0.65, -43.0), fence_mat, false)
		_add_cyl(self, 0.12, 0.14, 1.3, Vector3(float(x), 0.65, 43.0), fence_mat, false)

func _build_farmhouse() -> void:
	var house := Node3D.new()
	house.name = "JiangnanFarmhouse"
	house.position = Vector3(0.5, 0.0, -10.8)
	add_child(house)

	var wall_mat := _make_toon(Color(0.95, 0.93, 0.87), 0.18, 0.86)
	var wood_mat := _make_toon(Color(0.42, 0.28, 0.17), 0.15, 0.84)
	var roof_mat := _make_toon(Color(0.24, 0.30, 0.36), 0.28, 0.68)
	var ridge_mat := _make_toon(Color(0.18, 0.22, 0.28), 0.25, 0.65)
	var stone_step_mat := _make_toon(Color(0.80, 0.77, 0.70), 0.12, 0.90)

	# Main 2-story white-walled volume
	_add_box(house, Vector3(10.2, 6.2, 6.6), Vector3(0.0, 3.1, 0.0), wall_mat, true)
	# Side 1-story kitchen wing on right
	_add_box(house, Vector3(3.6, 3.3, 4.8), Vector3(6.4, 1.65, 0.4), wall_mat, true)

	# Timber framing pillars
	for sx in [-5.1, -1.6, 1.8, 5.1]:
		_add_box(house, Vector3(0.24, 6.2, 0.24), Vector3(sx, 3.1, 3.32), wood_mat, false)
	_add_box(house, Vector3(10.5, 0.24, 0.26), Vector3(0.0, 3.3, 3.32), wood_mat, false)

	# Pitched dark Jiangnan tiled roof (two sloped slabs + central ridge)
	_add_box(house, Vector3(11.4, 0.32, 4.8), Vector3(0.0, 7.1, 1.85), roof_mat, false, Vector3(29.0, 0.0, 0.0))
	_add_box(house, Vector3(11.4, 0.32, 4.8), Vector3(0.0, 7.1, -1.85), roof_mat, false, Vector3(-29.0, 0.0, 0.0))
	_add_box(house, Vector3(11.6, 0.38, 0.45), Vector3(0.0, 8.22, 0.0), ridge_mat, false)
	# Gable triangles
	_add_box(house, Vector3(0.35, 2.2, 4.8), Vector3(-5.05, 6.7, 0.0), wall_mat, false)
	_add_box(house, Vector3(0.35, 2.2, 4.8), Vector3(5.05, 6.7, 0.0), wall_mat, false)
	# Side wing roof
	_add_box(house, Vector3(4.3, 0.26, 5.8), Vector3(6.6, 3.65, 0.5), roof_mat, false, Vector3(20.0, 0.0, -8.0))

	# Front covered wooden porch eave & pillars + front stone steps
	_add_box(house, Vector3(10.6, 0.22, 2.6), Vector3(0.0, 3.25, 4.4), roof_mat, false, Vector3(16.0, 0.0, 0.0))
	for px in [-4.8, -1.5, 2.2, 4.8]:
		_add_cyl(house, 0.11, 0.12, 3.0, Vector3(px, 1.5, 5.3), wood_mat, true)
	_add_box(house, Vector3(10.6, 0.32, 2.5), Vector3(0.0, 0.16, 4.5), stone_step_mat, true)
	_add_box(house, Vector3(4.2, 0.16, 0.85), Vector3(0.4, 0.08, 6.0), stone_step_mat, false)

	# Iconic Rooftop Solar Water Heater (just like the photo!)
	var metal_mat := _make_toon(Color(0.84, 0.87, 0.90), 0.35, 0.30)
	var solar_panel_mat := _make_toon(Color(0.11, 0.20, 0.38), 0.40, 0.24)
	_add_cyl(house, 0.36, 0.36, 2.1, Vector3(2.2, 8.15, 0.95), metal_mat, false, Vector3(0.0, 0.0, 90.0))
	_add_box(house, Vector3(1.9, 0.12, 1.75), Vector3(2.2, 7.55, 1.85), solar_panel_mat, false, Vector3(32.0, 0.0, 0.0))

	# Outdoor AC unit mounted on front wall
	var ac_mat := _make_toon(Color(0.90, 0.90, 0.86), 0.15, 0.72)
	var fan_mat := _make_toon(Color(0.24, 0.26, 0.28), 0.1, 0.7)
	_add_box(house, Vector3(1.15, 0.82, 0.45), Vector3(-2.6, 3.85, 3.55), ac_mat, false)
	_add_cyl(house, 0.28, 0.28, 0.08, Vector3(-2.78, 3.85, 3.78), fan_mat, false, Vector3(90.0, 0.0, 0.0))

	# Upstairs Balcony railing & green flower boxes
	_add_box(house, Vector3(3.8, 0.75, 0.12), Vector3(2.2, 4.15, 3.75), wood_mat, false)
	var bush_mat := _make_foliage(Color(0.25, 0.65, 0.26), Color(0.48, 0.82, 0.34), 0.08)
	_add_box(house, Vector3(3.4, 0.38, 0.36), Vector3(2.2, 4.45, 3.75), bush_mat, false)

	# Glowing Farmhouse Windows & Porch Doorway (light up warmly at dusk & night!)
	var win_positions := [
		[Vector3(-2.4, 4.75, 3.34), Vector3(1.7, 1.35, 0.08)],
		[Vector3(2.2, 4.85, 3.34), Vector3(2.8, 1.5, 0.08)],
		[Vector3(-3.0, 1.75, 3.34), Vector3(1.7, 1.35, 0.08)],
		[Vector3(0.4, 1.55, 3.34), Vector3(2.0, 2.55, 0.08)],
		[Vector3(6.4, 1.75, 2.84), Vector3(1.8, 1.35, 0.08)]
	]
	for wspec in win_positions:
		var wm := _make_toon(Color(0.24, 0.34, 0.42), 0.25, 0.25, 0.0)
		wm.set_shader_parameter("emissive_color", Color(1.0, 0.80, 0.38))
		window_materials.append(wm)
		_add_box(house, wspec[1], wspec[0], wm, false)

	# Porch warm wood-fired country stove & iron wok (生火炒菜点！)
	var clay_mat := _make_toon(Color(0.76, 0.71, 0.62), 0.12, 0.90)
	var iron_mat := _make_toon(Color(0.16, 0.17, 0.19), 0.35, 0.42)
	var fire_mat := _make_toon(Color(1.0, 0.46, 0.12), 0.0, 0.6, 1.8)
	fire_mat.set_shader_parameter("emissive_color", Color(1.0, 0.52, 0.14))
	var stove_local := STOVE_POS - house.position
	_add_box(house, Vector3(1.5, 0.95, 1.1), stove_local + Vector3(0.0, 0.48, 0.0), clay_mat, true)
	_add_cyl(house, 0.44, 0.28, 0.22, stove_local + Vector3(0.0, 1.02, 0.0), iron_mat, false)
	_add_box(house, Vector3(0.42, 0.32, 0.12), stove_local + Vector3(0.0, 0.30, 0.54), fire_mat, false)

	# Hanging warm paper lanterns under porch eave & courtyard corner
	var lantern_mat := _make_toon(Color(1.0, 0.88, 0.55), 0.1, 0.5, 0.0)
	lantern_mat.set_shader_parameter("emissive_color", Color(1.0, 0.76, 0.32))
	window_materials.append(lantern_mat)
	for lp in [Vector3(-1.5, 2.75, 5.25), Vector3(2.2, 2.75, 5.25), Vector3(4.2, 2.4, 8.6)]:
		_add_sphere(house, 0.22, Vector3(1.0, 1.25, 1.0), lp, lantern_mat)
		var lgt := OmniLight3D.new()
		lgt.position = lp + Vector3(0.0, -0.25, 0.2)
		lgt.light_color = Color(1.0, 0.78, 0.42)
		lgt.light_energy = 0.0
		lgt.omni_range = 11.5
		house.add_child(lgt)
		night_lights.append(lgt)

	# Stacked firewood logs by left wall
	for r in range(3):
		for c in range(4):
			_add_cyl(house, 0.12, 0.12, 0.95, Vector3(-5.65, 0.14 + float(r) * 0.22, 1.2 + float(c) * 0.26), wood_mat, false, Vector3(0.0, 0.0, 90.0))

func _build_big_shade_tree() -> void:
	var tree := Node3D.new()
	tree.name = "OldShadeTree"
	tree.position = Vector3(-7.4, 0.0, -9.8)
	add_child(tree)

	var bark_mat := _make_toon(Color(0.38, 0.26, 0.17), 0.12, 0.92)
	var leaf_mat := _make_foliage(Color(0.20, 0.58, 0.22), Color(0.48, 0.80, 0.28), 0.20)
	tree_leaf_materials.append(leaf_mat)

	# Thick gnarled camphor trunk & limbs
	_add_cyl(tree, 0.55, 0.85, 4.8, Vector3(0.0, 2.4, 0.0), bark_mat, true)
	_add_cyl(tree, 0.28, 0.46, 3.6, Vector3(-1.4, 5.2, 0.6), bark_mat, false, Vector3(12.0, 0.0, 34.0))
	_add_cyl(tree, 0.26, 0.42, 3.8, Vector3(1.5, 5.3, -0.4), bark_mat, false, Vector3(-10.0, 0.0, -30.0))

	# Lush multi-layered Ghibli cloud canopy clusters
	var clusters := [
		[Vector3(0.0, 7.6, 0.0), 3.3, Vector3(1.25, 0.85, 1.15)],
		[Vector3(-2.8, 6.4, 1.2), 2.6, Vector3(1.15, 0.82, 1.05)],
		[Vector3(2.8, 6.8, -0.6), 2.5, Vector3(1.1, 0.84, 1.1)],
		[Vector3(-1.4, 9.4, -0.5), 2.4, Vector3(1.2, 0.88, 1.1)],
		[Vector3(1.4, 8.8, 1.6), 2.2, Vector3(1.15, 0.82, 1.1)]
	]
	for cl in clusters:
		_add_sphere(tree, float(cl[1]), cl[2], cl[0], leaf_mat)

func _build_clothesline() -> void:
	var line := Node3D.new()
	line.name = "Clothesline"
	add_child(line)
	var bamboo := _make_toon(Color(0.62, 0.54, 0.30), 0.14, 0.84)
	_add_cyl(line, 0.06, 0.07, 2.5, Vector3(-11.4, 1.25, -5.2), bamboo, true)
	_add_cyl(line, 0.06, 0.07, 2.5, Vector3(-5.8, 1.25, -6.2), bamboo, true)
	_add_cyl(line, 0.015, 0.015, 5.7, Vector3(-8.6, 2.35, -5.7), bamboo, false, Vector3(0.0, 10.0, 90.0))

	var shirt_colors := [
		Color(0.96, 0.96, 0.94),
		Color(0.68, 0.86, 0.96),
		Color(0.98, 0.72, 0.78),
		Color(0.98, 0.92, 0.56),
		Color(0.88, 0.94, 0.82),
		Color(0.96, 0.94, 0.90)
	]
	for i in range(shirt_colors.size()):
		var t := float(i + 1) / float(shirt_colors.size() + 1)
		var pos := Vector3(-11.4, 1.92, -5.2).lerp(Vector3(-5.8, 1.92, -6.2), t)
		var sm := _make_foliage(shirt_colors[i], shirt_colors[i].lightened(0.08), 0.16)
		_add_box(line, Vector3(0.55, 0.78, 0.06), pos, sm, false, Vector3(0.0, 10.0, 0.0))

func _build_drying_pergola() -> void:
	var rack := Node3D.new()
	rack.name = "BambooDryingPergola"
	rack.position = DRYING_RACK_POS
	add_child(rack)

	var bamboo := _make_toon(Color(0.66, 0.56, 0.30), 0.16, 0.84)
	for sx in [-2.0, 2.0]:
		for sz in [-1.4, 1.4]:
			_add_cyl(rack, 0.07, 0.08, 2.1, Vector3(sx, 1.05, sz), bamboo, true)
	# Horizontal crossbeams
	_add_cyl(rack, 0.05, 0.05, 4.3, Vector3(0.0, 1.25, -1.4), bamboo, false, Vector3(0.0, 0.0, 90.0))
	_add_cyl(rack, 0.05, 0.05, 4.3, Vector3(0.0, 1.25, 1.4), bamboo, false, Vector3(0.0, 0.0, 90.0))
	_add_cyl(rack, 0.05, 0.05, 3.0, Vector3(-2.0, 1.25, 0.0), bamboo, false, Vector3(90.0, 0.0, 0.0))
	_add_cyl(rack, 0.05, 0.05, 3.0, Vector3(2.0, 1.25, 0.0), bamboo, false, Vector3(90.0, 0.0, 0.0))

	# Translucent mesh drying bed
	var net_mat := StandardMaterial3D.new()
	net_mat.albedo_color = Color(0.88, 0.82, 0.66, 0.52)
	net_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(rack, Vector3(3.9, 0.05, 2.7), Vector3(0.0, 1.28, 0.0), net_mat, false)

	# 3 woven bamboo trays right on top of the rack
	var tray_mat := _make_toon(Color(0.76, 0.61, 0.34), 0.14, 0.88)
	var tray_offsets := [Vector3(-1.15, 1.34, -0.35), Vector3(0.0, 1.34, 0.45), Vector3(1.15, 1.34, -0.25)]
	for i in range(3):
		_add_cyl(rack, 0.58, 0.54, 0.08, tray_offsets[i], tray_mat, false)
		var content := Node3D.new()
		content.position = tray_offsets[i] + Vector3(0.0, 0.08, 0.0)
		rack.add_child(content)
		drying_tray_nodes.append(content)

	# Iconic blue plastic water barrels beside the bamboo rack
	var barrel_mat := _make_toon(Color(0.11, 0.44, 0.78), 0.25, 0.52)
	_add_cyl(rack, 0.42, 0.42, 1.15, Vector3(-2.6, 0.58, 0.6), barrel_mat, true)
	_add_cyl(rack, 0.40, 0.40, 1.10, Vector3(-1.2, 0.55, 2.0), barrel_mat, true)

func refresh_drying_trays() -> void:
	for i in range(mini(3, drying_tray_nodes.size())):
		var root := drying_tray_nodes[i]
		for c in root.get_children():
			c.queue_free()
		var slot: Dictionary = GameState.drying_slots[i]
		if String(slot["item"]) == "":
			continue
		var done := float(slot["progress"]) >= 1.0
		var col := Color(0.72, 0.42, 0.16) if done else Color(0.55, 0.68, 0.74)
		if String(slot["output"]) == "preserved_greens":
			col = Color(0.36, 0.25, 0.16) if done else Color(0.34, 0.64, 0.26)
		var m := _make_toon(col, 0.2, 0.7, 0.35 if done else 0.0)
		for k in range(3):
			_add_sphere(root, 0.16, Vector3(1.5, 0.45, 0.7), Vector3((k - 1) * 0.24, 0.06, 0.0), m)

func _build_courtyard_stone_table() -> void:
	var table := Node3D.new()
	table.name = "StoneCourtyardTable"
	table.position = STONE_TABLE_POS
	add_child(table)

	var stone := _make_toon(Color(0.78, 0.76, 0.70), 0.16, 0.85)
	_add_cyl(table, 0.35, 0.44, 0.82, Vector3(0.0, 0.41, 0.0), stone, true)
	_add_cyl(table, 1.15, 1.12, 0.16, Vector3(0.0, 0.88, 0.0), stone, true)

	# 4 round stone stools
	for ang_deg in [35.0, 125.0, 215.0, 305.0]:
		var rad := deg_to_rad(ang_deg)
		_add_cyl(table, 0.30, 0.32, 0.50, Vector3(cos(rad) * 1.55, 0.25, sin(rad) * 1.55), stone, true)

	# Stone bench facing the lotus pond
	_add_box(table, Vector3(2.4, 0.16, 0.68), Vector3(3.8, 0.52, -0.4), stone, true, Vector3(0.0, -32.0, 0.0))
	_add_box(table, Vector3(0.28, 0.48, 0.55), Vector3(3.1, 0.24, -0.8), stone, false, Vector3(0.0, -32.0, 0.0))
	_add_box(table, Vector3(0.28, 0.48, 0.55), Vector3(4.5, 0.24, 0.0), stone, false, Vector3(0.0, -32.0, 0.0))

	table_dishes_root = Node3D.new()
	table_dishes_root.position = Vector3(0.0, 0.97, 0.0)
	table.add_child(table_dishes_root)

func refresh_table_dishes() -> void:
	if not table_dishes_root:
		return
	for c in table_dishes_root.get_children():
		c.queue_free()

	var plate_mat := _make_toon(Color(0.97, 0.96, 0.92), 0.18, 0.55)
	var tea_mat := _make_toon(Color(0.75, 0.92, 0.96), 0.35, 0.25)
	# Iced tea pitcher & two cups always ready
	_add_cyl(table_dishes_root, 0.14, 0.18, 0.34, Vector3(0.48, 0.17, -0.15), tea_mat, false)
	_add_cyl(table_dishes_root, 0.07, 0.06, 0.11, Vector3(0.68, 0.06, 0.14), plate_mat, false)
	_add_cyl(table_dishes_root, 0.07, 0.06, 0.11, Vector3(0.32, 0.06, 0.32), plate_mat, false)

	var offsets: Array[Vector3] = [Vector3(-0.36, 0.0, -0.05), Vector3(0.02, 0.0, -0.42), Vector3(-0.15, 0.0, 0.36)]
	for i in range(mini(3, GameState.table_dishes.size())):
		var did := String(GameState.table_dishes[i])
		var p: Vector3 = offsets[i]
		_add_cyl(table_dishes_root, 0.30, 0.24, 0.05, p + Vector3(0.0, 0.03, 0.0), plate_mat, false)
		var food_col := Color(0.92, 0.24, 0.24)
		if did == "scallion_pancake":
			food_col = Color(0.92, 0.68, 0.20)
		elif did == "braised_eggplant":
			food_col = Color(0.46, 0.18, 0.56)
		elif did == "carp_soup":
			food_col = Color(0.96, 0.92, 0.78)
		elif did == "garlic_crayfish":
			food_col = Color(0.86, 0.20, 0.12)
		var fm := _make_toon(food_col, 0.22, 0.55)
		_add_sphere(table_dishes_root, 0.20, Vector3(1.1, 0.55, 1.1), p + Vector3(0.0, 0.12, 0.0), fm)

func _build_garden_beds() -> void:
	var garden := Node3D.new()
	garden.name = "VegetableGarden"
	add_child(garden)

	# 2 columns x 3 rows matching the photo's bottom-left terraced garden
	var coords := [
		Vector3(-4.6, 0.0, 5.2),
		Vector3(-4.6, 0.0, 8.0),
		Vector3(-4.6, 0.0, 10.8),
		Vector3(-8.4, 0.0, 5.2),
		Vector3(-8.4, 0.0, 8.0),
		Vector3(-8.4, 0.0, 10.8)
	]
	for i in range(6):
		var plot := GardenPlot3D.new()
		plot.position = coords[i]
		plot.setup(i, toon_shader)
		garden.add_child(plot)
		garden_plots.append(plot)

	# Ceramic water vat & blue watering can beside the garden beds
	var vat_mat := _make_toon(Color(0.36, 0.24, 0.16), 0.25, 0.58)
	var vat_water := ShaderMaterial.new()
	vat_water.shader = water_shader
	_add_cyl(garden, 0.52, 0.42, 0.85, Vector3(-1.8, 0.42, 11.4), vat_mat, true)
	_add_cyl(garden, 0.46, 0.46, 0.05, Vector3(-1.8, 0.78, 11.4), vat_water, false)

	var can_mat := _make_toon(Color(0.14, 0.56, 0.86), 0.28, 0.50)
	_add_cyl(garden, 0.18, 0.20, 0.34, Vector3(-2.65, 0.17, 11.7), can_mat, false)

func _build_pond_dock_and_willow() -> void:
	var pond := Node3D.new()
	pond.name = "LotusPond"
	add_child(pond)

	# Animated turquoise water plane covering the entire right-side pond & creek
	var w_plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(26.0, 34.0)
	pm.subdivide_width = 48
	pm.subdivide_depth = 56
	w_plane.mesh = pm
	var w_mat := ShaderMaterial.new()
	w_mat.shader = water_shader
	w_plane.material_override = w_mat
	w_plane.position = Vector3(19.5, 0.08, 1.5)
	pond.add_child(w_plane)

	# Pond shoreline grass bank stones
	var stone_mat := _make_toon(Color(0.62, 0.62, 0.56), 0.14, 0.90)
	for i in range(16):
		var z := -13.0 + float(i) * 1.95
		var x := 6.6 + sin(float(i) * 0.65) * 0.65
		_add_sphere(pond, randf_range(0.35, 0.62), Vector3(1.2, 0.55, 1.0), Vector3(x, 0.10, z), stone_mat)

	# Wooden Dock jutting out over the turquoise pond
	var wood_mat := _make_toon(Color(0.55, 0.39, 0.23), 0.16, 0.84)
	_add_box(pond, Vector3(4.2, 0.18, 2.2), Vector3(8.5, 0.38, -1.6), wood_mat, true)
	for px in [6.8, 8.6, 10.3]:
		for pz in [-2.5, -0.7]:
			_add_cyl(pond, 0.10, 0.11, 1.1, Vector3(px, 0.05, pz), wood_mat, false)

	# 2 Submerged woven bamboo fish traps beside the dock
	var trap_mat := _make_toon(Color(0.68, 0.58, 0.38), 0.15, 0.85)
	_add_cyl(pond, 0.35, 0.32, 1.25, Vector3(8.2, 0.08, 0.5), trap_mat, false, Vector3(0.0, 22.0, 90.0))
	_add_cyl(pond, 0.32, 0.30, 1.15, Vector3(9.4, 0.08, 1.4), trap_mat, false, Vector3(0.0, -18.0, 90.0))

	# Floating green lotus pads & pink lotus blossoms
	var pad_mat := _make_foliage(Color(0.24, 0.64, 0.28), Color(0.38, 0.76, 0.36), 0.04)
	var flower_mat := _make_toon(Color(0.98, 0.60, 0.72), 0.25, 0.65)
	for i in range(18):
		var lx := 11.2 + fmod(float(i) * 3.7, 13.5)
		var lz := -10.0 + fmod(float(i) * 4.9, 24.0)
		_add_cyl(pond, randf_range(0.45, 0.82), randf_range(0.45, 0.82), 0.04, Vector3(lx, 0.13, lz), pad_mat, false)
		if i % 3 == 0:
			_add_sphere(pond, 0.22, Vector3(1.1, 0.72, 1.1), Vector3(lx, 0.25, lz), flower_mat)

	# Overhanging Weeping Willow Tree at the pond bank
	var willow := Node3D.new()
	willow.position = Vector3(8.8, 0.0, 10.6)
	pond.add_child(willow)
	var bark := _make_toon(Color(0.40, 0.30, 0.20), 0.12, 0.92)
	var w_leaf := _make_foliage(Color(0.34, 0.68, 0.24), Color(0.62, 0.86, 0.36), 0.34)
	tree_leaf_materials.append(w_leaf)
	_add_cyl(willow, 0.36, 0.56, 4.8, Vector3(0.0, 2.3, 0.0), bark, true, Vector3(0.0, 0.0, -14.0))
	_add_sphere(willow, 2.5, Vector3(1.3, 0.9, 1.2), Vector3(1.4, 5.2, 0.0), w_leaf)
	for f in range(9):
		var ang := float(f) * (TAU / 9.0)
		_add_box(willow, Vector3(0.18, 2.8, 0.18), Vector3(1.4 + cos(ang) * 1.9, 3.2, sin(ang) * 1.8), w_leaf, false)

func _build_ambient_decor() -> void:
	# Colorful purple & yellow wildflowers & ceramic lotus pots around courtyard
	var yellow_mat := _make_foliage(Color(0.95, 0.80, 0.16), Color(1.0, 0.92, 0.38), 0.15)
	var purple_mat := _make_foliage(Color(0.62, 0.34, 0.82), Color(0.82, 0.56, 0.96), 0.15)
	var spots := [
		Vector3(5.6, 0.22, -2.5), Vector3(5.8, 0.22, 4.8), Vector3(4.8, 0.22, 9.8),
		Vector3(-1.2, 0.22, 12.6), Vector3(-6.2, 0.22, 13.0), Vector3(-11.4, 0.22, 8.2),
		Vector3(3.8, 0.22, 13.2), Vector3(-3.2, 0.22, -4.2)
	]
	for i in range(spots.size()):
		var fm := yellow_mat if i % 2 == 0 else purple_mat
		for k in range(3):
			_add_sphere(self, 0.26, Vector3(1.2, 0.75, 1.2), spots[i] + Vector3((k - 1) * 0.42, 0.0, (k % 2) * 0.35), fm)

	# Distant roadside poplar trees
	var bark := _make_toon(Color(0.42, 0.32, 0.22), 0.1, 0.9)
	var pop_leaf := _make_foliage(Color(0.24, 0.62, 0.26), Color(0.50, 0.80, 0.34), 0.18)
	tree_leaf_materials.append(pop_leaf)
	var tree_spots := [Vector3(-22.0, 0.0, -24.0), Vector3(18.0, 0.0, -24.0), Vector3(24.0, 0.0, -22.0), Vector3(-24.0, 0.0, 16.0)]
	for tp in tree_spots:
		_add_cyl(self, 0.22, 0.34, 4.5, tp + Vector3(0.0, 2.2, 0.0), bark, false)
		_add_sphere(self, 1.8, Vector3(0.85, 2.1, 0.85), tp + Vector3(0.0, 6.2, 0.0), pop_leaf)

func _build_fireflies() -> void:
	fireflies_root = Node3D.new()
	fireflies_root.name = "Fireflies"
	add_child(fireflies_root)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(0.92, 1.0, 0.52)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(0.85, 1.0, 0.42)
	glow_mat.emission_energy_multiplier = 3.2

	for i in range(26):
		var f := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		f.mesh = sm
		f.material_override = glow_mat
		f.position = Vector3(randf_range(-11.0, 16.0), randf_range(0.6, 3.2), randf_range(-6.0, 13.0))
		f.set_meta("base_pos", f.position)
		f.set_meta("phase", randf() * TAU)
		fireflies_root.add_child(f)
	fireflies_root.visible = false

func _build_weather_particles() -> void:
	weather_particles = GPUParticles3D.new()
	weather_particles.amount = 360
	weather_particles.lifetime = 1.6
	weather_particles.visibility_aabb = AABB(Vector3(-25, -15, -25), Vector3(50, 30, 50))
	weather_particles.emitting = false

	weather_mat = ParticleProcessMaterial.new()
	weather_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	weather_mat.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	weather_mat.direction = Vector3(-0.15, -1.0, 0.0)
	weather_mat.spread = 4.0
	weather_mat.initial_velocity_min = 12.0
	weather_mat.initial_velocity_max = 16.0
	weather_mat.gravity = Vector3(0.0, -9.8, 0.0)
	weather_particles.process_material = weather_mat

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.03, 0.42, 0.03)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.82, 0.93, 1.0, 0.65)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mesh.material = drop_mat
	weather_particles.draw_pass_1 = drop_mesh
	weather_particles.position = Vector3(0.0, 14.0, 0.0)
	add_child(weather_particles)

func update_season_palette(season_idx: int) -> void:
	var ground_col := Color(0.28, 0.54, 0.20)
	var leaf_col := Color(0.16, 0.46, 0.16)
	var tip_col := Color(0.38, 0.68, 0.22)
	var paddy_leaf := Color(0.26, 0.60, 0.18)
	var paddy_tip := Color(0.50, 0.76, 0.24)

	if season_idx == 0: # 春·青芽
		ground_col = Color(0.36, 0.64, 0.26)
		leaf_col = Color(0.24, 0.56, 0.26)
		tip_col = Color(0.92, 0.68, 0.76)
		paddy_leaf = Color(0.32, 0.66, 0.24)
		paddy_tip = Color(0.58, 0.80, 0.34)
	elif season_idx == 2: # 秋·稻浪
		ground_col = Color(0.54, 0.48, 0.20)
		leaf_col = Color(0.68, 0.36, 0.12)
		tip_col = Color(0.90, 0.64, 0.18)
		paddy_leaf = Color(0.74, 0.54, 0.14)
		paddy_tip = Color(0.92, 0.74, 0.26)
	elif season_idx == 3: # 冬·暖灶
		ground_col = Color(0.72, 0.78, 0.84)
		leaf_col = Color(0.36, 0.46, 0.50)
		tip_col = Color(0.84, 0.88, 0.94)
		paddy_leaf = Color(0.58, 0.62, 0.66)
		paddy_tip = Color(0.82, 0.86, 0.92)

	if paddy_materials.size() > 0:
		paddy_materials[0].set_shader_parameter("base_color", ground_col)
		for i in range(1, paddy_materials.size()):
			paddy_materials[i].set_shader_parameter("leaf_color", paddy_leaf)
			paddy_materials[i].set_shader_parameter("tip_color", paddy_tip)

	for lm in tree_leaf_materials:
		lm.set_shader_parameter("leaf_color", leaf_col)
		lm.set_shader_parameter("tip_color", tip_col)

func update_atmosphere(delta: float, focus_pos: Vector3) -> void:
	# Warm farmhouse windows & courtyard lanterns glow smoothly at sunset/night
	var night_factor := 0.0
	if GameState.is_night():
		night_factor = 1.0
	elif GameState.is_sunset():
		night_factor = clampf((GameState.time_hours - 16.8) / 2.2, 0.0, 1.0)

	for wm in window_materials:
		wm.set_shader_parameter("emissive_strength", night_factor * 2.4)
	for lgt in night_lights:
		lgt.light_energy = night_factor * 2.2

	# Fireflies dance over the pond & garden at dusk/night in Spring & Summer
	var show_flies := night_factor > 0.35 and GameState.season_idx <= 1 and GameState.weather != "rain"
	fireflies_root.visible = show_flies
	if show_flies:
		var t := Time.get_ticks_msec() * 0.001
		for f in fireflies_root.get_children():
			var base: Vector3 = f.get_meta("base_pos")
			var ph: float = f.get_meta("phase")
			f.position = base + Vector3(sin(t * 0.9 + ph) * 1.1, sin(t * 1.6 + ph) * 0.45, cos(t * 0.8 + ph) * 1.1)

	# Rain or Winter snow above player
	weather_particles.position = Vector3(focus_pos.x, 14.0, focus_pos.z)
	var is_raining := GameState.weather == "rain"
	weather_particles.emitting = is_raining
	if is_raining:
		var is_snow := GameState.season_idx == 3
		weather_mat.initial_velocity_min = 2.0 if is_snow else 12.0
		weather_mat.initial_velocity_max = 3.5 if is_snow else 16.0
		weather_mat.gravity = Vector3(0.0, -1.2, 0.0) if is_snow else Vector3(0.0, -9.8, 0.0)
		var mesh := weather_particles.draw_pass_1 as BoxMesh
		if mesh:
			mesh.size = Vector3(0.11, 0.11, 0.11) if is_snow else Vector3(0.03, 0.45, 0.03)
	var _unused := delta
