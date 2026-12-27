class_name CourtyardWorld3D
extends Node3D

signal prompt_updated(label_text: String, can_act: bool, mode_str: String)

enum RideMode { ON_FOOT, SCOOTER, BOAT }

const WORLD_HALF := 62.0
const WATER_Y := -0.22

# Landmark 3D world coordinates (meters, Y-up, matching photo-1.jpg composition!)
const FARMHOUSE_POS := Vector2(0.0, -9.2)
const FARMHOUSE_DOOR_POS := Vector3(0.8, 0.0, -4.4)
const STOVE_POS := Vector3(3.15, 0.0, -5.6)
const SCOOTER_HOME := Vector3(1.9, 0.0, -2.5)
const DRYING_POS := Vector3(-5.8, 0.0, 0.8)
const STONE_TABLE_POS := Vector3(-0.6, 0.0, 4.4)
const DOCK_POS := Vector3(7.6, 0.0, -0.4)
const BOAT_HOME := Vector3(10.6, WATER_Y, 0.6)
const CAT_HOME := Vector3(0.8, 0.0, 6.2)

const PLOT_POSITIONS: Array[Vector3] = [
	Vector3(-5.2, 0.0, 5.2),
	Vector3(-5.2, 0.0, 7.6),
	Vector3(-5.2, 0.0, 10.0),
	Vector3(-5.2, 0.0, 12.4),
	Vector3(-8.4, 0.0, 5.2),
	Vector3(-8.4, 0.0, 7.6),
	Vector3(-8.4, 0.0, 10.0),
	Vector3(-8.4, 0.0, 12.4)
]

var mat_lib: MaterialLib3D
var ui_font: Font
var portrait_tex: Dictionary = {}

# Environment & Lighting
var sun_light: DirectionalLight3D
var env_node: WorldEnvironment
var env_res: Environment
var porch_light: OmniLight3D
var bench_light: OmniLight3D
var scooter_spot: SpotLight3D
var water_mesh: MeshInstance3D

# Hero & 360-degree Orbit Camera
var player_root: Node3D
var hero_model: Node3D
var hero_torso: Node3D
var hero_head: Node3D
var hero_arm_l: Node3D
var hero_arm_r: Node3D
var hero_leg_l: Node3D
var hero_leg_r: Node3D
var held_tool_node: Node3D
var cam_pivot: Node3D
var camera: Camera3D

var cam_yaw: float = -0.32
var cam_pitch: float = -0.40
var cam_dist: float = 14.8
var cam_dist_target: float = 14.8
var ride_mode: int = RideMode.ON_FOOT
var joy_input: Vector2 = Vector2.ZERO
var walk_phase: float = 0.0
var action_timer: float = 0.0
var jump_y: float = 0.0
var jump_vel: float = 0.0
var _step_idx: int = 0
var _oar_audio_acc: float = 0.0

# Vehicles & Dynamic World Objects
var scooter_node: Node3D
var boat_node: Node3D
var plot_visuals: Array[Dictionary] = []
var crop_scenes: Dictionary = {}
var plot_ring: MeshInstance3D

# Living Cast
var cat_node: Node3D
var cat_tail: Node3D
var cat_head: Node3D
var cat_target: Vector3 = CAT_HOME
var cat_pause: float = 2.5
var cat_happy: float = 0.0

var chickens: Array[Dictionary] = []
var waterfowl: Array[Dictionary] = []
var npcs: Array[Dictionary] = []
var chicken_eggs_ready: int = 1
var duck_eggs_ready: int = 1
var chicken_egg_node: Node3D
var duck_egg_node: Node3D
var _egg_acc: float = 0.0
var _duck_acc: float = 0.0

# Ambient 3D Particles (Fireflies, Rain/Snow/Petals, Boat Wake Ripples, Laundry Sway)
var laundry_items: Array[Node3D] = []
var fireflies: Array[Dictionary] = []
var weather_flakes: Array[Dictionary] = []
var wake_rings: Array[Dictionary] = []
var wake_root: Node3D
var _wake_acc: float = 0.0
var _anim_t: float = 0.0
var _current_target: Dictionary = {}

# Solid obstacle circles (x, z, radius) so player & scooter collide naturally with architecture!
var obstacles: Array[Vector3] = [
	Vector3(0.0, -9.4, 4.6),   # Main farmhouse body
	Vector3(4.8, -9.2, 2.2),   # Kitchen wing
	Vector3(-6.8, -6.4, 1.35), # Grand camphor trunk
	Vector3(-0.6, 4.4, 1.15),  # Stone table
	Vector3(-5.8, 0.8, 1.45),  # Drying pergola
	Vector3(4.4, 3.8, 0.95),   # Stone bench
]

func _ready() -> void:
	ui_font = load("res://assets/fonts/chinese_ui.otf")
	for p in ["npc_grandma.png", "npc_postman.png", "npc_painter.png"]:
		portrait_tex[p] = load("res://assets/portraits/" + p)

	mat_lib = MaterialLib3D.new()
	_preload_crop_scenes()
	_build_sky_and_lighting()
	_build_terrain_and_water()
	_build_architecture_and_props()
	_build_foliage_and_trees()
	_build_garden_plots()
	_build_vehicles_and_cast()
	_build_player_and_camera()
	_build_ambient_particles()
	_apply_preview_camera_if_requested()
	_update_day_night_and_season(true)

func _preload_crop_scenes() -> void:
	for cid in ["bokchoy", "cabbage", "scallion", "eggplant", "tomato", "watermelon"]:
		crop_scenes[cid] = load("res://assets/models3d/crop_" + cid + ".glb")

func _spawn_glb(fname: String, pos: Vector3, rot_y: float = 0.0, sc: float = 1.0, parent_node: Node = null) -> Node3D:
	var scene := load("res://assets/models3d/" + fname) as PackedScene
	var inst := scene.instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3(sc, sc, sc)
	mat_lib.apply_materials_to_glb(inst)
	if parent_node:
		parent_node.add_child(inst)
	else:
		add_child(inst)
	return inst

func _make_label3d(txt: String, col: Color, pos: Vector3, px_size: float = 0.0085) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.font = ui_font
	lbl.font_size = 34
	lbl.outline_size = 9
	lbl.modulate = col
	lbl.outline_modulate = Color(0.20, 0.12, 0.06, 0.95)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = px_size
	lbl.position = pos
	return lbl

# ==========================================================
# TERRAIN HEIGHTFIELD & SPLAT CHANNELS (124m x 124m Jiangnan Valley)
# ==========================================================
func is_pond_basin(x: float, z: float) -> bool:
	var edge := _pond_shore_x(z)
	return x > edge and z > -19.5 and z < 34.0 and x < 42.0

func _pond_shore_x(z: float) -> float:
	# Organic curving pond shoreline matching photo-1.jpg!
	return 6.8 + sin(z * 0.14) * 1.45 + cos(z * 0.07) * 0.85

func _road_dist(x: float, z: float) -> float:
	# Winding dirt village road: front yard -> west past camphor tree -> north through rice paddies -> across stone bridge!
	var d_min := 999.0
	# Segment 1: courtyard west exit (-5..-15, z ~ -3.2)
	if x <= -3.5 and x >= -16.0:
		var road_z := -3.0 + sin((x + 4.0) * 0.25) * 1.4
		d_min = minf(d_min, absf(z - road_z))
	# Segment 2: north-south rural lane running past rice paddies at x ~ -14.5
	if z >= -36.0 and z <= 26.0:
		var road_x := -14.2 + sin(z * 0.11) * 2.2
		d_min = minf(d_min, absf(x - road_x))
	# Segment 3: northern east-west bridge road at z ~ -22.0
	if x >= -32.0 and x <= 26.0:
		var bridge_z := -22.0 + sin(x * 0.09) * 1.6
		d_min = minf(d_min, absf(z - bridge_z))
	return d_min

func get_terrain_height(x: float, z: float) -> float:
	# 1. Flat sunlit courtyard, garden terrace & farmhouse pad
	var h := 0.0

	# 2. Gentle depressed turquoise lotus pond basin on the east side
	if z > -21.0 and z < 36.0 and x < 44.0:
		var shore := _pond_shore_x(z)
		var dx := x - shore
		if dx > -1.2:
			var depth_in := clampf((dx + 1.2) / 4.2, 0.0, 1.0)
			var z_env := clampf((z + 21.0) / 4.5, 0.0, 1.0) * clampf((36.0 - z) / 5.0, 0.0, 1.0)
			var far_bank := clampf((44.0 - x) / 6.0, 0.0, 1.0)
			h -= depth_in * z_env * far_bank * 1.55

	# 3. North creek under stone bridge (z ~ -22, x ~ -6..+10)
	var creek_d := absf(x + 2.0 - sin(z * 0.16) * 2.0)
	if z < -16.5 and z > -32.0 and creek_d < 3.6:
		var cf := 1.0 - (creek_d / 3.6)
		h = minf(h, -0.95 * cf * cf)

	# 4. Gentle scenic rolling Jiangnan hills enclosing the far perimeter (r > 38m)
	var r := Vector2(x, z).length()
	if r > 36.0:
		var hf := clampf((r - 36.0) / 26.0, 0.0, 1.0)
		var undul := 0.55 + 0.45 * sin(x * 0.09 + 0.5) * cos(z * 0.08)
		h += hf * hf * (7.5 * undul + 2.2)

	return h

func _get_terrain_splat(x: float, z: float, h: float) -> Color:
	var stone := 0.0
	var dirt := 0.0
	var mud := 0.0

	# Courtyard stone flagstone terrace around stone table, porch & farmhouse front!
	var in_yard_x := x >= -4.2 and x <= 5.4
	var in_yard_z := z >= -5.6 and z <= 9.2
	if in_yard_x and in_yard_z:
		var ex := minf(x - (-4.2), 5.4 - x)
		var ez := minf(z - (-5.6), 9.2 - z)
		stone = clampf(minf(ex, ez) / 1.4, 0.0, 1.0)
	# Stepping stone strip leading to wooden dock
	if x > 4.0 and x < 7.6 and absf(z + 0.4) < 1.55:
		stone = maxf(stone, clampf(1.0 - absf(z + 0.4) / 1.55, 0.0, 1.0) * 0.88)

	# Winding countryside dirt road
	var rd := _road_dist(x, z)
	if rd < 2.6:
		dirt = clampf(1.0 - (rd - 1.1) / 1.5, 0.0, 1.0)
	# Dirt lane around garden plots & drying rack
	if x > -10.8 and x < -3.2 and z > -1.2 and z < 14.4:
		dirt = maxf(dirt, 0.58)

	# Muddy pond bank & underwater bed
	if h < -0.05:
		mud = clampf((-h) / 0.55, 0.0, 1.0)

	return Color(stone, dirt, mud, 1.0)

func _build_sky_and_lighting() -> void:
	env_res = Environment.new()
	env_res.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = mat_lib.sky_mat
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.56, 0.68, 0.82)
	env_res.ambient_light_energy = 0.38
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 0.86
	env_res.fog_enabled = true
	env_res.fog_mode = Environment.FOG_MODE_DEPTH
	env_res.fog_light_color = Color(0.64, 0.82, 0.94)
	env_res.fog_density = 0.0045
	env_res.fog_depth_begin = 38.0
	env_res.fog_depth_end = 105.0
	env_res.glow_enabled = true
	env_res.glow_intensity = 0.16
	env_res.glow_bloom = 0.04

	env_node = WorldEnvironment.new()
	env_node.environment = env_res
	add_child(env_node)

	sun_light = DirectionalLight3D.new()
	sun_light.light_energy = 0.78
	sun_light.light_color = Color(1.0, 0.95, 0.86)
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.1
	sun_light.directional_shadow_max_distance = 75.0
	sun_light.rotation_degrees = Vector3(-44.0, -36.0, 0.0)
	add_child(sun_light)

	# Warm evening/night porch & courtyard lights
	porch_light = OmniLight3D.new()
	porch_light.position = Vector3(0.4, 2.5, -5.0)
	porch_light.light_color = Color(1.0, 0.76, 0.36)
	porch_light.omni_range = 13.5
	porch_light.light_energy = 0.0
	add_child(porch_light)

	bench_light = OmniLight3D.new()
	bench_light.position = Vector3(4.2, 1.8, 3.6)
	bench_light.light_color = Color(1.0, 0.78, 0.42)
	bench_light.omni_range = 10.5
	bench_light.light_energy = 0.0
	add_child(bench_light)

func _build_terrain_and_water() -> void:
	# Smooth sculpted 96x96 heightfield terrain mesh with 4-layer splat vertex colors!
	var grid_n := 96
	var size := WORLD_HALF * 2.0
	var step := size / float(grid_n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var heights: Array[float] = []
	var colors: Array[Color] = []
	heights.resize((grid_n + 1) * (grid_n + 1))
	colors.resize((grid_n + 1) * (grid_n + 1))

	for iz in range(grid_n + 1):
		var z := -WORLD_HALF + float(iz) * step
		for ix in range(grid_n + 1):
			var x := -WORLD_HALF + float(ix) * step
			var idx := iz * (grid_n + 1) + ix
			var h := get_terrain_height(x, z)
			heights[idx] = h
			colors[idx] = _get_terrain_splat(x, z, h)

	for iz in range(grid_n):
		for ix in range(grid_n):
			var i00 := iz * (grid_n + 1) + ix
			var i10 := i00 + 1
			var i01 := (iz + 1) * (grid_n + 1) + ix
			var i11 := i01 + 1

			var x0 := -WORLD_HALF + float(ix) * step
			var z0 := -WORLD_HALF + float(iz) * step
			var x1 := x0 + step
			var z1 := z0 + step

			var v00 := Vector3(x0, heights[i00], z0)
			var v10 := Vector3(x1, heights[i10], z0)
			var v01 := Vector3(x0, heights[i01], z1)
			var v11 := Vector3(x1, heights[i11], z1)

			st.set_color(colors[i00]); st.set_uv(Vector2(x0, z0) * 0.2); st.add_vertex(v00)
			st.set_color(colors[i10]); st.set_uv(Vector2(x1, z0) * 0.2); st.add_vertex(v10)
			st.set_color(colors[i11]); st.set_uv(Vector2(x1, z1) * 0.2); st.add_vertex(v11)

			st.set_color(colors[i00]); st.set_uv(Vector2(x0, z0) * 0.2); st.add_vertex(v00)
			st.set_color(colors[i11]); st.set_uv(Vector2(x1, z1) * 0.2); st.add_vertex(v11)
			st.set_color(colors[i01]); st.set_uv(Vector2(x0, z1) * 0.2); st.add_vertex(v01)

	st.generate_normals()
	st.generate_tangents()
	var terrain_mesh := st.commit()
	var terrain_mi := MeshInstance3D.new()
	terrain_mi.mesh = terrain_mesh
	terrain_mi.material_override = mat_lib.terrain_mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain_mi)

	# Reflective Animated Turquoise Lotus Lake Plane!
	var wm := PlaneMesh.new()
	wm.size = Vector2(56.0, 68.0)
	wm.subdivide_width = 48
	wm.subdivide_depth = 56
	water_mesh = MeshInstance3D.new()
	water_mesh.mesh = wm
	water_mesh.position = Vector3(22.0, WATER_Y, 4.0)
	water_mesh.material_override = mat_lib.water_mat
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mesh)

func _build_architecture_and_props() -> void:
	# 1. Iconic 2-Story Jiangnan White-Wall Dark-Tile Farmhouse
	_spawn_glb("farmhouse.glb", Vector3(FARMHOUSE_POS.x, 0.0, FARMHOUSE_POS.y), 0.0, 1.0)

	# 2. Courtyard Landmarks (exact cozy layout matching photo-1.jpg!)
	_spawn_glb("stone_table_set.glb", STONE_TABLE_POS, 0.2, 1.08)
	_spawn_glb("drying_pergola.glb", DRYING_POS, 0.14, 1.05)
	_spawn_glb("wooden_dock.glb", Vector3(7.6, -0.42, -0.4), PI * 0.5, 1.05)
	_spawn_glb("stone_bench.glb", Vector3(4.4, 0.0, 3.8), -PI * 0.42, 1.05)
	_spawn_glb("water_jar.glb", Vector3(4.5, 0.0, 6.2), 0.0, 1.15)
	_spawn_glb("water_jar.glb", Vector3(-6.2, 0.0, 15.2), 0.6, 1.05)
	_spawn_glb("wheelbarrow.glb", Vector3(4.6, 0.0, 8.8), -0.85, 1.10)

	# 3. Scenic Arched Jiangnan Village Stone Bridge across the northern stream!
	_spawn_glb("stone_bridge.glb", Vector3(-2.0, -0.25, -22.2), 0.06, 1.15)

	# 4. Rustic Swaying Clothesline by the left yard & camphor tree (matching photo-1.jpg!)
	var cl_root := Node3D.new()
	cl_root.position = Vector3(-7.6, 0.0, -2.2)
	cl_root.rotation.y = 0.28
	add_child(cl_root)

	var pole_m := CylinderMesh.new()
	pole_m.top_radius = 0.045; pole_m.bottom_radius = 0.055; pole_m.height = 2.05
	for px in [-2.2, 2.2]:
		var pmi := MeshInstance3D.new()
		pmi.mesh = pole_m
		pmi.position = Vector3(px, 1.0, 0.0)
		pmi.material_override = mat_lib.mats["mat_bamboo_pole"]
		cl_root.add_child(pmi)
	var line_m := CylinderMesh.new()
	line_m.top_radius = 0.012; line_m.bottom_radius = 0.012; line_m.height = 4.45
	var lmi := MeshInstance3D.new()
	lmi.mesh = line_m
	lmi.position = Vector3(0.0, 1.88, 0.0)
	lmi.rotation.z = PI * 0.5
	lmi.material_override = mat_lib.mats["mat_rope"]
	cl_root.add_child(lmi)

	var shirt_tints: Array[Color] = [
		Color(1.0, 1.0, 1.0), Color(0.76, 0.90, 1.0), Color(1.0, 0.78, 0.84),
		Color(1.0, 0.94, 0.64), Color(0.84, 0.98, 0.84)
	]
	var shirt_quad := QuadMesh.new()
	shirt_quad.size = Vector2(0.72, 0.86)
	for i in range(5):
		var pivot := Node3D.new()
		pivot.position = Vector3(-1.55 + float(i) * 0.78, 1.86, 0.0)
		var sm := MeshInstance3D.new()
		sm.mesh = shirt_quad
		sm.position = Vector3(0.0, -0.44, 0.0)
		sm.material_override = mat_lib.make_foliage_card_mat("card_laundry_shirt.png", 1, 0.06, shirt_tints[i])
		pivot.add_child(sm)
		cl_root.add_child(pivot)
		laundry_items.append(pivot)

	# 5. Rustic Countryside Wooden Fence along the left dirt lane & rice paddy border
	var post_m := CylinderMesh.new()
	post_m.top_radius = 0.05; post_m.bottom_radius = 0.06; post_m.height = 0.95
	var rail_m := BoxMesh.new()
	rail_m.size = Vector3(0.07, 0.08, 2.3)
	for i in range(7):
		var fz := 0.5 + float(i) * 2.2
		var fx := -11.4
		var fy := get_terrain_height(fx, fz)
		var pm := MeshInstance3D.new()
		pm.mesh = post_m
		pm.position = Vector3(fx, fy + 0.45, fz)
		pm.material_override = mat_lib.mats["mat_wood"]
		add_child(pm)
		if i < 6:
			for ry in [0.35, 0.72]:
				var rm := MeshInstance3D.new()
				rm.mesh = rail_m
				rm.position = Vector3(fx, fy + ry, fz + 1.1)
				rm.material_override = mat_lib.mats["mat_wood"]
				add_child(rm)

	# 6. Rural Wooden Utility Poles along the distant rice paddy lane (iconic photo-1.jpg detail!)
	var upole := CylinderMesh.new()
	upole.top_radius = 0.08; upole.bottom_radius = 0.12; upole.height = 6.5
	for upos in [Vector2(-16.5, -14.0), Vector2(-12.5, -24.5), Vector2(6.0, -24.0)]:
		var uh := get_terrain_height(upos.x, upos.y)
		var up := MeshInstance3D.new()
		up.mesh = upole
		up.position = Vector3(upos.x, uh + 3.2, upos.y)
		up.material_override = mat_lib.mats["mat_dark_wood"]
		add_child(up)

# ==========================================================
# STUDIO GHIBLI 3D TREES (Gnarled Blender Trunks + Layered Leaf Card Canopies!)
# & THOUSANDS OF INSTANCED WIND-SWAYING GRASS, FLOWERS, REEDS & LOTUS!
# ==========================================================
func _make_crossed_card_mesh(w: float, h: float, bottom_pivot: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := 0.0 if bottom_pivot else -h * 0.5
	var y1 := h if bottom_pivot else h * 0.5
	var hw := w * 0.5
	for ang in [0.0, PI * 0.5]:
		var ca := cos(ang); var sa := sin(ang)
		var p0 := Vector3(-hw * ca, y0, -hw * sa)
		var p1 := Vector3( hw * ca, y0,  hw * sa)
		var p2 := Vector3( hw * ca, y1,  hw * sa)
		var p3 := Vector3(-hw * ca, y1, -hw * sa)
		var n := Vector3(0.0, 1.0, 0.0) # Soft upward Ghibli canopy/grass normal for lush shading!
		st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(p3)
	return st.commit()

func _make_puff_mesh(size: float) -> ArrayMesh:
	# 3-plane star-crossed watercolor foliage puff with outward spherical normals!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs := size * 0.5
	for rot_y in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
		var ca := cos(rot_y); var sa := sin(rot_y)
		var p0 := Vector3(-hs * ca, -hs, -hs * sa)
		var p1 := Vector3( hs * ca, -hs,  hs * sa)
		var p2 := Vector3( hs * ca,  hs,  hs * sa)
		var p3 := Vector3(-hs * ca,  hs, -hs * sa)
		var n := Vector3(0.0, 0.85, 0.25).normalized()
		st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(p3)
	return st.commit()

func _build_foliage_and_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 202607

	# 1. GRAND CAMPHOR TREE beside farmhouse + 16 Village & Hillside Trees!
	var leaf_mat := mat_lib.make_foliage_card_mat("card_leaf_cluster.png", 2, 0.11, Color(1.0, 1.0, 0.96))
	var puff_transforms: Array[Transform3D] = []

	var tree_spots: Array[Array] = [
		[Vector2(-6.6, -6.2), 1.32, 1.0, 62],  # Hero giant camphor tree behind farmhouse left!
		[Vector2(-14.5, -10.0), 0.95, 1.2, 26],
		[Vector2(-18.5, 4.0), 1.05, 2.1, 28],
		[Vector2(-12.0, 18.5), 0.95, 0.6, 26],
		[Vector2(-24.0, -18.0), 1.15, 3.0, 26],
		[Vector2(-8.0, -28.0), 1.20, 1.5, 28],
		[Vector2(8.5, -24.5), 1.10, 2.4, 26],
		[Vector2(16.0, -21.0), 1.05, 0.4, 26],
		[Vector2(-28.0, -4.0), 1.25, 1.9, 24],
		[Vector2(-26.0, 16.0), 1.15, 0.9, 24],
		[Vector2(2.0, 24.0), 1.00, 2.6, 24],
		[Vector2(24.0, -18.0), 1.30, 1.1, 24],
		[Vector2(34.0, -8.0), 1.35, 2.2, 24],
		[Vector2(36.0, 14.0), 1.30, 0.7, 24],
		[Vector2(-18.0, -34.0), 1.35, 1.8, 24],
		[Vector2(2.0, -36.0), 1.40, 2.9, 24],
	]

	for ts in tree_spots:
		var tpos2: Vector2 = ts[0]
		var tsc: float = ts[1]
		var trot: float = ts[2]
		var npuffs: int = ts[3]
		var th := get_terrain_height(tpos2.x, tpos2.y)
		_spawn_glb("camphor_trunk.glb", Vector3(tpos2.x, th, tpos2.y), trot, tsc)

		# Pack dense hand-painted watercolor leaf puffs into an organic billowing Ghibli crown!
		for k in range(npuffs):
			var u := rng.randf()
			var v := rng.randf()
			var theta := u * TAU
			var phi := acos(1.0 - v * 1.18) # Upper-biased lush dome
			var rad := rng.randf_range(0.55, 3.45) * tsc
			var px := tpos2.x + sin(phi) * cos(theta) * rad * 1.15
			var py := th + 3.8 * tsc + cos(phi) * rad * 0.78 + rng.randf_range(0.0, 1.2 * tsc)
			var pz := tpos2.y + sin(phi) * sin(theta) * rad * 1.15
			var ps := rng.randf_range(1.65, 2.55) * tsc
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))).scaled(Vector3(ps, ps * 0.85, ps))
			puff_transforms.append(Transform3D(b, Vector3(px, py, pz)))

	var canopy_mm := MultiMesh.new()
	canopy_mm.transform_format = MultiMesh.TRANSFORM_3D
	canopy_mm.mesh = _make_puff_mesh(1.15)
	canopy_mm.instance_count = puff_transforms.size()
	for i in range(puff_transforms.size()):
		canopy_mm.set_instance_transform(i, puff_transforms[i])
	var canopy_mmi := MultiMeshInstance3D.new()
	canopy_mmi.multimesh = canopy_mm
	canopy_mmi.material_override = leaf_mat
	add_child(canopy_mmi)

	# 2. PONDSIDE WEEPING WILLOWS (Curved trunks + swaying drooping willow frond curtains!)
	var willow_mat := mat_lib.make_foliage_card_mat("card_willow.png", 1, 0.22, Color(1.0, 1.0, 0.96))
	var willow_quad := _make_crossed_card_mesh(2.2, 2.8, false)
	var willow_xforms: Array[Transform3D] = []
	for wspec in [
		[Vector2(6.8, 10.6), 1.15, -0.4],
		[Vector2(7.4, -10.8), 1.10, 0.35],
		[Vector2(18.5, 22.0), 1.25, 2.2]
	]:
		var wp2: Vector2 = wspec[0]
		var wsc: float = wspec[1]
		var wrot: float = wspec[2]
		var wh := get_terrain_height(wp2.x, wp2.y)
		_spawn_glb("willow_trunk.glb", Vector3(wp2.x, wh, wp2.y), wrot, wsc)
		for k in range(22):
			var ang := rng.randf() * TAU
			var rr := rng.randf_range(0.6, 2.8) * wsc
			var cx := wp2.x + cos(ang) * rr + cos(wrot) * 0.8
			var cz := wp2.y + sin(ang) * rr
			var cy := wh + rng.randf_range(2.6, 4.0) * wsc
			var s := rng.randf_range(0.95, 1.45) * wsc
			var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(s, s, s))
			willow_xforms.append(Transform3D(b, Vector3(cx, cy, cz)))

	var wil_mm := MultiMesh.new()
	wil_mm.transform_format = MultiMesh.TRANSFORM_3D
	wil_mm.mesh = willow_quad
	wil_mm.instance_count = willow_xforms.size()
	for i in range(willow_xforms.size()):
		wil_mm.set_instance_transform(i, willow_xforms[i])
	var wil_mmi := MultiMeshInstance3D.new()
	wil_mmi.multimesh = wil_mm
	wil_mmi.material_override = willow_mat
	add_child(wil_mmi)

	# 3. 950 WIND-SWAYING RICE PADDY & MEADOW GRASS TUFTS (MultiMesh!)
	var grass_mat := mat_lib.make_foliage_card_mat("card_grass.png", 0, 0.16, Color(1.0, 1.0, 0.96))
	var grass_xforms: Array[Transform3D] = []
	for _i in range(1100):
		var gx := rng.randf_range(-42.0, 32.0)
		var gz := rng.randf_range(-38.0, 36.0)
		var gh := get_terrain_height(gx, gz)
		if gh < -0.04:
			continue
		# Skip paved courtyard, farmhouse pad, garden beds, and center of dirt road
		if gx > -10.8 and gx < 6.2 and gz > -13.5 and gz < 14.5:
			continue
		if _road_dist(gx, gz) < 1.85:
			continue
		var gs := rng.randf_range(0.75, 1.45)
		var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(gs, gs * rng.randf_range(0.85, 1.35), gs))
		grass_xforms.append(Transform3D(b, Vector3(gx, gh - 0.04, gz)))

	var gr_mm := MultiMesh.new()
	gr_mm.transform_format = MultiMesh.TRANSFORM_3D
	gr_mm.mesh = _make_crossed_card_mesh(0.95, 0.85, true)
	gr_mm.instance_count = grass_xforms.size()
	for i in range(grass_xforms.size()):
		gr_mm.set_instance_transform(i, grass_xforms[i])
	var gr_mmi := MultiMeshInstance3D.new()
	gr_mmi.multimesh = gr_mm
	gr_mmi.material_override = grass_mat
	gr_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gr_mmi)

	# 4. 160 CHEERFUL GOLDEN & PINK WILDFLOWER BUSHES lining courtyard edges, steps & pond bank!
	var flw_mat := mat_lib.make_foliage_card_mat("card_wildflower.png", 0, 0.10, Color(1.0, 1.0, 0.98))
	var flw_xforms: Array[Transform3D] = []
	for _i in range(190):
		var fx := rng.randf_range(-16.0, 12.0)
		var fz := rng.randf_range(-14.0, 22.0)
		var fh := get_terrain_height(fx, fz)
		if fh < -0.05:
			continue
		# Cluster along yard borders, pond edge, and lane verges (not middle of stone paving or plots)
		if fx > -3.5 and fx < 4.5 and fz > -5.5 and fz < 8.5:
			continue
		if fx > -10.2 and fx < -3.6 and fz > 4.0 and fz < 13.8:
			continue
		if fx > -5.2 and fx < 5.2 and fz > -13.0 and fz < -4.5:
			continue
		if _road_dist(fx, fz) < 1.55:
			continue
		var fs := rng.randf_range(0.70, 1.25)
		var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(fs, fs, fs))
		flw_xforms.append(Transform3D(b, Vector3(fx, fh - 0.03, fz)))

	var flw_mm := MultiMesh.new()
	flw_mm.transform_format = MultiMesh.TRANSFORM_3D
	flw_mm.mesh = _make_crossed_card_mesh(0.95, 0.78, true)
	flw_mm.instance_count = flw_xforms.size()
	for i in range(flw_xforms.size()):
		flw_mm.set_instance_transform(i, flw_xforms[i])
	var flw_mmi := MultiMeshInstance3D.new()
	flw_mmi.multimesh = flw_mm
	flw_mmi.material_override = flw_mat
	flw_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flw_mmi)

	# 5. 180 POND SHORELINE REEDS & CATTAILS framing the turquoise water!
	var reed_mat := mat_lib.make_foliage_card_mat("card_reeds.png", 0, 0.14, Color(1.0, 1.0, 0.96))
	var reed_xforms: Array[Transform3D] = []
	for k in range(180):
		var rz := rng.randf_range(-17.0, 28.0)
		var rx := _pond_shore_x(rz) + rng.randf_range(-0.9, 1.1)
		if absf(rz - 0.3) < 3.1:
			continue # Keep wooden dock & moored rowboat cleanly framed!
		var rh := get_terrain_height(rx, rz)
		var rs := rng.randf_range(0.85, 1.55)
		var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(rs, rs, rs))
		reed_xforms.append(Transform3D(b, Vector3(rx, maxf(rh, WATER_Y - 0.18), rz)))

	var rd_mm := MultiMesh.new()
	rd_mm.transform_format = MultiMesh.TRANSFORM_3D
	rd_mm.mesh = _make_crossed_card_mesh(1.15, 1.35, true)
	rd_mm.instance_count = reed_xforms.size()
	for i in range(reed_xforms.size()):
		rd_mm.set_instance_transform(i, reed_xforms[i])
	var rd_mmi := MultiMeshInstance3D.new()
	rd_mmi.multimesh = rd_mm
	rd_mmi.material_override = reed_mat
	rd_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rd_mmi)

	# 6. FLOATING TURQUOISE POND LOTUS PADS & BLOOMING PINK LOTUS FLOWERS!
	var pad_mat := mat_lib.make_foliage_card_mat("card_lotus_pad.png", 2, 0.03, Color(1.0, 1.0, 0.96))
	var lot_mat := mat_lib.make_foliage_card_mat("card_lotus_flower.png", 2, 0.04, Color(1.0, 1.0, 1.0))
	var pad_plane := PlaneMesh.new()
	pad_plane.size = Vector2(1.05, 1.05)
	var pad_xforms: Array[Transform3D] = []
	var fl_xforms: Array[Transform3D] = []
	for _i in range(95):
		var lz := rng.randf_range(-16.0, 26.0)
		var lx := _pond_shore_x(lz) + rng.randf_range(1.6, 22.0)
		if Vector2(lx, lz).distance_to(Vector2(10.6, 0.4)) < 3.4:
			continue # Keep moored rowboat water clear!
		var ls := rng.randf_range(0.65, 1.30)
		var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(ls, 1.0, ls))
		pad_xforms.append(Transform3D(b, Vector3(lx, WATER_Y + 0.035, lz)))
		if rng.randf() < 0.34:
			var fb := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(ls * 0.55, 1.0, ls * 0.55))
			fl_xforms.append(Transform3D(fb, Vector3(lx, WATER_Y + 0.075, lz)))

	var pad_mm := MultiMesh.new()
	pad_mm.transform_format = MultiMesh.TRANSFORM_3D
	pad_mm.mesh = pad_plane
	pad_mm.instance_count = pad_xforms.size()
	for i in range(pad_xforms.size()):
		pad_mm.set_instance_transform(i, pad_xforms[i])
	var pad_mmi := MultiMeshInstance3D.new()
	pad_mmi.multimesh = pad_mm
	pad_mmi.material_override = pad_mat
	pad_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pad_mmi)

	var lot_mm := MultiMesh.new()
	lot_mm.transform_format = MultiMesh.TRANSFORM_3D
	lot_mm.mesh = pad_plane
	lot_mm.instance_count = fl_xforms.size()
	for i in range(fl_xforms.size()):
		lot_mm.set_instance_transform(i, fl_xforms[i])
	var lot_mmi := MultiMeshInstance3D.new()
	lot_mmi.multimesh = lot_mm
	lot_mmi.material_override = lot_mat
	lot_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lot_mmi)

# ==========================================================
# 8 RAISED WOOD-FRAMED 3D VEGETABLE BEDS WITH REAL SCULPTED CROPS
# ==========================================================
func _build_garden_plots() -> void:
	var frame_x := BoxMesh.new(); frame_x.size = Vector3(2.45, 0.18, 0.12)
	var frame_z := BoxMesh.new(); frame_z.size = Vector3(0.12, 0.18, 1.82)
	var soil_m  := BoxMesh.new(); soil_m.size  = Vector3(2.26, 0.14, 1.62)

	for i in range(8):
		var root := Node3D.new()
		root.position = PLOT_POSITIONS[i]
		add_child(root)

		# Hand-painted rustic cedar border planks
		for sz in [-0.85, 0.85]:
			var fx := MeshInstance3D.new(); fx.mesh = frame_x; fx.position = Vector3(0, 0.09, sz)
			fx.material_override = mat_lib.mats["mat_wood"]; root.add_child(fx)
		for sx in [-1.18, 1.18]:
			var fz := MeshInstance3D.new(); fz.mesh = frame_z; fz.position = Vector3(sx, 0.09, 0)
			fz.material_override = mat_lib.mats["mat_wood"]; root.add_child(fz)

		# Furrowed textured soil bed (toggles dry/wet shader material when watered!)
		var soil := MeshInstance3D.new()
		soil.mesh = soil_m
		soil.position = Vector3(0, 0.08, 0)
		soil.material_override = mat_lib.soil_dry_mat
		root.add_child(soil)

		var crop_holder := Node3D.new()
		crop_holder.position = Vector3(0, 0.14, 0)
		root.add_child(crop_holder)

		var badge := _make_label3d("★ 熟", Color(1.0, 0.95, 0.52), Vector3(0, 1.25, 0), 0.009)
		badge.visible = false
		root.add_child(badge)

		plot_visuals.append({
			"root": root,
			"soil": soil,
			"holder": crop_holder,
			"badge": badge,
			"rendered_crop": ""
		})

	# Soft glowing golden selection frame when standing near a plot
	var rm := BoxMesh.new(); rm.size = Vector3(2.60, 0.04, 1.98)
	plot_ring = MeshInstance3D.new()
	plot_ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.94, 0.56, 0.34)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plot_ring.material_override = rmat
	plot_ring.visible = false
	add_child(plot_ring)

func _rebuild_plot_crop_meshes(idx: int, crop_id: String) -> void:
	var vis: Dictionary = plot_visuals[idx]
	var holder: Node3D = vis["holder"]
	for c in holder.get_children():
		c.queue_free()
	vis["rendered_crop"] = crop_id
	if crop_id == "":
		return
	var scn: PackedScene = crop_scenes.get(crop_id, crop_scenes["bokchoy"])
	var spots: Array[Vector3] = [
		Vector3(-0.62, 0.0, -0.36), Vector3(0.0, 0.0, -0.36), Vector3(0.62, 0.0, -0.36),
		Vector3(-0.62, 0.0,  0.36), Vector3(0.0, 0.0,  0.36), Vector3(0.62, 0.0,  0.36)
	]
	for k in range(spots.size()):
		var inst := scn.instantiate() as Node3D
		inst.position = spots[k]
		inst.rotation.y = float(k) * 1.15 + float(idx) * 0.4
		mat_lib.apply_materials_to_glb(inst)
		holder.add_child(inst)

# ==========================================================
# VEHICLES, WHITE CAT, POULTRY, WATERFOWL & 3 STORY NPCS
# ==========================================================
func _build_vehicles_and_cast() -> void:
	# 1. Rideable Black Electric Scooter + real Night Headlight SpotLight3D!
	scooter_node = _spawn_glb("scooter.glb", SCOOTER_HOME, 0.55, 1.05)
	scooter_spot = SpotLight3D.new()
	scooter_spot.position = Vector3(0.0, 0.95, 0.65)
	scooter_spot.rotation_degrees = Vector3(-12.0, 180.0, 0.0)
	scooter_spot.light_color = Color(1.0, 0.94, 0.72)
	scooter_spot.spot_range = 14.0
	scooter_spot.spot_angle = 36.0
	scooter_spot.light_energy = 0.0
	scooter_node.add_child(scooter_spot)

	# 2. Rowable Wooden Rowboat moored beside wooden dock!
	boat_node = _spawn_glb("rowboat.glb", BOAT_HOME, -0.35, 1.10)

	# 3. White Cat 小白
	cat_node = _spawn_glb("cat_white.glb", CAT_HOME, -0.6, 1.15)
	cat_tail = cat_node.find_child("TailPivot", true, false) as Node3D
	cat_head = cat_node.find_child("HeadPivot", true, false) as Node3D

	# 4. Courtyard Rooster & 3 Hens
	var ch_specs: Array[Dictionary] = [
		{"glb": "rooster.glb", "pos": Vector3(-2.4, 0.0, 0.4), "sc": 1.15},
		{"glb": "hen.glb",     "pos": Vector3(-3.8, 0.0, 2.8), "sc": 1.08},
		{"glb": "hen.glb",     "pos": Vector3( 1.8, 0.0, 1.4), "sc": 1.05},
		{"glb": "hen.glb",     "pos": Vector3(-1.8, 0.0, 7.6), "sc": 1.05}
	]
	for sp in ch_specs:
		var p: Vector3 = sp["pos"]
		var ch_n := _spawn_glb(String(sp["glb"]), p, randf() * TAU, float(sp["sc"]))
		chickens.append({
			"node": ch_n,
			"target": p + Vector3(randf_range(-2.2, 2.2), 0.0, randf_range(-2.2, 2.2)),
			"pause": randf_range(1.0, 3.0),
			"phase": randf() * TAU
		})

	chicken_egg_node = Node3D.new()
	chicken_egg_node.position = Vector3(-3.5, 0.0, -0.6)
	var em := SphereMesh.new(); em.radius = 0.10; em.height = 0.24
	var emat := StandardMaterial3D.new(); emat.albedo_color = Color(0.98, 0.94, 0.82)
	for ex in [-0.10, 0.08]:
		var emi := MeshInstance3D.new(); emi.mesh = em; emi.position = Vector3(ex, 0.09, 0.0)
		emi.material_override = emat; chicken_egg_node.add_child(emi)
	chicken_egg_node.add_child(_make_label3d("● 鸡蛋", Color(1.0, 0.95, 0.72), Vector3(0, 0.58, 0), 0.0075))
	add_child(chicken_egg_node)

	# 5. Swimming White Geese & Mallard Ducks in the Turquoise Lotus Pond!
	var wf_specs: Array[Dictionary] = [
		{"glb": "goose.glb", "pos": Vector3(11.4, WATER_Y, 4.2),  "spd": 1.15, "sc": 1.15},
		{"glb": "goose.glb", "pos": Vector3(14.8, WATER_Y, -3.5), "spd": 1.05, "sc": 1.10},
		{"glb": "duck.glb",  "pos": Vector3(9.6,  WATER_Y, 7.2),  "spd": 1.35, "sc": 1.15},
		{"glb": "duck.glb",  "pos": Vector3(13.2, WATER_Y, 8.6),  "spd": 1.20, "sc": 1.10},
		{"glb": "duck.glb",  "pos": Vector3(12.2, WATER_Y, -6.5), "spd": 1.10, "sc": 1.10}
	]
	for wf in wf_specs:
		var wn := _spawn_glb(String(wf["glb"]), wf["pos"], randf() * TAU, float(wf["sc"]))
		waterfowl.append({
			"node": wn,
			"target": Vector3(randf_range(9.5, 22.0), WATER_Y, randf_range(-10.0, 16.0)),
			"speed": float(wf["spd"]),
			"phase": randf() * TAU
		})

	duck_egg_node = Node3D.new()
	duck_egg_node.position = Vector3(6.0, 0.0, 7.2)
	var demat := StandardMaterial3D.new(); demat.albedo_color = Color(0.76, 0.94, 0.92)
	var demi := MeshInstance3D.new(); demi.mesh = em; demi.position = Vector3(0, 0.09, 0)
	demi.material_override = demat; duck_egg_node.add_child(demi)
	duck_egg_node.add_child(_make_label3d("● 鸭蛋", Color(0.76, 0.96, 1.0), Vector3(0, 0.58, 0), 0.0075))
	add_child(duck_egg_node)

	# 6. 3 Sculpted Animal Crossing 3D Visiting Story NPCs!
	var npc_defs: Array[Dictionary] = [
		{
			"id": "grandma_wang", "name": "隔壁王奶奶", "role": "热心肠老邻",
			"glb": "npc_grandma.glb", "portrait": "npc_grandma.png",
			"pos": Vector3(-2.4, 0.0, 11.4), "rot": 2.4,
			"quest_id": "q_grandma_veggies", "need_item": "bokchoy", "need_count": 2, "reward": 120,
			"intro": [
				"囡囡呀，回到外婆这间白墙黛瓦的老院子住得可还舒心？",
				"菜畦里的嫩青菜长得真水灵，帮奶奶采 2 份【嫩青菜】来，奶奶给你 120 铜钱！"
			],
			"done": [
				"哎哟，这青菜还沾着晨露呢！拿好 120 铜钱，中午来奶奶家尝鲜汤！",
				"门前那辆小电驴刚充满电，骑着它沿着左边的乡道一直骑到北边拱桥兜风最惬意啦！"
			]
		},
		{
			"id": "postman_ming", "name": "邮递员阿明", "role": "乡道信使",
			"glb": "npc_postman.glb", "portrait": "npc_postman.png",
			"pos": Vector3(-11.2, 0.0, -3.4), "rot": 1.15,
			"quest_id": "q_ming_watermelon", "need_item": "chilled_watermelon", "need_count": 1, "reward": 240,
			"intro": [
				"嘿！给你送来这封盛夏手账信！一路穿过绿油油的稻田乡道太热啦！",
				"要是能在屋檐土灶做 1 份【冰镇西瓜凉茶】给我解暑，我付你 240 铜钱！"
			],
			"done": [
				"哇——冰凉甘甜！这才是江南盛夏的味道！收好 240 铜钱，下回送信还来串门！",
				"木栈道那艘小木船修好了，划到荷塘深处赏荷垂钓还能钓到稀有的荷塘锦鲤哦！"
			]
		},
		{
			"id": "painter_lin", "name": "写生画家林川", "role": "寻夏游人",
			"glb": "npc_painter.glb", "portrait": "npc_painter.png",
			"pos": Vector3(4.9, 0.0, 1.4), "rot": -1.35,
			"quest_id": "q_lin_carp", "need_item": "carp", "need_count": 1, "reward": 180,
			"intro": [
				"你好！你这座白墙黛瓦的立体农家小院配碧绿荷塘，随手旋转视角每个角度都像宫崎骏动画！",
				"我想画一幅《荷风跃鱼图》，能去木栈道甩竿帮我钓 1 条【活鲫鱼】吗？酬劳 180 铜钱！"
			],
			"done": [
				"太生动了！鱼鳞在阳光下闪着银光，这幅夏景写生终于圆满了，180 铜钱请收下！",
				"试着拖动屏幕 360° 环视小院，或者切换傍晚和夏夜，农舍暖灯配满塘萤火虫美极了！"
			]
		}
	]

	for nd in npc_defs:
		var p: Vector3 = nd["pos"]
		p.y = get_terrain_height(p.x, p.z)
		var nn := _spawn_glb(String(nd["glb"]), p, float(nd["rot"]), 1.12)
		nn.add_child(_make_label3d(String(nd["name"]), Color(1.0, 0.98, 0.90), Vector3(0, 1.85, 0), 0.0085))
		nd["node"] = nn
		nd["head"] = nn.find_child("HeadPivot", true, false)
		npcs.append(nd)

	# Wooden painting easel beside Painter Lin!
	var easel := Node3D.new()
	easel.position = Vector3(5.6, 0.0, 1.0)
	easel.rotation.y = -1.2
	var legm := CylinderMesh.new(); legm.top_radius = 0.022; legm.bottom_radius = 0.026; legm.height = 1.45
	for ex in [-0.24, 0.24]:
		var lg := MeshInstance3D.new(); lg.mesh = legm; lg.position = Vector3(ex, 0.68, 0.0); lg.rotation.x = 0.14
		lg.material_override = mat_lib.mats["mat_wood"]; easel.add_child(lg)
	var canv := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(0.68, 0.52, 0.04)
	canv.mesh = cm; canv.position = Vector3(0, 1.08, -0.05); canv.rotation.x = -0.14
	var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.96, 0.94, 0.86)
	canv.material_override = cmat; easel.add_child(canv)
	add_child(easel)

# ==========================================================
# PLAYABLE ARTICULATED 3D PROTAGONIST + 360° FREE ORBIT CAMERA
# ==========================================================
func _build_player_and_camera() -> void:
	player_root = Node3D.new()
	player_root.position = Vector3(-1.4, 0.0, 1.8)
	add_child(player_root)

	hero_model = _spawn_glb("hero.glb", Vector3.ZERO, 0.0, 1.12, player_root)
	hero_torso = hero_model.find_child("TorsoPivot", true, false) as Node3D
	hero_head  = hero_model.find_child("HeadPivot", true, false) as Node3D
	hero_arm_l = hero_model.find_child("ArmLPivot", true, false) as Node3D
	hero_arm_r = hero_model.find_child("ArmRPivot", true, false) as Node3D
	hero_leg_l = hero_model.find_child("LegLPivot", true, false) as Node3D
	hero_leg_r = hero_model.find_child("LegRPivot", true, false) as Node3D

	# Held 3D tool attached cleanly to right hand!
	held_tool_node = Node3D.new()
	held_tool_node.position = Vector3(0.03, -0.28, 0.04)
	if hero_arm_r:
		hero_arm_r.add_child(held_tool_node)
	else:
		hero_model.add_child(held_tool_node)
	_refresh_held_tool_mesh()

	# Smooth Spring-Free 360° Orbit Camera Pivot!
	cam_pivot = Node3D.new()
	cam_pivot.position = player_root.position + Vector3(0.0, 1.25, 0.0)
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 44.0
	camera.near = 0.15
	camera.far = 220.0
	cam_pivot.add_child(camera)
	camera.make_current()
	_sync_camera_transform(1.0)

func _refresh_held_tool_mesh() -> void:
	if not held_tool_node:
		return
	for c in held_tool_node.get_children():
		c.queue_free()
	if ride_mode != RideMode.ON_FOOT:
		return
	var tid := GameState.active_tool
	if tid == GameState.ToolType.HOE:
		var hm := CylinderMesh.new(); hm.top_radius = 0.018; hm.bottom_radius = 0.018; hm.height = 0.95
		var h := MeshInstance3D.new(); h.mesh = hm; h.position = Vector3(0, 0, 0.35); h.rotation.x = PI * 0.45
		h.material_override = mat_lib.mats["mat_wood"]; held_tool_node.add_child(h)
		var bm := BoxMesh.new(); bm.size = Vector3(0.18, 0.03, 0.24)
		var b := MeshInstance3D.new(); b.mesh = bm; b.position = Vector3(0, -0.08, 0.78)
		var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.28, 0.30, 0.34); bmat.metallic = 0.7
		b.material_override = bmat; held_tool_node.add_child(b)
	elif tid == GameState.ToolType.WATERING_CAN:
		var cm := CylinderMesh.new(); cm.top_radius = 0.11; cm.bottom_radius = 0.13; cm.height = 0.22
		var c := MeshInstance3D.new(); c.mesh = cm; c.position = Vector3(0, -0.05, 0.18)
		var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.16, 0.56, 0.86); cmat.roughness = 0.35
		c.material_override = cmat; held_tool_node.add_child(c)
		var sp := CylinderMesh.new(); sp.top_radius = 0.022; sp.bottom_radius = 0.035; sp.height = 0.24
		var s := MeshInstance3D.new(); s.mesh = sp; s.position = Vector3(0, 0.0, 0.36); s.rotation.x = PI * 0.35
		s.material_override = cmat; held_tool_node.add_child(s)
	elif tid == GameState.ToolType.FISHING_ROD:
		var rm := CylinderMesh.new(); rm.top_radius = 0.008; rm.bottom_radius = 0.018; rm.height = 1.85
		var r := MeshInstance3D.new(); r.mesh = rm; r.position = Vector3(0, 0.25, 0.75); r.rotation.x = PI * 0.38
		r.material_override = mat_lib.mats["mat_bamboo_pole"]; held_tool_node.add_child(r)

func _build_ambient_particles() -> void:
	wake_root = Node3D.new()
	add_child(wake_root)

	# 42 Delicate Glowing 3D Night Fireflies!
	var fm := SphereMesh.new(); fm.radius = 0.042; fm.height = 0.084
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.96, 0.48)
	fmat.emission_enabled = true
	fmat.emission = Color(0.92, 1.0, 0.36)
	fmat.emission_energy_multiplier = 2.8
	for _i in range(40):
		var mi := MeshInstance3D.new()
		mi.mesh = fm
		mi.material_override = fmat
		mi.position = Vector3(randf_range(-12.0, 18.0), randf_range(0.6, 3.2), randf_range(-10.0, 16.0))
		mi.visible = false
		add_child(mi)
		fireflies.append({
			"node": mi,
			"base": mi.position,
			"phase": randf() * TAU,
			"spd": randf_range(0.8, 1.8)
		})

	# 80 3D Rain / Autumn Leaf / Spring Petal / Snow Particles around the player!
	var pm := QuadMesh.new(); pm.size = Vector2(0.08, 0.38)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.85, 0.94, 1.0, 0.72)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for _i in range(80):
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = pmat
		mi.visible = false
		add_child(mi)
		weather_flakes.append({
			"node": mi,
			"off": Vector3(randf_range(-14.0, 14.0), randf_range(0.5, 11.0), randf_range(-14.0, 14.0)),
			"spd": randf_range(4.5, 9.5),
			"phase": randf() * TAU
		})
	set_meta("flake_mat", pmat)
	set_meta("flake_mesh", pm)

# ==========================================================
# CAMERA ORBIT, ZOOM & PREVIEW HOOKS
# ==========================================================
func orbit_camera(delta_yaw: float, delta_pitch: float) -> void:
	cam_yaw -= delta_yaw
	cam_pitch = clampf(cam_pitch - delta_pitch, -1.12, -0.14)

func adjust_zoom(delta_dist: float) -> void:
	cam_dist_target = clampf(cam_dist_target + delta_dist, 4.8, 22.0)

func cycle_zoom() -> void:
	if cam_dist_target > 15.0:
		cam_dist_target = 6.2
		GameState.toast_requested.emit("特写视角 · 贴近角色与萌宠（手指划屏可 360° 自由转视角）")
	elif cam_dist_target < 8.5:
		cam_dist_target = 12.2
		GameState.toast_requested.emit("标准庭院视角 · 尽览农舍、菜畦与荷塘")
	else:
		cam_dist_target = 18.5
		GameState.toast_requested.emit("航拍全景 · 饱览江南稻田拱桥与碧绿荷塘")

func _apply_preview_camera_if_requested() -> void:
	var mode := OS.get_environment("PREVIEW_CAM")
	if mode == "closeup":
		player_root.position = Vector3(0.1, 0.0, 5.4)
		hero_model.rotation.y = 0.25
		cam_yaw = 0.22
		cam_pitch = -0.22
		cam_dist = 4.2
		cam_dist_target = 4.2
	elif mode == "pond":
		player_root.position = Vector3(5.6, 0.0, 0.6)
		hero_model.rotation.y = 1.3
		cam_yaw = -1.15
		cam_pitch = -0.34
		cam_dist = 9.5
		cam_dist_target = 9.5
	elif mode == "road":
		player_root.position = Vector3(-11.5, 0.0, -5.0)
		cam_yaw = 0.65
		cam_pitch = -0.36
		cam_dist = 13.5
		cam_dist_target = 13.5
	elif mode == "overview":
		player_root.position = Vector3(-0.8, 0.0, 2.2)
		cam_yaw = -0.38
		cam_pitch = -0.52
		cam_dist = 15.5
		cam_dist_target = 15.5
	_sync_camera_transform(1.0)

func _sync_camera_transform(alpha: float) -> void:
	var target_pt := player_root.position + Vector3(0.0, 1.35, 0.0)
	cam_pivot.position = cam_pivot.position.lerp(target_pt, alpha)
	cam_dist = lerpf(cam_dist, cam_dist_target, alpha)
	var cos_p := cos(cam_pitch)
	var offset := Vector3(
		sin(cam_yaw) * cos_p * cam_dist,
		-sin(cam_pitch) * cam_dist,
		cos(cam_yaw) * cos_p * cam_dist
	)
	var desired := cam_pivot.position + offset
	var ground_y := get_terrain_height(desired.x, desired.z) + 0.65
	if desired.y < ground_y:
		desired.y = ground_y
	camera.global_position = desired
	camera.look_at(cam_pivot.position, Vector3.UP)

# ==========================================================
# ACTIONS, VEHICLES, FARMING & INTERACTIONS
# ==========================================================
func refresh_table_dishes() -> void:
	pass

func trigger_jump_or_horn() -> void:
	if ride_mode == RideMode.SCOOTER:
		SoundSynth.play_scooter_horn()
		GameState.toast_requested.emit("滴滴~ 骑小电驴穿过绿油油的稻田乡道！")
	elif ride_mode == RideMode.BOAT:
		SoundSynth.play_splash()
		_spawn_wake_ring(player_root.position)
	elif jump_y <= 0.02:
		jump_vel = 5.4

func perform_primary_action() -> void:
	action_timer = 0.55

	if ride_mode == RideMode.SCOOTER:
		ride_mode = RideMode.ON_FOOT
		scooter_node.reparent(self, true)
		scooter_node.position.y = get_terrain_height(scooter_node.position.x, scooter_node.position.z)
		player_root.position += Vector3(-1.1, 0.0, 0.6)
		hero_model.position = Vector3.ZERO
		_refresh_held_tool_mesh()
		GameState.toast_requested.emit("停好小电驴，步行漫游小院~")
		return

	if ride_mode == RideMode.BOAT:
		if player_root.position.distance_to(DOCK_POS) < 5.5:
			ride_mode = RideMode.ON_FOOT
			boat_node.reparent(self, true)
			boat_node.position.y = WATER_Y
			player_root.position = Vector3(6.8, get_terrain_height(6.8, -0.4), -0.4)
			hero_model.position = Vector3.ZERO
			_refresh_held_tool_mesh()
			SoundSynth.play_splash()
			GameState.toast_requested.emit("系好小木船缆绳，登上了木栈道")
		else:
			SoundSynth.play_splash()
			GameState.minigame_requested.emit("fishing", {"from_boat": true})
		return

	if _current_target.is_empty():
		if GameState.active_tool == GameState.ToolType.HOE:
			SoundSynth.play_hoe()
		elif GameState.active_tool == GameState.ToolType.WATERING_CAN:
			SoundSynth.play_water()
		return

	var kind := String(_current_target["kind"])
	if kind == "plot":
		_interact_plot(int(_current_target["idx"]))
	elif kind == "cat":
		_interact_cat()
	elif kind == "scooter":
		ride_mode = RideMode.SCOOTER
		player_root.position = scooter_node.position
		player_root.rotation.y = scooter_node.rotation.y
		scooter_node.reparent(player_root, false)
		scooter_node.position = Vector3.ZERO
		scooter_node.rotation = Vector3.ZERO
		hero_model.rotation = Vector3.ZERO
		hero_model.position = Vector3(0.0, 0.34, -0.22)
		_refresh_held_tool_mesh()
		SoundSynth.play_scooter_horn()
		GameState.toast_requested.emit("骑上小电驴！沿左边乡道可一路骑过稻田与石拱桥兜风")
	elif kind == "boat":
		ride_mode = RideMode.BOAT
		player_root.position = boat_node.position
		player_root.rotation.y = boat_node.rotation.y
		boat_node.reparent(player_root, false)
		boat_node.position = Vector3.ZERO
		boat_node.rotation = Vector3.ZERO
		hero_model.rotation = Vector3.ZERO
		hero_model.position = Vector3(0.0, 0.08, 0.0)
		_refresh_held_tool_mesh()
		SoundSynth.play_splash()
		GameState.toast_requested.emit("解缆泛舟！自由划向碧绿荷塘深处，远离木栈道还可船上垂钓")
	elif kind == "dock_fish":
		SoundSynth.play_splash()
		GameState.minigame_requested.emit("fishing", {"from_boat": false})
	elif kind == "stove":
		GameState.minigame_requested.emit("cooking", {})
	elif kind == "table":
		_interact_table()
	elif kind == "drying":
		_interact_drying()
	elif kind == "chicken_egg":
		var qty := chicken_eggs_ready
		chicken_eggs_ready = 0
		GameState.add_item("egg", qty)
		SoundSynth.play_rooster()
		GameState.toast_requested.emit("拾起了 %d 枚热乎乎的【土鸡蛋】！" % qty)
	elif kind == "duck_egg":
		var qty := duck_eggs_ready
		duck_eggs_ready = 0
		GameState.add_item("duck_egg", qty)
		SoundSynth.play_duck()
		GameState.toast_requested.emit("在柳岸苇丛捡到了 %d 枚【青壳鸭蛋】！" % qty)
	elif kind == "npc":
		_interact_npc(_current_target["data"])
	elif kind == "farmhouse":
		GameState.advance_day()
		GameState.time_hours = 7.0
		SoundSynth.play_harvest()
		GameState.toast_requested.emit("在白墙黛瓦老屋美美睡了一觉，晨雾初散、体力全满！")

func _interact_plot(idx: int) -> void:
	var st: Dictionary = GameState.plot_states[idx]
	var crop_id := String(st["crop"])

	if crop_id != "" and float(st["progress"]) >= 1.0:
		st["crop"] = ""
		st["progress"] = 0.0
		st["watered"] = false
		GameState.add_item(crop_id, 2)
		SoundSynth.play_harvest()
		GameState.toast_requested.emit("收获了 2 份新鲜「%s」！" % GameState.get_item_name(crop_id))
		GameState.save_game()
		return

	if not bool(st["tilled"]):
		if not GameState.spend_stamina(3.0):
			return
		st["tilled"] = true
		SoundSynth.play_hoe()
		GameState.toast_requested.emit("翻松了第 %d 块肥沃菜畦！" % (idx + 1))
		return

	if crop_id == "":
		var sid := GameState.selected_seed
		var cost := int(GameState.CROPS[sid]["seed_cost"])
		if not GameState.spend_coins(cost):
			return
		st["crop"] = sid
		st["progress"] = 0.08
		st["watered"] = (GameState.weather == "rain")
		SoundSynth.play_hoe()
		GameState.toast_requested.emit("播下了「%s」种子，记得浇水长得更快！" % GameState.get_item_name(sid))
		return

	if not bool(st["watered"]):
		if not GameState.spend_stamina(2.0):
			return
		st["watered"] = true
		st["progress"] = minf(1.0, float(st["progress"]) + 0.16)
		SoundSynth.play_water()
		GameState.toast_requested.emit("用蓝色水壶浇湿了土壤，菜苗加速生长！")
		return

	GameState.toast_requested.emit("「%s」正沐浴阳光成长中（%d%%）" % [GameState.get_item_name(crop_id), int(float(st["progress"]) * 100.0)])

func _interact_cat() -> void:
	cat_happy = 2.6
	cat_pause = 4.5
	SoundSynth.play_cat_meow()
	if GameState.get_item_count("dried_fish") > 0 and randf() < 0.45:
		GameState.consume_item("dried_fish", 1)
		GameState.cat_affection += 12
		GameState.add_coins(48)
		SoundSynth.play_coin()
		GameState.toast_requested.emit("小白美滋滋吃掉了咸香腊鱼干！亲密度 +12，蹭蹭你并叼来 48 铜钱！")
	else:
		GameState.cat_affection += 3
		var quotes := [
			"小白眯起金眼睛呼噜呼噜：『喵~ 今天的石板晒得暖洋洋的！』",
			"小白翻出软乎乎的小肚子蹭着你的手心~",
			"小白摇摇尾巴，从草丛里给你叼来了一枚亮晶晶的铜钱！"
		]
		GameState.toast_requested.emit(quotes[randi() % quotes.size()])
		if randf() < 0.4:
			GameState.add_coins(15)
			SoundSynth.play_coin()
	GameState.save_game()

func _interact_table() -> void:
	for dish in GameState.DISH_RECIPES:
		var did := String(dish["id"])
		if GameState.get_item_count(did) > 0:
			GameState.consume_item(did, 1)
			GameState.restore_stamina(float(dish["energy"]))
			SoundSynth.play_harvest()
			GameState.toast_requested.emit("坐在石凳上享用了「%s」，精神满满！" % String(dish["name"]))
			return
	GameState.restore_stamina(20.0)
	SoundSynth.play_water()
	GameState.toast_requested.emit("在圆石桌吃了冰镇西瓜喝了凉茶，体力 +20！")

func _interact_drying() -> void:
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) != "" and float(sl["progress"]) >= 1.0:
			var out_id := String(sl["output"])
			sl["item"] = ""
			sl["output"] = ""
			sl["progress"] = 0.0
			GameState.add_item(out_id, 1)
			SoundSynth.play_harvest()
			GameState.toast_requested.emit("收下了晒得金黄喷香的「%s」！" % GameState.get_item_name(out_id))
			GameState.save_game()
			return
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) == "":
			if GameState.consume_item("carp", 1):
				sl["item"] = "carp"; sl["output"] = "dried_fish"; sl["progress"] = 0.06
				SoundSynth.play_ui_tap()
				GameState.toast_requested.emit("把活鲫鱼摊上了竹匾，晒成小白最爱的咸香腊鱼干！")
				return
			elif GameState.consume_item("cabbage", 1):
				sl["item"] = "cabbage"; sl["output"] = "preserved_greens"; sl["progress"] = 0.06
				SoundSynth.play_ui_tap()
				GameState.toast_requested.emit("把大白菜摊上竹架日晒，准备晒成江南梅干菜！")
				return
			else:
				GameState.toast_requested.emit("竹匾空着呢，钓到【活鲫鱼】或种出【大白菜】就能拿来晒货！")
				return
	GameState.toast_requested.emit("竹匾正在盛夏阳光下慢慢晒透…")

func _interact_npc(nd: Dictionary) -> void:
	var qid := String(nd["quest_id"])
	var need_item := String(nd["need_item"])
	var need_count := int(nd["need_count"])
	var reward := int(nd["reward"])
	var completed := GameState.completed_quests.has(qid)
	var npc_tag := String(nd["name"]) + "|" + String(nd["portrait"])

	if not completed and GameState.get_item_count(need_item) >= need_count:
		GameState.consume_item(need_item, need_count)
		GameState.complete_quest(qid, reward)
		SoundSynth.play_quest_done()
		GameState.dialogue_requested.emit(npc_tag, String(nd["role"]), nd["done"], reward, qid)
	elif completed:
		SoundSynth.play_ui_tap()
		GameState.dialogue_requested.emit(npc_tag, String(nd["role"]), nd["done"], 0, "")
	else:
		SoundSynth.play_ui_tap()
		GameState.dialogue_requested.emit(npc_tag, String(nd["role"]), nd["intro"], 0, "")

func _spawn_wake_ring(pos: Vector3) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.66
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.position = Vector3(pos.x, WATER_Y + 0.04, pos.z)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 1.0, 1.0, 0.58)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	wake_root.add_child(mi)
	wake_rings.append({"node": mi, "mat": m, "age": 0.0})

# ==========================================================
# MAIN LOOP: MOVEMENT, ANIMATIONS, PLOTS, ANIMALS & 24H SKY
# ==========================================================
func _is_blocked_on_land(x: float, z: float) -> bool:
	if absf(x) > 46.0 or absf(z) > 46.0:
		return true
	var on_dock := x >= 5.6 and x <= 9.6 and absf(z + 0.4) <= 1.25
	var on_bridge := x >= -6.2 and x <= 2.4 and absf(z + 22.2) <= 1.6
	if not on_dock and not on_bridge and get_terrain_height(x, z) < -0.18:
		return true
	for ob in obstacles:
		if Vector2(x - ob.x, z - ob.y).length() < ob.z:
			return true
	return false

func _process(delta: float) -> void:
	_anim_t += delta
	if action_timer > 0.0:
		action_timer = maxf(0.0, action_timer - delta)

	_update_player_and_animation(delta)
	_update_plots(delta)
	_update_animals(delta)
	_update_particles(delta)
	_update_day_night_and_season(false)
	_update_proximity_prompt()
	_sync_camera_transform(clampf(delta * 8.0, 0.0, 1.0))

func _update_player_and_animation(delta: float) -> void:
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var inp := joy_input if joy_input.length() > 0.08 else kb
	if inp.length() > 1.0:
		inp = inp.normalized()

	# Convert screen joystick input into camera-relative 3D ground direction!
	var cam_fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw)).normalized()
	var cam_right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw)).normalized()
	var move_dir := (cam_right * inp.x - cam_fwd * inp.y)
	var move_mag := clampf(move_dir.length(), 0.0, 1.0)
	var moving := move_mag > 0.06
	if moving:
		move_dir = move_dir.normalized()

	# Jump physics + landing footstep foley
	var was_in_air := jump_y > 0.02
	if jump_y > 0.0 or jump_vel > 0.0:
		jump_vel -= 15.5 * delta
		jump_y += jump_vel * delta
		if jump_y <= 0.0:
			jump_y = 0.0
			jump_vel = 0.0
			if was_in_air and ride_mode == RideMode.ON_FOOT:
				var ppx := player_root.position.x
				var ppz := player_root.position.z
				var gh := get_terrain_height(ppx, ppz)
				var on_st := _get_terrain_splat(ppx, ppz, gh).r > 0.35
				SoundSynth.play_step(on_st)

	# Drive continuous electric scooter motor sound smoothly with speed
	SoundSynth.set_scooter_engine(ride_mode == RideMode.SCOOTER, move_mag if moving else 0.0)

	var spd := 4.4 if ride_mode == RideMode.ON_FOOT else (9.6 if ride_mode == RideMode.SCOOTER else 4.8)
	if moving:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		if ride_mode == RideMode.ON_FOOT:
			hero_model.rotation.y = lerp_angle(hero_model.rotation.y, target_yaw, delta * 12.0)
		else:
			player_root.rotation.y = lerp_angle(player_root.rotation.y, target_yaw, delta * 7.5)

		var cand_x := player_root.position.x + move_dir.x * spd * delta
		var cand_z := player_root.position.z + move_dir.z * spd * delta
		if ride_mode == RideMode.BOAT:
			if is_pond_basin(cand_x, cand_z) and get_terrain_height(cand_x, cand_z) < -0.45:
				player_root.position.x = cand_x
				player_root.position.z = cand_z
			elif is_pond_basin(cand_x, player_root.position.z) and get_terrain_height(cand_x, player_root.position.z) < -0.45:
				player_root.position.x = cand_x
			elif is_pond_basin(player_root.position.x, cand_z) and get_terrain_height(player_root.position.x, cand_z) < -0.45:
				player_root.position.z = cand_z
			_wake_acc += delta
			if _wake_acc > 0.35:
				_wake_acc = 0.0
				_spawn_wake_ring(player_root.position)
			_oar_audio_acc += delta
			if _oar_audio_acc >= 1.15:
				_oar_audio_acc = 0.0
				SoundSynth.play_splash()
		else:
			if not _is_blocked_on_land(cand_x, cand_z):
				player_root.position.x = cand_x
				player_root.position.z = cand_z
			elif not _is_blocked_on_land(cand_x, player_root.position.z):
				player_root.position.x = cand_x
			elif not _is_blocked_on_land(player_root.position.x, cand_z):
				player_root.position.z = cand_z
		walk_phase += delta * (11.0 if ride_mode == RideMode.ON_FOOT else 7.0)
		if ride_mode == RideMode.ON_FOOT and jump_y <= 0.02:
			var cur_step := int(floor(walk_phase / PI))
			if cur_step != _step_idx:
				_step_idx = cur_step
				var px_s := player_root.position.x
				var pz_s := player_root.position.z
				var gh_s := get_terrain_height(px_s, pz_s)
				var on_dock_or_bridge := (px_s >= 5.6 and px_s <= 9.6 and absf(pz_s + 0.4) <= 1.25) or (px_s >= -6.2 and px_s <= 2.4 and absf(pz_s + 22.2) <= 1.6)
				var on_stone := on_dock_or_bridge or (_get_terrain_splat(px_s, pz_s, gh_s).r > 0.35)
				SoundSynth.play_step(on_stone)
	else:
		walk_phase = lerpf(walk_phase, 0.0, delta * 8.0)
		_step_idx = 0
		_oar_audio_acc = 0.55

	# Ground / dock / bridge / water surface snap
	if ride_mode == RideMode.BOAT:
		player_root.position.y = WATER_Y + sin(_anim_t * 2.5) * 0.045
		boat_node.rotation.z = sin(_anim_t * 2.2) * 0.04
	else:
		var px := player_root.position.x
		var pz := player_root.position.z
		var ground := get_terrain_height(px, pz)
		if px >= 5.6 and px <= 9.6 and absf(pz + 0.4) <= 1.25:
			ground = maxf(ground, 0.02)
		if px >= -6.2 and px <= 2.4 and absf(pz + 22.2) <= 1.6:
			var bt := clampf((px + 6.2) / 8.6, 0.0, 1.0)
			ground = maxf(ground, sin(bt * PI) * 1.28)
		player_root.position.y = ground + jump_y

	# Articulated Animal Crossing limb animations!
	if hero_arm_l and hero_arm_r and hero_leg_l and hero_leg_r:
		if ride_mode == RideMode.SCOOTER:
			hero_arm_l.rotation.x = -0.85
			hero_arm_r.rotation.x = -0.85
			hero_leg_l.rotation.x = -1.05
			hero_leg_r.rotation.x = -1.05
			if hero_torso:
				hero_torso.position.y = 0.56 + sin(_anim_t * 18.0) * (0.015 if moving else 0.004)
		elif ride_mode == RideMode.BOAT:
			var row_a := sin(_anim_t * (5.5 if moving else 1.8)) * (0.45 if moving else 0.08)
			hero_arm_l.rotation.x = -0.65 + row_a
			hero_arm_r.rotation.x = -0.65 + row_a
			hero_leg_l.rotation.x = -1.25
			hero_leg_r.rotation.x = -1.25
		else:
			var sw := sin(walk_phase) * (0.68 if moving else 0.0)
			hero_leg_l.rotation.x = sw
			hero_leg_r.rotation.x = -sw
			if action_timer > 0.0:
				var act_sw := sin(action_timer * 14.0) * 0.95 - 0.75
				hero_arm_r.rotation.x = act_sw
				hero_arm_l.rotation.x = -sw * 0.4
			else:
				hero_arm_l.rotation.x = -sw * 0.85
				hero_arm_r.rotation.x = sw * 0.85
			if hero_torso:
				hero_torso.position.y = 0.56 + absf(sin(walk_phase)) * (0.045 if moving else 0.0)

func _update_plots(delta: float) -> void:
	for i in range(8):
		var st: Dictionary = GameState.plot_states[i]
		var vis: Dictionary = plot_visuals[i]
		var cid := String(st["crop"])

		if cid != "":
			var is_wet := bool(st["watered"]) or (GameState.weather == "rain" and GameState.season_idx != 3)
			if is_wet and not bool(st["watered"]):
				st["watered"] = true
			if float(st["progress"]) < 1.0:
				var gsec := float(GameState.CROPS.get(cid, {"grow_sec": 28.0})["grow_sec"])
				st["progress"] = minf(1.0, float(st["progress"]) + (delta / gsec) * (2.1 if is_wet else 1.0))

		var soil: MeshInstance3D = vis["soil"]
		var wet := bool(st["watered"]) or (GameState.weather == "rain" and GameState.season_idx != 3)
		soil.material_override = mat_lib.soil_wet_mat if wet else mat_lib.soil_dry_mat

		if String(vis["rendered_crop"]) != cid:
			_rebuild_plot_crop_meshes(i, cid)

		var holder: Node3D = vis["holder"]
		var badge: Label3D = vis["badge"]
		if cid != "":
			var prog := float(st["progress"])
			var sc := lerpf(0.32, 1.05, prog)
			holder.scale = Vector3(sc, sc, sc)
			badge.visible = prog >= 1.0
			badge.position.y = 1.15 + sin(_anim_t * 4.0 + float(i)) * 0.09
		else:
			badge.visible = false

func _update_animals(delta: float) -> void:
	_egg_acc += delta
	if _egg_acc >= 26.0:
		_egg_acc = 0.0
		chicken_eggs_ready = mini(5, chicken_eggs_ready + 1)
	chicken_egg_node.visible = chicken_eggs_ready > 0

	_duck_acc += delta
	if _duck_acc >= 30.0:
		_duck_acc = 0.0
		duck_eggs_ready = mini(5, duck_eggs_ready + 1)
	duck_egg_node.visible = duck_eggs_ready > 0

	# White Cat 小白
	if cat_tail:
		cat_tail.rotation.z = sin(_anim_t * (9.0 if cat_happy > 0.0 else 3.2)) * 0.28
	if cat_happy > 0.0:
		cat_happy = maxf(0.0, cat_happy - delta)
		cat_node.position.y = absf(sin(_anim_t * 10.0)) * 0.26
	else:
		cat_node.position.y = get_terrain_height(cat_node.position.x, cat_node.position.z)
		if cat_pause > 0.0:
			cat_pause -= delta
		else:
			var diff := cat_target - cat_node.position
			diff.y = 0.0
			if diff.length() < 0.25:
				cat_pause = randf_range(3.5, 7.0)
				cat_target = Vector3(randf_range(-2.6, 3.8), 0.0, randf_range(2.6, 8.2))
			else:
				var dir := diff.normalized()
				cat_node.position += dir * 1.15 * delta
				cat_node.rotation.y = lerp_angle(cat_node.rotation.y, atan2(dir.x, dir.z), delta * 6.0)

	# Courtyard Chickens
	for ch in chickens:
		var n: Node3D = ch["node"]
		var p: float = ch["pause"]
		if p > 0.0:
			ch["pause"] = p - delta
			n.rotation.x = maxf(0.0, sin(_anim_t * 8.5 + float(ch["phase"]))) * 0.35
		else:
			n.rotation.x = 0.0
			var diff: Vector3 = ch["target"] - n.position
			diff.y = 0.0
			if diff.length() < 0.30:
				ch["pause"] = randf_range(1.6, 4.2)
				ch["target"] = Vector3(randf_range(-4.5, 3.6), 0.0, randf_range(-1.5, 8.2))
			else:
				var dir := diff.normalized()
				n.position += dir * 1.25 * delta
				n.position.y = get_terrain_height(n.position.x, n.position.z) + absf(sin(_anim_t * 11.0 + float(ch["phase"]))) * 0.06
				n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), delta * 7.0)

	# Pond White Geese & Mallard Ducks
	for wf in waterfowl:
		var n: Node3D = wf["node"]
		var diff: Vector3 = wf["target"] - n.position
		diff.y = 0.0
		if diff.length() < 0.55:
			var nz := randf_range(-11.0, 16.0)
			var nx := _pond_shore_x(nz) + randf_range(2.5, 13.0)
			wf["target"] = Vector3(nx, WATER_Y, nz)
		else:
			var dir := diff.normalized()
			n.position += dir * float(wf["speed"]) * delta
			n.position.y = WATER_Y + sin(_anim_t * 3.0 + float(wf["phase"])) * 0.035
			n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), delta * 4.5)

	# Moored boat gentle bob & laundry wind flutter
	if ride_mode != RideMode.BOAT:
		boat_node.position.y = WATER_Y + sin(_anim_t * 2.2) * 0.04
		boat_node.rotation.z = sin(_anim_t * 1.8) * 0.035

	for idx in range(laundry_items.size()):
		laundry_items[idx].rotation.x = sin(_anim_t * 2.3 + float(idx) * 0.7) * 0.16 + 0.08

	# NPC subtle lively head turn toward player when nearby
	for nd in npcs:
		var nn: Node3D = nd["node"]
		if nn.position.distance_to(player_root.position) < 6.0:
			var d := player_root.position - nn.position
			nn.rotation.y = lerp_angle(nn.rotation.y, atan2(d.x, d.z), delta * 3.5)

func _update_particles(delta: float) -> void:
	# Boat wake rings expand & fade
	for i in range(wake_rings.size() - 1, -1, -1):
		var wr: Dictionary = wake_rings[i]
		wr["age"] = float(wr["age"]) + delta
		var a: float = wr["age"]
		var n: MeshInstance3D = wr["node"]
		var m: StandardMaterial3D = wr["mat"]
		var sc := 1.0 + a * 2.2
		n.scale = Vector3(sc, 1.0, sc)
		m.albedo_color.a = clampf((1.0 - a / 1.4) * 0.55, 0.0, 1.0)
		if a >= 1.4:
			n.queue_free()
			wake_rings.remove_at(i)

	# Night glowing 3D fireflies
	var show_ff := (GameState.is_night() or GameState.is_sunset()) and GameState.season_idx <= 1 and GameState.weather != "rain"
	for f in fireflies:
		var mi: MeshInstance3D = f["node"]
		mi.visible = show_ff
		if show_ff:
			var t := _anim_t * float(f["spd"]) + float(f["phase"])
			var b: Vector3 = f["base"]
			mi.position = b + Vector3(sin(t) * 0.9, sin(t * 1.4) * 0.45, cos(t * 0.9) * 0.9)
			var ps := 0.55 + (sin(t * 2.5) * 0.5 + 0.5) * 0.85
			mi.scale = Vector3(ps, ps, ps)

	# Rain / Snow / Spring Sakura Petals / Autumn Maple Leaves
	var show_wf := (GameState.weather == "rain") or (GameState.season_idx != 1)
	var pmat: StandardMaterial3D = get_meta("flake_mat")
	var pmesh: QuadMesh = get_meta("flake_mesh")
	if show_wf:
		if GameState.weather == "rain" and GameState.season_idx != 3:
			pmat.albedo_color = Color(0.84, 0.93, 1.0, 0.65)
			pmesh.size = Vector2(0.035, 0.52)
		elif GameState.season_idx == 0:
			pmat.albedo_color = Color(1.0, 0.80, 0.88, 0.86)
			pmesh.size = Vector2(0.085, 0.085)
		elif GameState.season_idx == 2:
			pmat.albedo_color = Color(0.92, 0.44, 0.14, 0.88)
			pmesh.size = Vector2(0.095, 0.095)
		else:
			pmat.albedo_color = Color(0.97, 0.99, 1.0, 0.88)
			pmesh.size = Vector2(0.075, 0.075)
	var fall_mult := 1.8 if (GameState.weather == "rain" and GameState.season_idx != 3) else 0.22
	for wf in weather_flakes:
		var mi: MeshInstance3D = wf["node"]
		mi.visible = show_wf
		if show_wf:
			var off: Vector3 = wf["off"]
			off.y -= float(wf["spd"]) * fall_mult * delta
			off.x += sin(_anim_t * 2.0 + float(wf["phase"])) * (0.4 if fall_mult > 1.0 else 1.4) * delta
			if off.y < 0.1:
				off.y = randf_range(9.0, 12.5)
				off.x = randf_range(-14.0, 14.0)
				off.z = randf_range(-14.0, 14.0)
			wf["off"] = off
			mi.position = player_root.position + off

func _update_day_night_and_season(force: bool) -> void:
	var h := GameState.time_hours
	var is_rain := GameState.weather == "rain"
	mat_lib.update_season_and_weather(GameState.season_idx, is_rain)

	# Calibrated 24-hour Studio Ghibli lighting (vivid & unclipped under gl_compatibility!)
	var night_f := 0.0
	var sunset_f := 0.0
	var sun_col := Color(1.0, 0.95, 0.86)
	var sun_energy := 0.76
	var amb_col := Color(0.58, 0.70, 0.84)
	var amb_energy := 0.38
	var zenith := Color(0.16, 0.50, 0.88)
	var horizon := Color(0.62, 0.84, 0.96)
	var cloud_lit := Color(1.0, 0.99, 0.95)
	var cloud_sh := Color(0.68, 0.80, 0.92)
	var water_sky := Color(0.16, 0.54, 0.68)
	var sun_elev := -44.0
	var sun_azim := -36.0

	if h >= 19.2 or h < 5.2:
		night_f = 1.0
		sun_col = Color(0.56, 0.68, 0.92)
		sun_energy = 0.32
		amb_col = Color(0.24, 0.34, 0.54)
		amb_energy = 0.36
		zenith = Color(0.04, 0.08, 0.22)
		horizon = Color(0.11, 0.19, 0.36)
		cloud_lit = Color(0.24, 0.34, 0.54)
		cloud_sh = Color(0.10, 0.16, 0.30)
		water_sky = Color(0.10, 0.22, 0.42)
		sun_elev = -42.0
		sun_azim = 32.0
	elif h >= 16.5 and h < 19.2:
		sunset_f = clampf((h - 16.5) / 1.4, 0.0, 1.0)
		night_f = clampf((h - 17.9) / 1.3, 0.0, 1.0)
		sun_col = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.58, 0.30), sunset_f).lerp(Color(0.56, 0.68, 0.92), night_f)
		sun_energy = lerpf(lerpf(0.76, 0.68, sunset_f), 0.32, night_f)
		amb_col = Color(0.58, 0.70, 0.84).lerp(Color(0.68, 0.48, 0.44), sunset_f).lerp(Color(0.24, 0.34, 0.54), night_f)
		amb_energy = lerpf(0.38, 0.36, night_f)
		zenith = Color(0.16, 0.50, 0.88).lerp(Color(0.24, 0.32, 0.62), sunset_f).lerp(Color(0.04, 0.08, 0.22), night_f)
		horizon = Color(0.62, 0.84, 0.96).lerp(Color(0.96, 0.54, 0.34), sunset_f).lerp(Color(0.11, 0.19, 0.36), night_f)
		cloud_lit = Color(1.0, 0.99, 0.95).lerp(Color(1.0, 0.76, 0.52), sunset_f).lerp(Color(0.24, 0.34, 0.54), night_f)
		cloud_sh = Color(0.68, 0.80, 0.92).lerp(Color(0.52, 0.38, 0.52), sunset_f).lerp(Color(0.10, 0.16, 0.30), night_f)
		water_sky = Color(0.16, 0.54, 0.68).lerp(Color(0.66, 0.40, 0.32), sunset_f).lerp(Color(0.10, 0.22, 0.42), night_f)
		sun_elev = lerpf(-44.0, -16.0, sunset_f)
		sun_azim = lerpf(-36.0, -76.0, sunset_f)
	elif h >= 5.2 and h < 8.5:
		var m := 1.0 - clampf((h - 5.2) / 3.3, 0.0, 1.0)
		sun_col = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.78, 0.62), m)
		sun_energy = lerpf(0.76, 0.60, m)
		horizon = Color(0.62, 0.84, 0.96).lerp(Color(0.94, 0.76, 0.70), m)
		sun_elev = lerpf(-44.0, -24.0, m)
		sun_azim = lerpf(-36.0, 52.0, m)

	if is_rain:
		sun_energy *= 0.62
		zenith = zenith.lerp(Color(0.42, 0.49, 0.56), 0.65)
		horizon = horizon.lerp(Color(0.60, 0.66, 0.72), 0.65)

	sun_light.rotation_degrees = Vector3(sun_elev, sun_azim, 0.0)
	sun_light.light_color = sun_col
	sun_light.light_energy = sun_energy
	env_res.ambient_light_color = amb_col
	env_res.ambient_light_energy = amb_energy
	env_res.fog_light_color = horizon

	var sdir := -sun_light.global_transform.basis.z
	mat_lib.sky_mat.set_shader_parameter("zenith_color", Vector3(zenith.r, zenith.g, zenith.b))
	mat_lib.sky_mat.set_shader_parameter("horizon_color", Vector3(horizon.r, horizon.g, horizon.b))
	mat_lib.sky_mat.set_shader_parameter("cloud_lit_color", Vector3(cloud_lit.r, cloud_lit.g, cloud_lit.b))
	mat_lib.sky_mat.set_shader_parameter("cloud_shade_color", Vector3(cloud_sh.r, cloud_sh.g, cloud_sh.b))
	mat_lib.sky_mat.set_shader_parameter("sun_dir", sdir)
	mat_lib.sky_mat.set_shader_parameter("night_amount", night_f)
	mat_lib.sky_mat.set_shader_parameter("cloud_cover", 0.34 if is_rain else 0.54)

	mat_lib.water_mat.set_shader_parameter("sky_reflect_color", water_sky)
	mat_lib.water_mat.set_shader_parameter("sun_sparkle", 0.14 if (night_f > 0.5 or is_rain) else 0.34)

	var glow_f := maxf(night_f, sunset_f * 0.75)
	mat_lib.update_night_glow(glow_f, ride_mode == RideMode.SCOOTER)
	porch_light.light_energy = glow_f * 3.0
	bench_light.light_energy = glow_f * 2.0
	scooter_spot.light_energy = 4.2 if (ride_mode == RideMode.SCOOTER and glow_f > 0.25) else 0.0
	if force:
		_refresh_held_tool_mesh()

func _update_proximity_prompt() -> void:
	plot_ring.visible = false
	if ride_mode == RideMode.SCOOTER:
		_current_target = {}
		prompt_updated.emit("骑小电驴兜风中（沿乡道探索稻田与石拱桥 · 右键下车）", true, "scooter")
		return
	if ride_mode == RideMode.BOAT:
		_current_target = {}
		if player_root.position.distance_to(DOCK_POS) < 5.5:
			prompt_updated.emit("已靠近木栈道 · 点击「靠岸」下船", true, "boat_dock")
		else:
			prompt_updated.emit("荷塘泛舟中 · 点击「垂钓」可在小船上甩竿", true, "boat_fish")
		return

	var pos := player_root.position
	var best_d := 2.95
	var best: Dictionary = {}

	for i in range(8):
		var d := pos.distance_to(PLOT_POSITIONS[i])
		if d < 2.25 and d < best_d:
			best_d = d
			var st: Dictionary = GameState.plot_states[i]
			var cid := String(st["crop"])
			var lbl := ""
			if cid != "" and float(st["progress"]) >= 1.0:
				lbl = "★ 采摘成熟「%s」" % GameState.get_item_name(cid)
			elif not bool(st["tilled"]):
				lbl = "◆ 挥锄翻松第 %d 块菜畦" % (i + 1)
			elif cid == "":
				lbl = "✿ 播下「%s」（%d 铜钱）" % [GameState.get_item_name(GameState.selected_seed), int(GameState.CROPS[GameState.selected_seed]["seed_cost"])]
			elif not bool(st["watered"]):
				lbl = "● 提蓝色水壶浇水（%d%%）" % int(float(st["progress"]) * 100.0)
			else:
				lbl = "✿ 「%s」成长中（%d%%）" % [GameState.get_item_name(cid), int(float(st["progress"]) * 100.0)]
			best = {"kind": "plot", "idx": i, "label": lbl}

	var dc := pos.distance_to(cat_node.position)
	if dc < 2.2 and dc < best_d:
		best_d = dc
		best = {"kind": "cat", "label": "♥ 蹲下轻抚小白猫" + ("（喂腊鱼干）" if GameState.get_item_count("dried_fish") > 0 else "")}

	var ds := pos.distance_to(scooter_node.position)
	if ds < 2.4 and ds < best_d:
		best_d = ds
		best = {"kind": "scooter", "label": "▶ 骑上小电驴沿稻田乡道兜风"}

	var db := pos.distance_to(boat_node.position)
	if db < 3.6 and db < best_d:
		best_d = db
		best = {"kind": "boat", "label": "▶ 登船摇橹泛舟荷塘"}

	var df := pos.distance_to(DOCK_POS)
	if df < 2.5 and df < best_d:
		best_d = df
		best = {"kind": "dock_fish", "label": "◆ 在荷塘木栈道甩竿钓鱼"}

	var dst := pos.distance_to(STOVE_POS)
	if dst < 2.5 and dst < best_d:
		best_d = dst
		best = {"kind": "stove", "label": "☀ 农家土灶生火炒菜"}

	var dt := pos.distance_to(STONE_TABLE_POS)
	if dt < 2.5 and dt < best_d:
		best_d = dt
		best = {"kind": "table", "label": "✿ 石桌吃西瓜喝凉茶恢复体力"}

	var dr := pos.distance_to(DRYING_POS)
	if dr < 2.7 and dr < best_d:
		best_d = dr
		best = {"kind": "drying", "label": "❖ 竹架晒网（摊鱼晾晒 / 收干货）"}

	if chicken_eggs_ready > 0:
		var de := pos.distance_to(chicken_egg_node.position)
		if de < 2.2 and de < best_d:
			best_d = de
			best = {"kind": "chicken_egg", "label": "● 拾取新鲜土鸡蛋（%d 枚）" % chicken_eggs_ready}

	if duck_eggs_ready > 0:
		var dde := pos.distance_to(duck_egg_node.position)
		if dde < 2.4 and dde < best_d:
			best_d = dde
			best = {"kind": "duck_egg", "label": "● 拾取柳岸青壳鸭蛋（%d 枚）" % duck_eggs_ready}

	for nd in npcs:
		var nn: Node3D = nd["node"]
		var dn := pos.distance_to(nn.position)
		if dn < 2.6 and dn < best_d:
			best_d = dn
			best = {"kind": "npc", "data": nd, "label": "♪ 与「%s」聊天" % String(nd["name"])}

	var dh := pos.distance_to(FARMHOUSE_DOOR_POS)
	if dh < 2.4 and dh < best_d:
		best_d = dh
		best = {"kind": "farmhouse", "label": "☀ 回白墙黛瓦老屋歇息到次日清晨"}

	_current_target = best
	if best.is_empty():
		prompt_updated.emit("左摇杆自由漫步 · 划屏 360° 转视角 · 靠近菜畦/小猫/电驴/木栈道互动", false, "foot")
	else:
		if String(best["kind"]) == "plot":
			plot_ring.position = PLOT_POSITIONS[int(best["idx"])] + Vector3(0, 0.16, 0)
			plot_ring.visible = true
		prompt_updated.emit(String(best["label"]), true, "foot")
