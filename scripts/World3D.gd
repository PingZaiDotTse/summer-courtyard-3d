class_name CourtyardWorld3D
extends Node3D

signal prompt_updated(label_text: String, can_act: bool, mode_str: String, short_btn: String)
signal hub_requested(tab_idx: int)
signal sleep_requested

enum RideMode { ON_FOOT, SCOOTER, BOAT, SWING, BENCH, TABLE_SEAT }

const WORLD_HALF := 62.0
const WATER_Y := -0.22

# Landmark 3D world coordinates (meters, Y-up, matching photo-1.jpg composition!)
const FARMHOUSE_POS := Vector2(0.0, -9.2)
const FARMHOUSE_DOOR_POS := Vector3(0.8, 0.0, -4.4)
const NOTICEBOARD_POS := Vector3(3.45, 0.0, -1.65)
const SWING_POS := Vector3(-4.55, 0.0, -5.85)
const BENCH_POS := Vector3(4.4, 0.0, 3.8)
const WIND_CHIME_POS := Vector3(4.35, 0.0, 2.35)
const FOUNTAIN_POS := Vector3(-6.80, 0.0, 4.05)
const CAT_BED_POS := Vector3(1.55, 0.0, 4.75)
const CLOTHESLINE_POS := Vector3(-7.6, 0.0, -2.2)
const WATER_JAR_1_POS := Vector3(4.5, 0.0, 6.2)
const WATER_JAR_2_POS := Vector3(-6.2, 0.0, 15.2)
const STOVE_POS := Vector3(3.15, 0.0, -5.6)
const WOK_WORLD_POS := Vector3(3.08, 1.38, -5.94)
const SCOOTER_HOME := Vector3(1.9, 0.0, -2.5)
const DRYING_POS := Vector3(-6.4, 0.0, 1.4)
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
var hearth_light: OmniLight3D
var scooter_spot: SpotLight3D
var water_mesh: MeshInstance3D

# Hero & Buttery-Smooth Damped 360-degree Orbit Camera
var player_root: Node3D
var hero_model: Node3D
var hero_torso: Node3D
var hero_head: Node3D
var hero_arm_l: Node3D
var hero_arm_r: Node3D
var hero_leg_l: Node3D
var hero_leg_r: Node3D
var held_tool_node: Node3D
var held_prop_l_node: Node3D
var rod_tip_marker: Node3D
var _override_prop: String = ""
var _override_prop_l: String = ""
var cam_pivot: Node3D
var camera: Camera3D

# Style-4 Golden-Afternoon True-3D Storybook Diorama Framing (freely 360-degree rotatable!)
var cam_yaw: float = -0.26
var cam_yaw_target: float = -0.26
var cam_pitch: float = -0.20
var cam_pitch_target: float = -0.20
var cam_dist: float = 15.6
var cam_dist_target: float = 15.6
var ride_mode: int = RideMode.ON_FOOT
var joy_input: Vector2 = Vector2.ZERO
var walk_phase: float = 0.0
var action_timer: float = 0.0
var action_dur: float = 0.85
var action_kind: String = ""
var action_pos: Vector3 = Vector3.ZERO
var _action_vfx_acc: float = 0.0
var _turn_bank: float = 0.0
var jump_y: float = 0.0
var jump_vel: float = 0.0
var _step_idx: int = 0
var _oar_audio_acc: float = 0.0
var _idle_time: float = 0.0
var _idle_hat_t: float = 0.0
var _seat_regen_acc: float = 0.0
var _active_stool_pos: Vector3 = Vector3.ZERO
var _active_stool_exit: Vector3 = Vector3.ZERO
var _swing_angle: float = 0.0
var _swing_vel: float = 0.0
var _swing_seat_anchor: Node3D
var _dismount_cooldown: float = 0.0

# Live 3D Fishing & Cooking Interactive Rig State!
var fishing_active: bool = false
var fishing_phase: String = "wait" # cast / wait / bite / reel
var fishing_reeling: bool = false
var fishing_bobber: Node3D
var fishing_line_mi: MeshInstance3D
var _fish_bobber_base: Vector3 = Vector3.ZERO
var _fish_splash_acc: float = 0.0
var _leaping_fish: Node3D
var _leap_start: Vector3 = Vector3.ZERO
var _leap_end: Vector3 = Vector3.ZERO
var _leap_t: float = 99.0

var cooking_active: bool = false
var _hearth_flare: float = 0.0
var _talking_npc_id: String = ""
var _sleep_in_progress: bool = false

# Tap-to-Walk & Tap-to-Interact Navigation State
var _auto_walk_active: bool = false
var _auto_walk_pos: Vector3 = Vector3.ZERO
var _auto_interact_target: Dictionary = {}
var _auto_walk_timeout: float = 0.0
var tap_marker: MeshInstance3D
var _tap_marker_age: float = 99.0

# Vehicles & Dynamic World Objects
var scooter_node: Node3D
var boat_node: Node3D
var boat_oar_l: Node3D
var boat_oar_r: Node3D
var table_dish_root: Node3D
var dish_scenes: Dictionary = {}
var plot_visuals: Array[Dictionary] = []
var plot_bounce: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var crop_scenes: Dictionary = {}
var plot_ring: MeshInstance3D

# Living Cast (Articulated 4-Legged Cat, Flapping/Pecking Birds, Waving/Painting NPCs!)
var cat_node: Node3D
var cat_body: Node3D
var cat_tail: Node3D
var cat_head: Node3D
var cat_leg_fl: Node3D
var cat_leg_fr: Node3D
var cat_leg_bl: Node3D
var cat_leg_br: Node3D
var cat_walk_phase: float = 0.0
var cat_target: Vector3 = CAT_HOME
var cat_pause: float = 2.5
var cat_happy: float = 0.0
var cat_in_bed: bool = false

var chickens: Array[Dictionary] = []
var waterfowl: Array[Dictionary] = []
var npcs: Array[Dictionary] = []
var chicken_feed_pos: Vector3 = Vector3.ZERO
var chicken_feed_timer: float = 0.0
var pond_feed_pos: Vector3 = Vector3.ZERO
var pond_feed_timer: float = 0.0
var chicken_eggs_ready: int = 1
var duck_eggs_ready: int = 1
var chicken_egg_node: Node3D
var duck_egg_node: Node3D
var _egg_acc: float = 0.0
var _duck_acc: float = 0.0

# Ambient 3D Particles & Expressive Action VFX (Hearts, Water Droplets, Soil Clods, Dust Puffs, Dish Steam & Chimney Smoke!)
var laundry_items: Array[Node3D] = []
var _laundry_wave: float = 0.0
var fireflies: Array[Dictionary] = []
var butterflies: Array[Dictionary] = []
var weather_flakes: Array[Dictionary] = []
var wake_rings: Array[Dictionary] = []
var wake_root: Node3D
var vfx_root: Node3D
var vfx_particles: Array[Dictionary] = []
var steam_puffs: Array[Dictionary] = []
var _steam_acc: float = 0.0
var _wake_acc: float = 0.0
var _drying_glow_acc: float = 0.0
var _anim_t: float = 0.0
var _current_target: Dictionary = {}

# Mobile Thermal & Performance Throttles + Quality Preset (0=超省电45帧, 1=流畅省电60帧, 2=高清60帧)
var quality_mode: int = 2
var _day_night_acc: float = 0.0
var _prompt_acc: float = 0.0
var _last_prompt_sig: String = ""
var _last_weather_sig: String = ""
var _shared_steam_mesh: SphereMesh
var _flake_mat: StandardMaterial3D
var _flake_mesh: QuadMesh

# v6.2 + v6.3 Interactive Courtyard Decorations, Swimming Koi & Live Perks!
var decor_nodes: Dictionary = {}
var decor_chime_pivot: Node3D
var decor_chime_boost: float = 0.0
var decor_swing_pivot: Node3D
var decor_swing_boost: float = 0.0
var decor_fountain_pivot: Node3D
var decor_fountain_kick: float = 0.0
var _fountain_drip_acc: float = 0.0
var _chime_stamina_cd: float = 0.0
var _wash_stamina_cd: float = 0.0
var arch_light: OmniLight3D
var koi_fish: Array[Dictionary] = []

# v7.0 Stardew-Style Overgrown Courtyard Debris, Daily Glowing Dig Mounds, Drift Bottles & Cat Gift Halo!
var _world_events_root: Node3D
var yard_debris_nodes: Array[Node3D] = []
var dig_spot_nodes: Array[Dictionary] = []
var bottle_nodes: Array[Dictionary] = []
var cat_gift_halo: Node3D

# Smooth sliding obstacle circles (x, z, radius) — snugger so walking never feels sticky!
var obstacles: Array[Vector3] = [
	Vector3(0.0, -9.5, 4.35),  # Main farmhouse body
	Vector3(-5.0, -9.2, 1.90), # Left shed annex wing
	Vector3(4.8, -9.3, 2.05),  # Right kitchen wing
	Vector3(-6.8, -6.4, 1.15), # Grand camphor trunk
	Vector3(-0.6, 4.4, 0.98),  # Stone table
	Vector3(-6.4, 1.4, 1.25),  # Drying pergola
	Vector3(4.4, 3.8, 0.82),   # Stone bench
]

func _ready() -> void:
	ui_font = load("res://assets/fonts/chinese_ui.otf")
	for p in ["npc_grandma.png", "npc_postman.png", "npc_painter.png"]:
		portrait_tex[p] = load("res://assets/portraits/" + p)

	# Default to cool Retina-optimized 60fps mode on iOS/Android; native 1.0x on desktop
	quality_mode = 1 if (OS.has_feature("ios") or OS.has_feature("android") or OS.has_feature("mobile")) else 2
	var pq := OS.get_environment("PREVIEW_QUALITY")
	if pq != "":
		quality_mode = clampi(int(pq), 0, 2)
	_shared_steam_mesh = SphereMesh.new()
	_shared_steam_mesh.radius = 0.055
	_shared_steam_mesh.height = 0.16
	_shared_steam_mesh.radial_segments = 6
	_shared_steam_mesh.rings = 4

	mat_lib = MaterialLib3D.new()
	_preload_crop_scenes()
	_build_sky_and_lighting()
	_build_terrain_and_water()
	_build_architecture_and_props()
	_build_courtyard_decor()
	_build_foliage_and_trees()
	_build_garden_plots()
	_build_vehicles_and_cast()
	_build_stardew_world_events()
	_build_player_and_camera()
	_build_ambient_particles()
	refresh_decor("")
	refresh_hero_outfit()
	GameState.decor_changed.connect(func(did: String): refresh_decor(did))
	GameState.outfit_changed.connect(func(_oid: String): refresh_hero_outfit())
	GameState.world_events_changed.connect(_refresh_world_events)
	_apply_quality_preset()
	_apply_preview_camera_if_requested()
	_update_day_night_and_season(true)

func get_quality_label() -> String:
	if quality_mode == 0:
		return "画质：超省电"
	elif quality_mode == 1:
		return "画质：流畅省电"
	return "画质：原生高清"

func cycle_quality_mode() -> String:
	quality_mode = (quality_mode + 1) % 3
	_apply_quality_preset()
	if quality_mode == 0:
		return "已切换「超省电」模式（45帧 + 低功耗渲染，长时间游玩更凉爽）"
	elif quality_mode == 1:
		return "已切换「流畅省电」模式（60帧 + 视网膜智能缩放，顺滑不烫手）"
	return "已切换「原生高清」模式（60帧 + 原生分辨率）"

func _apply_quality_preset() -> void:
	var vp := get_viewport()
	if not vp:
		return
	if quality_mode == 0:
		Engine.max_fps = 45
		vp.scaling_3d_scale = 0.72
		vp.msaa_3d = Viewport.MSAA_DISABLED
	elif quality_mode == 1:
		Engine.max_fps = 60
		vp.scaling_3d_scale = 0.78
		vp.msaa_3d = Viewport.MSAA_2X
	else:
		Engine.max_fps = 60
		vp.scaling_3d_scale = 1.0
		vp.msaa_3d = Viewport.MSAA_2X
	if env_res:
		_update_day_night_and_season(false)

func _preload_crop_scenes() -> void:
	for cid in ["bokchoy", "cabbage", "scallion", "eggplant", "tomato", "watermelon"]:
		crop_scenes[cid] = load("res://assets/models3d/crop_" + cid + ".glb")
	for did in ["chilled_watermelon", "carp_soup", "scallion_pancake", "braised_eggplant", "garlic_crayfish"]:
		dish_scenes[did] = load("res://assets/models3d/dish_" + did + ".glb")

func _spawn_glb(fname: String, pos: Vector3, rot_y: float = 0.0, sc: float = 1.0, parent_node: Node = null, use_outline: bool = true, cast_shadows: bool = true) -> Node3D:
	var scene := load("res://assets/models3d/" + fname) as PackedScene
	var inst := scene.instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3(sc, sc, sc)
	mat_lib.apply_materials_to_glb(inst, use_outline, cast_shadows)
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
	# 1. Flat sunlit courtyard, garden terrace, plus raised farmhouse wooden veranda & stone steps!
	var h := 0.0
	if x >= -3.80 and x <= 3.65 and z >= -7.05 and z <= -4.60:
		h = 0.48
	elif x >= -0.85 and x <= 2.05 and z > -4.60 and z <= -4.22:
		h = 0.26
	elif x >= -0.85 and x <= 2.05 and z > -4.22 and z <= -3.86:
		h = 0.13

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

	# 4. Sculpted layered rolling Jiangnan hills enclosing the entire valley (graceful silhouette, zero flat edge!)
	var r := Vector2(x, z).length()
	if r > 36.0:
		var hf := clampf((r - 36.0) / 26.0, 0.0, 1.0)
		var ridge1 := 0.55 + 0.45 * sin(x * 0.072 + 0.6) * cos(z * 0.064 - 0.3)
		var ridge2 := 0.50 + 0.50 * sin(x * 0.145 - z * 0.115 + 1.1)
		h += hf * hf * (4.2 * ridge1 + 2.4 * ridge2 + 1.6)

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

func _add_contact_shadow(parent_node: Node3D, rx: float, rz: float = -1.0, alpha: float = 0.42, local_offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	if rz < 0.0:
		rz = rx
	var pm := PlaneMesh.new()
	pm.size = Vector2(rx * 2.0, rz * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(local_offset.x, 0.025 + local_offset.y, local_offset.z)
	mi.material_override = mat_lib.make_contact_shadow_mat(alpha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(mi)
	return mi

func _build_sky_and_lighting() -> void:
	env_res = Environment.new()
	env_res.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = mat_lib.sky_mat
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.62, 0.70, 0.70)
	env_res.ambient_light_energy = 0.56
	# Warm Filmic tone curve preserving sunlit Style-4 gouache midtones without white clipping
	env_res.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_res.tonemap_exposure = 0.94
	env_res.tonemap_white = 1.72
	# Cohesive Style-4 warm golden-afternoon palette grading
	env_res.adjustment_enabled = true
	env_res.adjustment_brightness = 1.01
	env_res.adjustment_contrast = 1.03
	env_res.adjustment_saturation = 0.86
	# Soft warm golden-mist atmospheric depth blending terraced paddies & distant Jiangnan mountains
	env_res.fog_enabled = true
	env_res.fog_mode = Environment.FOG_MODE_DEPTH
	env_res.fog_light_color = Color(0.82, 0.87, 0.78)
	env_res.fog_density = 0.0044
	env_res.fog_depth_begin = 26.0
	env_res.fog_depth_end = 98.0
	# Disable harsh daytime bloom (dynamically enabled softly ONLY at dusk/night for warm lattice windows & lanterns!)
	env_res.glow_enabled = false
	env_res.glow_hdr_threshold = 1.28
	env_res.glow_intensity = 0.22
	env_res.glow_bloom = 0.04
	env_res.set_glow_level(0, 0.0)
	env_res.set_glow_level(1, 0.9)
	env_res.set_glow_level(2, 0.5)
	env_res.set_glow_level(3, 0.0)
	env_res.set_glow_level(4, 0.0)
	env_res.set_glow_level(5, 0.0)
	env_res.set_glow_level(6, 0.0)

	env_node = WorldEnvironment.new()
	env_node.environment = env_res
	add_child(env_node)

	sun_light = DirectionalLight3D.new()
	sun_light.light_energy = 1.06
	sun_light.light_color = Color(1.0, 0.91, 0.72)
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_blend_splits = false
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.15
	sun_light.directional_shadow_max_distance = 40.0
	sun_light.rotation_degrees = Vector3(-36.0, -32.0, 0.0)
	add_child(sun_light)

	# Warm evening/night porch & courtyard lights (kept visible=false during sunlit daytime to avoid wasted light passes!)
	porch_light = OmniLight3D.new()
	porch_light.position = Vector3(0.4, 2.5, -5.0)
	porch_light.light_color = Color(1.0, 0.76, 0.36)
	porch_light.omni_range = 13.5
	porch_light.light_energy = 0.0
	porch_light.visible = false
	add_child(porch_light)

	bench_light = OmniLight3D.new()
	bench_light.position = Vector3(4.2, 1.8, 3.6)
	bench_light.light_color = Color(1.0, 0.78, 0.42)
	bench_light.omni_range = 10.5
	bench_light.light_energy = 0.0
	bench_light.visible = false
	add_child(bench_light)

	hearth_light = OmniLight3D.new()
	hearth_light.position = Vector3(3.15, 0.72, -5.72)
	hearth_light.light_color = Color(1.0, 0.48, 0.14)
	hearth_light.omni_range = 5.2
	hearth_light.light_energy = 0.0
	hearth_light.visible = false
	add_child(hearth_light)

func _build_terrain_and_water() -> void:
	# Smooth sculpted 64x64 heightfield terrain mesh with 4-layer splat vertex colors (2.25x fewer mobile vertices!)
	var grid_n := 64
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

	# Reflective Animated Turquoise Lotus Lake Plane (22x26 = 4.7x fewer vertices, identical gentle waves!)
	var wm := PlaneMesh.new()
	wm.size = Vector2(56.0, 68.0)
	wm.subdivide_width = 22
	wm.subdivide_depth = 26
	water_mesh = MeshInstance3D.new()
	water_mesh.mesh = wm
	water_mesh.position = Vector3(22.0, WATER_Y, 4.0)
	water_mesh.material_override = mat_lib.water_mat
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mesh)

func _build_architecture_and_props() -> void:
	# 1. Iconic 2-Story Jiangnan White-Wall Dark-Tile Farmhouse
	_spawn_glb("farmhouse.glb", Vector3(FARMHOUSE_POS.x, 0.0, FARMHOUSE_POS.y), 0.0, 1.0)

	# 2. Courtyard Landmarks + Grounded Contact AO Shadows + Dynamic 3D Gourmet Feast on Stone Table!
	var tbl_n := _spawn_glb("stone_table_set.glb", STONE_TABLE_POS, 0.2, 1.08)
	_add_contact_shadow(tbl_n, 2.05, 2.05, 0.56)
	for sang in [0.48, 2.02, 3.62, 5.18]:
		_add_contact_shadow(tbl_n, 0.68, 0.68, 0.54, Vector3(cos(sang) * 1.34, 0.0, -sin(sang) * 1.34))
	table_dish_root = Node3D.new()
	table_dish_root.position = Vector3(0.0, 0.816, 0.0)
	tbl_n.add_child(table_dish_root)
	refresh_table_dishes()
	var dry_n := _spawn_glb("drying_pergola.glb", DRYING_POS, 0.14, 1.05)
	_add_contact_shadow(dry_n, 2.55, 1.75, 0.40, Vector3(0.0, 0.0, 0.0))
	_spawn_glb("wooden_dock.glb", Vector3(7.6, -0.42, -0.4), PI * 0.5, 1.05, null, true, false)
	var bnc_n := _spawn_glb("stone_bench.glb", Vector3(4.4, 0.0, 3.8), -PI * 0.42, 1.05)
	_add_contact_shadow(bnc_n, 1.32, 0.66, 0.54)
	var jar1 := _spawn_glb("water_jar.glb", Vector3(4.5, 0.0, 6.2), 0.0, 1.15, null, true, false)
	_add_contact_shadow(jar1, 0.65, 0.65, 0.48)
	var jar2 := _spawn_glb("water_jar.glb", Vector3(-6.2, 0.0, 15.2), 0.6, 1.05, null, false, false)
	_add_contact_shadow(jar2, 0.62, 0.62, 0.46)
	var wb_n := _spawn_glb("wheelbarrow.glb", Vector3(4.6, 0.0, 8.8), -0.85, 1.10, null, true, false)
	_add_contact_shadow(wb_n, 0.85, 0.58, 0.44)

	# 3. Scenic Arched Jiangnan Village Stone Bridge across the northern stream!
	_spawn_glb("stone_bridge.glb", Vector3(-2.0, -0.25, -22.2), 0.06, 1.15, null, false, false)

	# 4. Rustic Swaying Clothesline by the left yard & camphor tree (matching photo-1.jpg!)
	var cl_root := Node3D.new()
	cl_root.position = Vector3(-7.6, 0.0, -2.2)
	cl_root.rotation.y = 0.28
	add_child(cl_root)

	var pole_m := CylinderMesh.new()
	pole_m.top_radius = 0.045; pole_m.bottom_radius = 0.055; pole_m.height = 2.05; pole_m.radial_segments = 8
	for px in [-2.2, 2.2]:
		var pmi := MeshInstance3D.new()
		pmi.mesh = pole_m
		pmi.position = Vector3(px, 1.0, 0.0)
		pmi.material_override = mat_lib.mats["mat_bamboo_pole"]
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cl_root.add_child(pmi)
	var line_m := CylinderMesh.new()
	line_m.top_radius = 0.012; line_m.bottom_radius = 0.012; line_m.height = 4.45; line_m.radial_segments = 5
	var lmi := MeshInstance3D.new()
	lmi.mesh = line_m
	lmi.position = Vector3(0.0, 1.88, 0.0)
	lmi.rotation.z = PI * 0.5
	lmi.material_override = mat_lib.mats["mat_rope"]
	lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cl_root.add_child(lmi)

	var shirt_tints: Array[Color] = [
		Color(0.86, 0.84, 0.78), Color(0.68, 0.78, 0.86), Color(0.86, 0.68, 0.72),
		Color(0.88, 0.82, 0.58), Color(0.70, 0.82, 0.68)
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
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(sm)
		cl_root.add_child(pivot)
		laundry_items.append(pivot)

	# 5. Batched Wooden Picket Fence (2 MultiMesh draw calls instead of 19!)
	var wood_no_out := mat_lib._get_no_outline_variant(mat_lib.mats["mat_wood"])
	var post_m := CylinderMesh.new()
	post_m.top_radius = 0.05; post_m.bottom_radius = 0.06; post_m.height = 0.92; post_m.radial_segments = 8
	var rail_m := BoxMesh.new()
	rail_m.size = Vector3(0.07, 0.08, 2.3)
	var fpost_mm := MultiMesh.new(); fpost_mm.transform_format = MultiMesh.TRANSFORM_3D; fpost_mm.mesh = post_m; fpost_mm.instance_count = 7
	var frail_mm := MultiMesh.new(); frail_mm.transform_format = MultiMesh.TRANSFORM_3D; frail_mm.mesh = rail_m; frail_mm.instance_count = 12
	var r_idx := 0
	for i in range(7):
		var fz := 0.5 + float(i) * 2.2
		var fx := -11.4
		var fy := get_terrain_height(fx, fz)
		fpost_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(fx, fy + 0.45, fz)))
		if i < 6:
			for ry in [0.32, 0.68]:
				frail_mm.set_instance_transform(r_idx, Transform3D(Basis.IDENTITY, Vector3(fx, fy + ry, fz + 1.1)))
				r_idx += 1
	var fpost_mmi := MultiMeshInstance3D.new(); fpost_mmi.multimesh = fpost_mm; fpost_mmi.material_override = wood_no_out; add_child(fpost_mmi)
	var frail_mmi := MultiMeshInstance3D.new(); frail_mmi.multimesh = frail_mm; frail_mmi.material_override = wood_no_out; add_child(frail_mmi)

	# Low rustic cobblestone masonry garden walls with stone coping (iconic Style-4 courtyard perimeter!)
	var wall_specs: Array[Array] = [
		[Vector3(-8.6, 0.0, -13.0), Vector3(5.8, 0.88, 0.50)],  # North-west rear garden wall
		[Vector3(9.0, 0.0, -12.6),  Vector3(5.4, 0.86, 0.50)],  # North-east pondside garden wall
		[Vector3(-11.4, 0.0, -9.2), Vector3(0.50, 0.88, 7.6)],  # West courtyard side wall north of lane gate
	]
	for ws in wall_specs:
		var wp: Vector3 = ws[0]
		var wdim: Vector3 = ws[1]
		var wy := get_terrain_height(wp.x, wp.z)
		var wm_w := BoxMesh.new()
		wm_w.size = wdim
		var wmi := MeshInstance3D.new()
		wmi.mesh = wm_w
		wmi.position = Vector3(wp.x, wy + wdim.y * 0.48, wp.z)
		wmi.material_override = mat_lib.mats["mat_cobble"]
		add_child(wmi)
		var cap := BoxMesh.new()
		cap.size = Vector3(wdim.x + 0.10, 0.09, wdim.z + 0.10)
		var cmi := MeshInstance3D.new()
		cmi.mesh = cap
		cmi.position = Vector3(wp.x, wy + wdim.y + 0.02, wp.z)
		cmi.material_override = mat_lib.mats["mat_stone"]
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cmi)

	# Rustic timber village gate pillars flanking the west dirt lane exit!
	var gate_post := BoxMesh.new(); gate_post.size = Vector3(0.22, 1.35, 0.22)
	for gz in [-5.3, -0.5]:
		var gmi := MeshInstance3D.new()
		gmi.mesh = gate_post
		gmi.position = Vector3(-11.4, get_terrain_height(-11.4, gz) + 0.65, gz)
		gmi.material_override = mat_lib.mats["mat_dark_wood"]
		add_child(gmi)

	# 6. Iconic Style-4 Rural Wooden Utility Poles + Single-Draw-Call Batched 3D Sagging Power Lines!
	var pole_pts: Array[Vector2] = [
		Vector2(-15.6, -11.5),
		Vector2(-9.8, -20.5),
		Vector2(4.4, -21.6),
		Vector2(17.8, -18.2)
	]
	var darkw_no_out := mat_lib._get_no_outline_variant(mat_lib.mats["mat_dark_wood"])
	var upole := CylinderMesh.new()
	upole.top_radius = 0.085; upole.bottom_radius = 0.135; upole.height = 7.4; upole.radial_segments = 8
	var xarm := BoxMesh.new(); xarm.size = Vector3(1.55, 0.11, 0.11)
	var brace := BoxMesh.new(); brace.size = Vector3(0.58, 0.055, 0.055)
	var insul := CylinderMesh.new(); insul.top_radius = 0.055; insul.bottom_radius = 0.068; insul.height = 0.14; insul.radial_segments = 6
	var insul_mat := StandardMaterial3D.new(); insul_mat.albedo_color = Color(0.88, 0.87, 0.82); insul_mat.roughness = 0.4
	var xformer := CylinderMesh.new(); xformer.top_radius = 0.22; xformer.bottom_radius = 0.22; xformer.height = 0.72; xformer.radial_segments = 8
	var xformer_mat := StandardMaterial3D.new(); xformer_mat.albedo_color = Color(0.34, 0.37, 0.39); xformer_mat.roughness = 0.65

	var wire_anchors_l: Array[Vector3] = []
	var wire_anchors_r: Array[Vector3] = []
	for idx in range(pole_pts.size()):
		var upos := pole_pts[idx]
		var uh := get_terrain_height(upos.x, upos.y)
		var dir2: Vector2
		if idx < pole_pts.size() - 1:
			dir2 = (pole_pts[idx + 1] - upos).normalized()
		else:
			dir2 = (upos - pole_pts[idx - 1]).normalized()
		var pole_yaw := atan2(dir2.x, dir2.y)

		var pnode := Node3D.new()
		pnode.position = Vector3(upos.x, uh, upos.y)
		pnode.rotation.y = pole_yaw
		add_child(pnode)

		var up := MeshInstance3D.new(); up.mesh = upole; up.position = Vector3(0, 3.65, 0)
		up.material_override = darkw_no_out; up.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pnode.add_child(up)
		var xa := MeshInstance3D.new(); xa.mesh = xarm; xa.position = Vector3(0, 6.72, 0)
		xa.material_override = wood_no_out; xa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pnode.add_child(xa)
		for side in [-1.0, 1.0]:
			var br := MeshInstance3D.new(); br.mesh = brace
			br.position = Vector3(side * 0.26, 6.42, 0)
			br.rotation.z = side * 0.75
			br.material_override = darkw_no_out; br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pnode.add_child(br)
		for ix in [-0.62, 0.0, 0.62]:
			var im := MeshInstance3D.new(); im.mesh = insul; im.position = Vector3(ix, 6.84, 0)
			im.material_override = insul_mat; im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pnode.add_child(im)
		if idx == 2:
			var xf := MeshInstance3D.new(); xf.mesh = xformer; xf.position = Vector3(0.26, 5.55, 0)
			xf.material_override = xformer_mat; xf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pnode.add_child(xf)

		var xf_global := Transform3D(Basis(Vector3.UP, pole_yaw), Vector3(upos.x, uh, upos.y))
		wire_anchors_l.append(xf_global * Vector3(-0.62, 6.90, 0.0))
		wire_anchors_r.append(xf_global * Vector3( 0.62, 6.90, 0.0))

	# Single MultiMeshInstance3D for ALL sagging catenary power lines (1 draw call instead of 60!)
	var wire_xforms: Array[Transform3D] = []
	for anchors in [wire_anchors_l, wire_anchors_r]:
		for i in range(anchors.size() - 1):
			var p0: Vector3 = anchors[i]
			var p1: Vector3 = anchors[i + 1]
			var segs := 8
			for s in range(segs):
				var t0 := float(s) / float(segs)
				var t1 := float(s + 1) / float(segs)
				var a := p0.lerp(p1, t0) - Vector3(0.0, 0.78 * 4.0 * t0 * (1.0 - t0), 0.0)
				var b := p0.lerp(p1, t1) - Vector3(0.0, 0.78 * 4.0 * t1 * (1.0 - t1), 0.0)
				var mid := (a + b) * 0.5
				var diff := b - a
				var seg_len := diff.length()
				if seg_len < 0.01:
					continue
				var up_dir := diff / seg_len
				var ref_v := Vector3.UP if absf(up_dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
				var rx := up_dir.cross(ref_v).normalized()
				var rz := rx.cross(up_dir).normalized()
				wire_xforms.append(Transform3D(Basis(rx, up_dir * (seg_len + 0.02), rz), mid))
	var wire_cyl := CylinderMesh.new()
	wire_cyl.top_radius = 0.022; wire_cyl.bottom_radius = 0.022; wire_cyl.height = 1.0; wire_cyl.radial_segments = 4
	var wire_mat := StandardMaterial3D.new()
	wire_mat.albedo_color = Color(0.18, 0.15, 0.13)
	wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var wire_mm := MultiMesh.new()
	wire_mm.transform_format = MultiMesh.TRANSFORM_3D
	wire_mm.mesh = wire_cyl
	wire_mm.instance_count = wire_xforms.size()
	for wi in range(wire_xforms.size()):
		wire_mm.set_instance_transform(wi, wire_xforms[wi])
	var wire_mmi := MultiMeshInstance3D.new()
	wire_mmi.multimesh = wire_mm
	wire_mmi.material_override = wire_mat
	wire_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire_mmi)

	# 7. Towering Hand-Painted Style-4 Golden-Cream Summer Cumulus Clouds crowning the 360-degree horizon!
	var cloud_specs: Array[Array] = [
		[Vector3(-38.0, 13.5, -68.0), Vector2(46.0, 23.0)],
		[Vector3(  6.0, 15.2, -74.0), Vector2(54.0, 27.0)],
		[Vector3( 36.0, 14.5, -64.0), Vector2(52.0, 26.0)], # Hero northeast cumulus towering above pond & utility wires!
		[Vector3( 62.0, 14.0, -34.0), Vector2(46.0, 23.0)],
		[Vector3(-68.0, 14.0, -18.0), Vector2(44.0, 22.0)],
		[Vector3( 72.0, 14.2,   8.0), Vector2(46.0, 23.0)],
		[Vector3( 56.0, 13.5,  46.0), Vector2(44.0, 22.0)],
		[Vector3(-54.0, 13.5,  48.0), Vector2(44.0, 22.0)],
	]
	for cs in cloud_specs:
		var cpos: Vector3 = cs[0]
		var csz: Vector2 = cs[1]
		var qm := QuadMesh.new()
		qm.size = csz
		var cmi := MeshInstance3D.new()
		cmi.mesh = qm
		cmi.position = cpos
		cmi.material_override = mat_lib.cloud_card_mat
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cmi)
		cmi.look_at(Vector3(0.0, cpos.y * 0.72, 0.0), Vector3.UP)

# ==========================================================
# v6.2 INTERACTIVE 3D NOTICEBOARD, UNLOCKABLE COURTYARD DECOR, KOI SCHOOL & LIVE OUTFITS!
# ==========================================================
func _build_courtyard_decor() -> void:
	# Always-present carved timber Courtyard Noticeboard (tap in 3D to open Daily Orders & Shop!)
	var nb := _spawn_glb("decor_noticeboard.glb", NOTICEBOARD_POS, -0.38, 1.04)
	_add_contact_shadow(nb, 1.05, 0.56, 0.42)

	# 1. Woven Cat Bed & Ceramic Fish Bowls beside the Stone Table
	var cb := _spawn_glb("decor_cat_bed.glb", Vector3(1.55, 0.0, 4.75), -0.65, 1.06, null, true, false)
	_add_contact_shadow(cb, 0.78, 0.68, 0.40)
	cb.visible = false
	decor_nodes["cat_bed"] = cb

	# 2. Curved Bamboo Porcelain Wind Chime Stand by the lotus shore
	var wc := _spawn_glb("decor_wind_chime.glb", Vector3(4.35, 0.0, 2.35), -1.10, 1.05, null, true, false)
	_add_contact_shadow(wc, 0.48, 0.48, 0.36)
	decor_chime_pivot = wc.find_child("ChimePivot", true, false) as Node3D
	wc.visible = false
	decor_nodes["wind_chime"] = wc

	# 3. Lashed Bamboo Courtyard Lantern Archway + real Warm Night OmniLight3D!
	var la := _spawn_glb("decor_lantern_arch.glb", Vector3(-2.6, 0.0, -0.8), 0.16, 1.06)
	arch_light = OmniLight3D.new()
	arch_light.position = Vector3(0.0, 2.15, 0.0)
	arch_light.light_color = Color(1.0, 0.76, 0.38)
	arch_light.omni_range = 10.5
	arch_light.light_energy = 0.0
	arch_light.visible = false
	la.add_child(arch_light)
	la.visible = false
	decor_nodes["lantern_arch"] = la

	# 4. Shaded Purple & Jade Grapevine Pergola arching right over the pondside stone bench!
	var gt := _spawn_glb("decor_grape_trellis.glb", Vector3(4.40, 0.0, 3.80), -PI * 0.42, 1.08)
	_add_contact_shadow(gt, 2.25, 1.55, 0.28)
	gt.visible = false
	decor_nodes["grape_trellis"] = gt

	# 5. Rustic Wooden Garden Swing nestled under the grand camphor tree shade!
	var ws := _spawn_glb("decor_wooden_swing.glb", SWING_POS, 0.52, 1.02)
	_add_contact_shadow(ws, 1.75, 0.96, 0.38)
	decor_swing_pivot = ws.find_child("SwingPivot", true, false) as Node3D
	if decor_swing_pivot:
		_swing_seat_anchor = Node3D.new()
		_swing_seat_anchor.position = Vector3(0.0, -2.21, 0.04)
		decor_swing_pivot.add_child(_swing_seat_anchor)
	ws.visible = false
	decor_nodes["wooden_swing"] = ws

	# 6. Bamboo Mountain-Spring Automatic Garden Irrigator (Shishi-odoshi!) at head of plots!
	var bf := _spawn_glb("decor_bamboo_fountain.glb", Vector3(-6.80, 0.0, 4.05), 0.0, 1.12, null, true, false)
	_add_contact_shadow(bf, 0.72, 0.72, 0.42)
	decor_fountain_pivot = bf.find_child("PivotArm", true, false) as Node3D
	bf.visible = false
	decor_nodes["bamboo_fountain"] = bf

	# 7. School of 5 Animated Calico 3D Pond Koi swimming gracefully in the lotus pond!
	var koi_root := Node3D.new()
	koi_root.visible = false
	add_child(koi_root)
	var koi_centers: Array[Vector3] = [
		Vector3(11.6, WATER_Y - 0.02,  2.2),
		Vector3(13.8, WATER_Y - 0.02, -1.8),
		Vector3(10.8, WATER_Y - 0.02,  6.4),
		Vector3(14.5, WATER_Y - 0.02,  5.2),
		Vector3(12.6, WATER_Y - 0.02, -5.0)
	]
	for ki in range(koi_centers.size()):
		var kn := _spawn_glb("decor_koi.glb", koi_centers[ki], randf() * TAU, 1.15 + float(ki % 2) * 0.16, koi_root, false, false)
		koi_fish.append({
			"node": kn,
			"tail": kn.find_child("TailPivot", true, false),
			"center": koi_centers[ki],
			"rx": 1.6 + float(ki % 3) * 0.55,
			"rz": 1.2 + float((ki + 1) % 3) * 0.50,
			"spd": 0.48 + float(ki % 3) * 0.11,
			"phase": float(ki) * 1.35
		})
	decor_nodes["koi_school"] = koi_root

func refresh_decor(newly_bought: String = "") -> void:
	for did in decor_nodes.keys():
		var n: Node3D = decor_nodes[did]
		var owned := GameState.has_decor(String(did))
		n.visible = owned
		if owned and String(did) == newly_bought:
			var burst_pos := n.position + Vector3(0.0, 0.85, 0.0)
			if String(did) == "koi_school":
				burst_pos = Vector3(11.6, WATER_Y + 0.35, 2.2)
			_spawn_vfx_burst("sparkle", burst_pos, 16)
			_spawn_vfx_burst("leaf", burst_pos, 10)
			SoundSynth.play_quest_done()
	if newly_bought == "golden_harvest":
		for i in range(8):
			plot_bounce[i] = 1.0
			_spawn_vfx_burst("sparkle", PLOT_POSITIONS[i] + Vector3(0.0, 0.45, 0.0), 6)
		SoundSynth.play_quest_done()
	if newly_bought == "bamboo_fountain":
		for i in range(8):
			GameState.plot_states[i]["watered"] = true
			_spawn_vfx_burst("water", PLOT_POSITIONS[i] + Vector3(0.0, 0.50, 0.0), 6)

func refresh_hero_outfit() -> void:
	if not hero_model:
		return
	var spec := GameState.get_outfit_spec(GameState.active_outfit)
	mat_lib.apply_hero_outfit(hero_model, spec)
	if vfx_root and player_root:
		_spawn_vfx_burst("sparkle", player_root.position + Vector3(0.0, 0.85, 0.0), 12)

# ==========================================================
# STUDIO GHIBLI / STYLE-4 3D TREES (Gnarled Blender Trunks + Layered Leaf Card Canopies!)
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
		var n := Vector3(0.0, 0.88, 0.20).normalized()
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

	# 1. MAJESTIC SUNLIT CAMPHOR TREE beside farmhouse + 15 Dry-Shore Village & Hillside Trees!
	var leaf_mat := mat_lib.make_foliage_card_mat("card_foliage_cluster.png", 2, 0.11, Color(1.04, 1.02, 0.94))
	var puff_transforms: Array[Transform3D] = []

	var tree_spots: Array[Array] = [
		[Vector2(-6.6, -6.2), 1.44, 1.0, 52],  # Iconic giant sunlit camphor arching over eaves & yard!
		[Vector2(-14.5, -10.0), 1.00, 1.2, 18],
		[Vector2(-18.5, 4.0), 1.08, 2.1, 18],
		[Vector2(-12.0, 18.5), 0.98, 0.6, 16],
		[Vector2(-24.0, -18.0), 1.18, 3.0, 15],
		[Vector2(-8.0, -28.0), 1.22, 1.5, 16],
		[Vector2(8.5, -24.5), 1.12, 2.4, 16],
		[Vector2(16.0, -23.5), 1.08, 0.4, 15],
		[Vector2(-28.0, -4.0), 1.25, 1.9, 14],
		[Vector2(-26.0, 16.0), 1.15, 0.9, 14],
		[Vector2(2.0, 24.0), 1.00, 2.6, 15],
		[Vector2(26.0, -23.5), 1.28, 1.1, 14],
		[Vector2(45.5, -8.0), 1.32, 2.2, 14],
		[Vector2(45.5, 14.0), 1.28, 0.7, 14],
		[Vector2(-18.0, -34.0), 1.35, 1.8, 14],
		[Vector2(2.0, -36.0), 1.40, 2.9, 14],
	]

	for ts in tree_spots:
		var tpos2: Vector2 = ts[0]
		var tsc: float = ts[1]
		var trot: float = ts[2]
		var npuffs: int = ts[3]
		var th := get_terrain_height(tpos2.x, tpos2.y)
		if is_pond_basin(tpos2.x, tpos2.y) or th < -0.05:
			continue
		var near_yard := tpos2.length() <= 16.0
		_spawn_glb("camphor_trunk.glb", Vector3(tpos2.x, th, tpos2.y), trot, tsc, null, near_yard, tpos2.length() <= 24.0)

		for k in range(npuffs):
			var u := rng.randf()
			var v := rng.randf()
			var theta := u * TAU
			var phi := acos(1.0 - v * 1.15)
			var rad := rng.randf_range(0.55, 3.60) * tsc
			var px := tpos2.x + sin(phi) * cos(theta) * rad * 1.18
			var py := th + 3.85 * tsc + cos(phi) * rad * 0.78 + rng.randf_range(0.0, 1.25 * tsc)
			var pz := tpos2.y + sin(phi) * sin(theta) * rad * 1.18
			var ps := rng.randf_range(2.00, 2.95) * tsc
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))).scaled(Vector3(ps, ps * 0.86, ps))
			puff_transforms.append(Transform3D(b, Vector3(px, py, pz)))

	var canopy_mm := MultiMesh.new()
	canopy_mm.transform_format = MultiMesh.TRANSFORM_3D
	canopy_mm.mesh = _make_puff_mesh(1.18)
	canopy_mm.instance_count = puff_transforms.size()
	for i in range(puff_transforms.size()):
		canopy_mm.set_instance_transform(i, puff_transforms[i])
	var canopy_mmi := MultiMeshInstance3D.new()
	canopy_mmi.multimesh = canopy_mm
	canopy_mmi.material_override = leaf_mat
	# Alpha-discard canopy puffs skip shadow map pass (terrain shader already paints crisp dappled leaf shade!)
	canopy_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(canopy_mmi)

	# 2. PONDSIDE WEEPING WILLOWS (Graceful cascading sunlit v4 willow curtains!)
	var willow_mat := mat_lib.make_foliage_card_mat("card_willow.png", 1, 0.22, Color(1.0, 1.0, 0.96))
	var willow_quad := _make_crossed_card_mesh(2.55, 3.15, false)
	var willow_xforms: Array[Transform3D] = []
	for wspec in [
		[Vector2(6.8, 10.6), 1.18, -0.4],
		[Vector2(7.4, -10.8), 1.14, 0.35],
		[Vector2(18.5, 22.0), 1.25, 2.2]
	]:
		var wp2: Vector2 = wspec[0]
		var wsc: float = wspec[1]
		var wrot: float = wspec[2]
		var wh := get_terrain_height(wp2.x, wp2.y)
		_spawn_glb("willow_trunk.glb", Vector3(wp2.x, wh, wp2.y), wrot, wsc, null, wp2.length() <= 18.0, wp2.length() <= 18.0)
		for k in range(18):
			var ang := rng.randf() * TAU
			var rr := rng.randf_range(0.6, 2.9) * wsc
			var cx := wp2.x + cos(ang) * rr + cos(wrot) * 0.8
			var cz := wp2.y + sin(ang) * rr
			var cy := wh + rng.randf_range(2.6, 4.1) * wsc
			var s := rng.randf_range(1.02, 1.54) * wsc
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
	wil_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wil_mmi)

	# 3. 620 FULLER WIND-SWAYING RICE PADDY & MEADOW GRASS TUFTS (43% less overdraw, equally lush!)
	var grass_mat := mat_lib.make_foliage_card_mat("card_grass.png", 0, 0.16, Color(1.0, 1.0, 0.96))
	var grass_xforms: Array[Transform3D] = []
	for _i in range(620):
		var gx := rng.randf_range(-40.0, 30.0)
		var gz := rng.randf_range(-36.0, 34.0)
		var gh := get_terrain_height(gx, gz)
		if gh < -0.04:
			continue
		if gx > -10.8 and gx < 6.2 and gz > -13.5 and gz < 14.5:
			continue
		if _road_dist(gx, gz) < 1.85:
			continue
		var gs := rng.randf_range(0.86, 1.56)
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

	# 4A. GOLDEN SUMMER MARIGOLD BUSHES hugging courtyard borders, pond bank & garden edges (like photo-1.jpg!)
	var mar_mat := mat_lib.make_foliage_card_mat("card_wildflowers.png", 0, 0.10, Color(1.0, 1.0, 0.98))
	var lav_mat := mat_lib.make_foliage_card_mat("card_lavender.png", 0, 0.12, Color(1.0, 1.0, 1.0))
	var mar_xforms: Array[Transform3D] = []
	var lav_xforms: Array[Transform3D] = []

	# Hand-curated scenic flower accents around porch steps, stone bench, pond edge & garden corners
	var hero_marigolds: Array[Vector3] = [
		Vector3(5.2, 0.0, -2.6), Vector3(5.8, 0.0, 2.4), Vector3(4.6, 0.0, 6.2),
		Vector3(3.4, 0.0, 9.2), Vector3(-3.8, 0.0, 3.4), Vector3(-3.6, 0.0, 8.6),
		Vector3(5.5, 0.0, 8.8), Vector3(-9.8, 0.0, 4.4), Vector3(-3.2, 0.0, -4.6)
	]
	for p in hero_marigolds:
		var bs := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.15, 1.05, 1.15))
		mar_xforms.append(Transform3D(bs, Vector3(p.x, get_terrain_height(p.x, p.z) - 0.03, p.z)))

	var hero_lavender: Array[Vector3] = [
		Vector3(5.4, 0.0, 4.8), Vector3(4.2, 0.0, 8.4), Vector3(-3.4, 0.0, 11.2),
		Vector3(-9.8, 0.0, 9.4), Vector3(-7.0, 0.0, 14.2), Vector3(-2.6, 0.0, 13.8),
		Vector3(5.8, 0.0, -4.8), Vector3(-4.2, 0.0, -3.2)
	]
	for p in hero_lavender:
		var bs := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.20, 1.15, 1.20))
		lav_xforms.append(Transform3D(bs, Vector3(p.x, get_terrain_height(p.x, p.z) - 0.03, p.z)))

	for _i in range(155):
		var fx := rng.randf_range(-16.0, 11.5)
		var fz := rng.randf_range(-14.0, 22.0)
		var fh := get_terrain_height(fx, fz)
		if fh < -0.05:
			continue
		if fx > -3.4 and fx < 4.4 and fz > -5.2 and fz < 8.4:
			continue
		if fx > -10.0 and fx < -3.6 and fz > 4.2 and fz < 13.6:
			continue
		if fx > -5.2 and fx < 5.2 and fz > -13.0 and fz < -4.5:
			continue
		if _road_dist(fx, fz) < 1.55:
			continue
		var fs := rng.randf_range(0.84, 1.38)
		var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(fs, fs, fs))
		if rng.randf() < 0.54:
			mar_xforms.append(Transform3D(b, Vector3(fx, fh - 0.03, fz)))
		else:
			lav_xforms.append(Transform3D(b, Vector3(fx, fh - 0.03, fz)))

	for fpair in [[mar_xforms, mar_mat, 1.05, 0.85], [lav_xforms, lav_mat, 1.05, 0.96]]:
		var arr_xf: Array[Transform3D] = fpair[0]
		var fm := MultiMesh.new()
		fm.transform_format = MultiMesh.TRANSFORM_3D
		fm.mesh = _make_crossed_card_mesh(float(fpair[2]), float(fpair[3]), true)
		fm.instance_count = arr_xf.size()
		for i in range(arr_xf.size()):
			fm.set_instance_transform(i, arr_xf[i])
		var fmmi := MultiMeshInstance3D.new()
		fmmi.multimesh = fm
		fmmi.material_override = fpair[1]
		fmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fmmi)

	# 5. 115 FULLER POND SHORELINE REEDS & CATTAILS framing the emerald water!
	var reed_mat := mat_lib.make_foliage_card_mat("card_reeds.png", 0, 0.14, Color(1.0, 1.0, 0.96))
	var reed_xforms: Array[Transform3D] = []
	for k in range(115):
		var rz := rng.randf_range(-17.0, 28.0)
		var rx := _pond_shore_x(rz) + rng.randf_range(-0.9, 1.1)
		if absf(rz - 0.3) < 3.1:
			continue
		var rh := get_terrain_height(rx, rz)
		var rs := rng.randf_range(0.95, 1.62)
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

	# 6. EMERALD POND LOTUS PADS + UPRIGHT BLOOMING PINK LOTUS BOUQUETS!
	var pad_mat := mat_lib.make_foliage_card_mat("card_lotus_pad.png", 2, 0.03, Color(1.0, 1.0, 0.98))
	var bloom_mat := mat_lib.make_foliage_card_mat("card_lotus_bloom.png", 0, 0.07, Color(1.0, 1.0, 1.0))
	var pad_plane := PlaneMesh.new()
	pad_plane.size = Vector2(1.18, 1.18)
	var pad_xforms: Array[Transform3D] = []
	var fl_xforms: Array[Transform3D] = []
	for _i in range(72):
		var lz := rng.randf_range(-16.0, 26.0)
		var lx := _pond_shore_x(lz) + rng.randf_range(1.6, 22.0)
		if Vector2(lx, lz).distance_to(Vector2(10.6, 0.4)) < 3.4:
			continue
		var ls := rng.randf_range(0.76, 1.40)
		var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(ls, 1.0, ls))
		pad_xforms.append(Transform3D(b, Vector3(lx, WATER_Y + 0.035, lz)))
		if rng.randf() < 0.42:
			var fb := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(ls * 0.95, ls * 0.95, ls * 0.95))
			fl_xforms.append(Transform3D(fb, Vector3(lx, WATER_Y - 0.02, lz)))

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
	lot_mm.mesh = _make_crossed_card_mesh(1.15, 0.98, true)
	lot_mm.instance_count = fl_xforms.size()
	for i in range(fl_xforms.size()):
		lot_mm.set_instance_transform(i, fl_xforms[i])
	var lot_mmi := MultiMeshInstance3D.new()
	lot_mmi.multimesh = lot_mm
	lot_mmi.material_override = bloom_mat
	lot_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lot_mmi)

# ==========================================================
# 8 STYLE-4 RAISED WOODEN TIMBER GARDEN BEDS WITH SCULPTED CROPS
# ==========================================================
func _build_garden_plots() -> void:
	var curb_x := BoxMesh.new(); curb_x.size = Vector3(2.44, 0.17, 0.10)
	var curb_z := BoxMesh.new(); curb_z.size = Vector3(0.10, 0.17, 1.80)
	var stake_m := BoxMesh.new(); stake_m.size = Vector3(0.13, 0.25, 0.13)
	var soil_m := BoxMesh.new(); soil_m.size = Vector3(2.26, 0.13, 1.62)
	var orb_m  := SphereMesh.new(); orb_m.radius = 0.042; orb_m.height = 0.084; orb_m.radial_segments = 8; orb_m.rings = 4
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(1.0, 0.88, 0.34, 0.78)
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(1.0, 0.82, 0.24)
	orb_mat.emission_energy_multiplier = 1.45
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Hand-painted gouache grass-tuft cards + textured mossy pebbles for unreclaimed plots, and floating golden starlight sparks for giant crops!
	var weed_card_m := _make_crossed_card_mesh(0.86, 0.72, true)
	var weed_card_mat := mat_lib.make_foliage_card_mat("card_grass.png", 0, 0.14, Color(0.82, 0.88, 0.62))
	var peb_m := SphereMesh.new(); peb_m.radius = 0.12; peb_m.height = 0.14; peb_m.radial_segments = 7; peb_m.rings = 4
	var peb_mat := mat_lib._get_no_outline_variant(mat_lib.mats["mat_cobble"])
	var gspark_m := SphereMesh.new(); gspark_m.radius = 0.068; gspark_m.height = 0.135; gspark_m.radial_segments = 7; gspark_m.rings = 4
	var gspark_mat := StandardMaterial3D.new()
	gspark_mat.albedo_color = Color(1.0, 0.90, 0.34, 0.94)
	gspark_mat.emission_enabled = true
	gspark_mat.emission = Color(1.0, 0.82, 0.18)
	gspark_mat.emission_energy_multiplier = 2.4
	gspark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Batch all 64 garden bed planks & corner stakes into just 3 MultiMesh draw calls!
	var cx_xforms: Array[Transform3D] = []
	var cz_xforms: Array[Transform3D] = []
	var st_xforms: Array[Transform3D] = []

	for i in range(8):
		var ppos := PLOT_POSITIONS[i]
		var root := Node3D.new()
		root.position = ppos
		add_child(root)

		for sz in [-0.85, 0.85]:
			cx_xforms.append(Transform3D(Basis.IDENTITY, ppos + Vector3(0, 0.08, sz)))
		for sx in [-1.18, 1.18]:
			cz_xforms.append(Transform3D(Basis.IDENTITY, ppos + Vector3(sx, 0.08, 0)))
		for sx in [-1.18, 1.18]:
			for sz in [-0.85, 0.85]:
				st_xforms.append(Transform3D(Basis.IDENTITY, ppos + Vector3(sx, 0.12, sz)))

		var soil := MeshInstance3D.new()
		soil.mesh = soil_m
		soil.position = Vector3(0, 0.065, 0)
		soil.material_override = mat_lib.soil_dry_mat
		soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(soil)

		var crop_holder := Node3D.new()
		crop_holder.position = Vector3(0, 0.12, 0)
		root.add_child(crop_holder)

		# Overgrown hand-painted gouache wild weeds & mossy pebbles on unreclaimed plots!
		var weed_holder := Node3D.new()
		weed_holder.position = Vector3(0, 0.11, 0)
		var wspots := [Vector3(-0.56, 0.0, -0.22), Vector3(0.08, 0.0, 0.14), Vector3(0.58, 0.0, -0.18)]
		for wk in range(wspots.size()):
			var wt := MeshInstance3D.new()
			wt.mesh = weed_card_m
			wt.material_override = weed_card_mat
			wt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wt.position = wspots[wk]
			wt.rotation.y = float(wk) * 1.15 + float(i) * 0.65
			var ws := 0.88 + fmod(float(wk + i), 3.0) * 0.14
			wt.scale = Vector3(ws, ws, ws)
			weed_holder.add_child(wt)
		for pk in range(2):
			var pb := MeshInstance3D.new()
			pb.mesh = peb_m
			pb.material_override = peb_mat
			pb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pb.position = Vector3(-0.36 + float(pk) * 0.78, 0.05, 0.30 - float(pk) * 0.52)
			pb.scale = Vector3(1.18, 0.68, 0.96)
			weed_holder.add_child(pb)
		weed_holder.visible = bool(GameState.plot_states[i].get("weedy", false))
		root.add_child(weed_holder)

		# Orbiting golden starlight sparks floating cleanly ABOVE Giant Golden Crops (zero mesh clipping!)
		var gold_aura := Node3D.new()
		gold_aura.position = Vector3(0.0, 1.02, 0.0)
		for sk in range(3):
			var sp := MeshInstance3D.new()
			sp.mesh = gspark_m
			sp.material_override = gspark_mat
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := float(sk) * (TAU / 3.0)
			sp.position = Vector3(cos(ang) * 0.52, float(sk % 2) * 0.14, sin(ang) * 0.52)
			gold_aura.add_child(sp)
		gold_aura.visible = false
		root.add_child(gold_aura)

		# Soft glowing golden harvest dew-orb (clean storybook visual cue instead of noisy text!)
		var ripe_orb := MeshInstance3D.new()
		ripe_orb.mesh = orb_m
		ripe_orb.material_override = orb_mat
		ripe_orb.position = Vector3(0.0, 0.95, 0.0)
		ripe_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ripe_orb.visible = false
		root.add_child(ripe_orb)

		plot_visuals.append({
			"root": root,
			"soil": soil,
			"holder": crop_holder,
			"weeds": weed_holder,
			"gold_aura": gold_aura,
			"badge": ripe_orb,
			"rendered_crop": ""
		})

	var wood_no_out := mat_lib._get_no_outline_variant(mat_lib.mats["mat_wood"])
	var darkw_no_out := mat_lib._get_no_outline_variant(mat_lib.mats["mat_dark_wood"])
	for bp in [[curb_x, cx_xforms, wood_no_out], [curb_z, cz_xforms, wood_no_out], [stake_m, st_xforms, darkw_no_out]]:
		var xfs: Array[Transform3D] = bp[1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bp[0]
		mm.instance_count = xfs.size()
		for j in range(xfs.size()):
			mm.set_instance_transform(j, xfs[j])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = bp[2]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)

	# Soft glowing golden selection frame when standing near a plot
	var rm := BoxMesh.new(); rm.size = Vector3(2.58, 0.04, 1.94)
	plot_ring = MeshInstance3D.new()
	plot_ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.95, 0.58, 0.36)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plot_ring.material_override = rmat
	plot_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		Vector3(-0.66, 0.0, -0.38), Vector3(0.02, 0.0, -0.34), Vector3(0.64, 0.0, -0.40),
		Vector3(-0.60, 0.0,  0.38), Vector3(-0.02, 0.0, 0.36), Vector3(0.66, 0.0,  0.34)
	]
	for k in range(spots.size()):
		var inst := scn.instantiate() as Node3D
		inst.position = spots[k]
		inst.rotation.y = float(k) * 1.28 + float(idx) * 0.55
		var vs := 0.90 + fmod(float(k * 7 + idx * 3), 5.0) * 0.06
		inst.scale = Vector3(vs, vs * 1.04, vs)
		# Skip 2nd ink outline & directional shadow pass on the 48 dense crop plants (huge mobile win!)
		mat_lib.apply_materials_to_glb(inst, false, false)
		holder.add_child(inst)

# ==========================================================
# VEHICLES, WHITE CAT, POULTRY, WATERFOWL & 3 STORY NPCS
# ==========================================================
func _build_vehicles_and_cast() -> void:
	# 1. Rideable Black Electric Scooter + real Night Headlight SpotLight3D + Grounded Contact AO!
	scooter_node = _spawn_glb("scooter.glb", SCOOTER_HOME, 0.55, 1.05)
	_add_contact_shadow(scooter_node, 0.56, 0.96, 0.46)
	scooter_spot = SpotLight3D.new()
	scooter_spot.position = Vector3(0.0, 0.95, 0.65)
	scooter_spot.rotation_degrees = Vector3(-12.0, 180.0, 0.0)
	scooter_spot.light_color = Color(1.0, 0.94, 0.72)
	scooter_spot.spot_range = 14.0
	scooter_spot.spot_angle = 36.0
	scooter_spot.light_energy = 0.0
	scooter_spot.visible = false
	scooter_node.add_child(scooter_spot)

	# 2. Rowable Wooden Rowboat with Articulated Oars moored beside wooden dock!
	boat_node = _spawn_glb("rowboat.glb", BOAT_HOME, -0.35, 1.10)
	boat_oar_l = boat_node.find_child("OarLPivot", true, false) as Node3D
	boat_oar_r = boat_node.find_child("OarRPivot", true, false) as Node3D

	# 3. Fully Articulated White Cat 小白 (4 Moving Paws + Body + Head + Tail!) + Grounded Contact AO Shadow
	cat_node = _spawn_glb("cat_white.glb", CAT_HOME, -0.6, 1.15)
	_add_contact_shadow(cat_node, 0.36, 0.42, 0.44)
	cat_body   = cat_node.find_child("BodyPivot", true, false) as Node3D
	cat_tail   = cat_node.find_child("TailPivot", true, false) as Node3D
	cat_head   = cat_node.find_child("HeadPivot", true, false) as Node3D
	cat_leg_fl = cat_node.find_child("LegFLPivot", true, false) as Node3D
	cat_leg_fr = cat_node.find_child("LegFRPivot", true, false) as Node3D
	cat_leg_bl = cat_node.find_child("LegBLPivot", true, false) as Node3D
	cat_leg_br = cat_node.find_child("LegBRPivot", true, false) as Node3D

	# 4. Articulated Courtyard Rooster & 3 Hens (Strutting Legs, Pecking Neck, Fluttering Wings!)
	var ch_specs: Array[Dictionary] = [
		{"glb": "rooster.glb", "pos": Vector3(-2.4, 0.0, 0.4), "sc": 1.15},
		{"glb": "hen.glb",     "pos": Vector3(-3.8, 0.0, 2.8), "sc": 1.08},
		{"glb": "hen.glb",     "pos": Vector3( 1.8, 0.0, 1.4), "sc": 1.05},
		{"glb": "hen.glb",     "pos": Vector3(-1.8, 0.0, 7.6), "sc": 1.05}
	]
	for sp in ch_specs:
		var p: Vector3 = sp["pos"]
		var ch_n := _spawn_glb(String(sp["glb"]), p, randf() * TAU, float(sp["sc"]))
		_add_contact_shadow(ch_n, 0.28, 0.32, 0.40)
		chickens.append({
			"node": ch_n,
			"head": ch_n.find_child("HeadPivot", true, false),
			"wing_l": ch_n.find_child("WingLPivot", true, false),
			"wing_r": ch_n.find_child("WingRPivot", true, false),
			"leg_l": ch_n.find_child("LegLPivot", true, false),
			"leg_r": ch_n.find_child("LegRPivot", true, false),
			"target": p + Vector3(randf_range(-2.2, 2.2), 0.0, randf_range(-2.2, 2.2)),
			"pause": randf_range(1.0, 3.0),
			"phase": randf() * TAU,
			"flutter": 0.0,
			"next_flutter": randf_range(3.5, 9.0)
		})

	# Woven golden straw chicken egg nest (replaces floating raw white spheres!)
	chicken_egg_node = _spawn_glb("egg_nest_chicken.glb", Vector3(-3.5, 0.0, -0.6), 0.4, 1.18)
	_add_contact_shadow(chicken_egg_node, 0.42, 0.42, 0.40)

	# 5. Swimming Articulated White Geese & Mallard Ducks in the Emerald Lotus Pond!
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
			"head": wn.find_child("HeadPivot", true, false),
			"wing_l": wn.find_child("WingLPivot", true, false),
			"wing_r": wn.find_child("WingRPivot", true, false),
			"target": Vector3(randf_range(9.5, 22.0), WATER_Y, randf_range(-10.0, 16.0)),
			"speed": float(wf["spd"]),
			"phase": randf() * TAU,
			"dabble": 0.0,
			"next_dabble": randf_range(3.0, 8.5),
			"wake_cd": randf_range(0.5, 2.0)
		})

	# Woven reed duck egg nest by the willow shore!
	duck_egg_node = _spawn_glb("egg_nest_duck.glb", Vector3(6.0, 0.0, 7.2), -0.5, 1.15)
	_add_contact_shadow(duck_egg_node, 0.40, 0.40, 0.38)

	# 6. 3 Sculpted Articulated Visiting Story NPCs (Breathing, Greeting Waves & Live Easel Painting!)
	var npc_defs: Array[Dictionary] = [
		{
			"id": "grandma_wang", "name": "隔壁王奶奶", "role": "热心肠老邻",
			"glb": "npc_grandma.glb", "portrait": "npc_grandma.png",
			"pos": Vector3(-2.4, 0.0, 11.4), "rot": 2.4,
			"quest_id": "q_grandma_veggies", "need_item": "bokchoy", "need_count": 2, "reward": 120,
			"intro": [
				"囡囡呀，回到外婆这间白墙黛瓦的老院子住得可还舒心？",
				"菜畦里的嫩青菜长得真水灵，点一下菜畦就能自动走过去采摘，帮奶奶采 2 份【嫩青菜】来，奶奶给你 120 铜钱！"
			],
			"done": [
				"哎哟，这青菜还沾着晨露呢！拿好 120 铜钱，中午来奶奶家尝鲜汤！",
				"门前那辆小电驴刚充满电，点它就能骑上沿左边乡道去稻田和拱桥兜风啦！"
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
				"你好！你这座白墙黛瓦的小院配碧绿荷塘，阳光透过老樟树洒在青石板上美得像宫崎骏动画！",
				"我想画一幅《荷风跃鱼图》，能去木栈道甩竿帮我钓 1 条【活鲫鱼】吗？酬劳 180 铜钱！"
			],
			"done": [
				"太生动了！鱼鳞在阳光下闪着银光，这幅夏景写生终于圆满了，180 铜钱请收下！",
				"点顶部「更多」可以随时切换傍晚和夏夜，农舍暖灯配满塘萤火虫与摇篮曲超级治愈！"
			]
		}
	]

	for nd in npc_defs:
		var p: Vector3 = nd["pos"]
		p.y = get_terrain_height(p.x, p.z)
		var nn := _spawn_glb(String(nd["glb"]), p, float(nd["rot"]), 1.12)
		_add_contact_shadow(nn, 0.48, 0.48, 0.44)
		nd["node"] = nn
		nd["torso"] = nn.find_child("TorsoPivot", true, false)
		nd["head"] = nn.find_child("HeadPivot", true, false)
		nd["arm_l"] = nn.find_child("ArmLPivot", true, false)
		nd["arm_r"] = nn.find_child("ArmRPivot", true, false)
		nd["base_rot"] = float(nd["rot"])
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
	var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.86, 0.83, 0.76)
	canv.material_override = cmat; easel.add_child(canv)
	_add_contact_shadow(easel, 0.48, 0.42, 0.36)
	add_child(easel)

# ==========================================================
# v7.0 STARDEW WORLD EVENTS: COURTYARD WEEDS/DEBRIS, GLOWING DIG MOUNDS,
# DRIFTING POND BOTTLES & LITTLE WHITE'S EXPEDITION GIFT HALO!
# ==========================================================
func _build_stardew_world_events() -> void:
	_world_events_root = Node3D.new()
	add_child(_world_events_root)

	# 1. Little White's floating golden gift-box beacon (shown when cat_gift_ready == true!)
	cat_gift_halo = Node3D.new()
	cat_gift_halo.position = Vector3(0.0, 0.72, 0.0)
	var gbox_m := BoxMesh.new(); gbox_m.size = Vector3(0.18, 0.16, 0.18)
	var gbox_mat := StandardMaterial3D.new()
	gbox_mat.albedo_color = Color(0.96, 0.42, 0.32)
	gbox_mat.emission_enabled = true
	gbox_mat.emission = Color(0.95, 0.46, 0.24)
	gbox_mat.emission_energy_multiplier = 0.65
	var gbox := MeshInstance3D.new()
	gbox.mesh = gbox_m; gbox.material_override = gbox_mat
	gbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cat_gift_halo.add_child(gbox)
	var grib_m := BoxMesh.new(); grib_m.size = Vector3(0.20, 0.18, 0.045)
	var grib_mat := StandardMaterial3D.new()
	grib_mat.albedo_color = Color(1.0, 0.88, 0.30)
	grib_mat.emission_enabled = true
	grib_mat.emission = Color(1.0, 0.84, 0.22)
	grib_mat.emission_energy_multiplier = 1.4
	for ry in [0.0, PI * 0.5]:
		var rb := MeshInstance3D.new()
		rb.mesh = grib_m; rb.rotation.y = ry; rb.material_override = grib_mat
		rb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cat_gift_halo.add_child(rb)
	cat_node.add_child(cat_gift_halo)

	# 2. Initial 10 overgrown courtyard debris clumps (hand-painted gouache weed tufts, fallen camphor branches & mossy stones!)
	var weed_card := _make_crossed_card_mesh(0.92, 0.78, true)
	var weed_mat := mat_lib.make_foliage_card_mat("card_grass.png", 0, 0.14, Color(0.82, 0.90, 0.64))
	var weed_warm_mat := mat_lib.make_foliage_card_mat("card_grass.png", 0, 0.14, Color(0.92, 0.86, 0.56))
	var twig_m := CylinderMesh.new(); twig_m.top_radius = 0.024; twig_m.bottom_radius = 0.044; twig_m.height = 0.72; twig_m.radial_segments = 6
	var twig_mat := mat_lib._get_no_outline_variant(mat_lib.mats["mat_bark"])
	var rock_m := SphereMesh.new(); rock_m.radius = 0.20; rock_m.height = 0.22; rock_m.radial_segments = 8; rock_m.rings = 5
	var rock_mat := mat_lib._get_no_outline_variant(mat_lib.mats["mat_cobble"])

	yard_debris_nodes.clear()
	for i in range(GameState.DEBRIS_SPOTS.size()):
		var spec: Dictionary = GameState.DEBRIS_SPOTS[i]
		var p: Vector3 = spec["pos"]
		p.y = get_terrain_height(p.x, p.z)
		var kind := String(spec["kind"])
		var root := Node3D.new()
		root.position = p
		_world_events_root.add_child(root)
		_add_contact_shadow(root, 0.44, 0.40, 0.34)
		if kind == "weed":
			for k in range(2):
				var w := MeshInstance3D.new()
				w.mesh = weed_card
				w.material_override = weed_mat if k == 0 else weed_warm_mat
				w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				w.position = Vector3((float(k) - 0.5) * 0.26, 0.0, (float(k) - 0.5) * 0.16)
				w.rotation.y = float(i) * 0.9 + float(k) * 0.75
				var s := 0.92 + float((k + i) % 3) * 0.14
				w.scale = Vector3(s, s, s)
				root.add_child(w)
		elif kind == "twig":
			for k in range(3):
				var tw := MeshInstance3D.new()
				tw.mesh = twig_m; tw.material_override = twig_mat
				tw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tw.position = Vector3(float(k - 1) * 0.15, 0.045, float((k % 2) * 2 - 1) * 0.10)
				tw.rotation = Vector3(PI * 0.5 - 0.08, float(k) * 1.15 + float(i), 0.14)
				root.add_child(tw)
			var lf := MeshInstance3D.new()
			lf.mesh = weed_card; lf.material_override = weed_warm_mat
			lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lf.position = Vector3(0.14, 0.0, -0.06); lf.scale = Vector3(0.66, 0.58, 0.66)
			root.add_child(lf)
		else:
			for k in range(3):
				var rk := MeshInstance3D.new()
				rk.mesh = rock_m; rk.material_override = rock_mat
				rk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var ang := float(k) * 2.1 + float(i)
				rk.position = Vector3(cos(ang) * 0.18, 0.075, sin(ang) * 0.18)
				var s := 0.75 + float(k) * 0.24
				rk.scale = Vector3(s, s * 0.66, s * 0.92)
				root.add_child(rk)
			var ms := MeshInstance3D.new()
			ms.mesh = weed_card; ms.material_override = weed_mat
			ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ms.position = Vector3(0.16, 0.0, -0.10); ms.scale = Vector3(0.62, 0.56, 0.62)
			root.add_child(ms)
		yard_debris_nodes.append(root)

	_refresh_world_events()

func _refresh_world_events() -> void:
	if cat_gift_halo:
		cat_gift_halo.visible = GameState.cat_gift_ready
	for i in range(yard_debris_nodes.size()):
		yard_debris_nodes[i].visible = not GameState.is_debris_cleared(i)

	# Rebuild daily glowing Dig Spots (Stardew-style artifact spots!)
	for d in dig_spot_nodes:
		var dn: Node3D = d["node"]
		if is_instance_valid(dn):
			dn.queue_free()
	dig_spot_nodes.clear()

	var mound_m := SphereMesh.new(); mound_m.radius = 0.36; mound_m.height = 0.22; mound_m.radial_segments = 8; mound_m.rings = 4
	var mound_mat := StandardMaterial3D.new(); mound_mat.albedo_color = Color(0.32, 0.22, 0.13); mound_mat.roughness = 0.96
	var spark_m := SphereMesh.new(); spark_m.radius = 0.055; spark_m.height = 0.11; spark_m.radial_segments = 6; spark_m.rings = 4
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.88, 0.34, 0.90)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.82, 0.22)
	spark_mat.emission_energy_multiplier = 2.0
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for idx in range(GameState.dig_spots.size()):
		var sp: Dictionary = GameState.dig_spots[idx]
		if bool(sp.get("dug", false)):
			continue
		var px := float(sp["pos_x"])
		var pz := float(sp["pos_z"])
		var py := get_terrain_height(px, pz)
		var root := Node3D.new()
		root.position = Vector3(px, py, pz)
		_world_events_root.add_child(root)

		var md := MeshInstance3D.new()
		md.mesh = mound_m; md.material_override = mound_mat
		md.position = Vector3(0.0, 0.04, 0.0)
		md.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(md)

		var sparks: Array[Node3D] = []
		for sk in range(3):
			var sm := MeshInstance3D.new()
			sm.mesh = spark_m; sm.material_override = spark_mat
			sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := float(sk) * (TAU / 3.0)
			sm.position = Vector3(cos(ang) * 0.18, 0.32 + float(sk) * 0.08, sin(ang) * 0.18)
			root.add_child(sm)
			sparks.append(sm)

		dig_spot_nodes.append({"idx": idx, "node": root, "sparks": sparks, "pos": root.position})

	# Rebuild daily drifting Lotus Pond Message Bottles!
	for b in bottle_nodes:
		var bn: Node3D = b["node"]
		if is_instance_valid(bn):
			bn.queue_free()
	bottle_nodes.clear()

	var bot_body := CylinderMesh.new(); bot_body.top_radius = 0.075; bot_body.bottom_radius = 0.085; bot_body.height = 0.28; bot_body.radial_segments = 8
	var bot_neck := CylinderMesh.new(); bot_neck.top_radius = 0.036; bot_neck.bottom_radius = 0.052; bot_neck.height = 0.12; bot_neck.radial_segments = 7
	var bot_cork := CylinderMesh.new(); bot_cork.top_radius = 0.034; bot_cork.bottom_radius = 0.030; bot_cork.height = 0.06; bot_cork.radial_segments = 6
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.55, 0.88, 0.78, 0.82)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.45, 0.90, 0.76)
	glass_mat.emission_energy_multiplier = 0.55
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cork_mat := StandardMaterial3D.new(); cork_mat.albedo_color = Color(0.68, 0.48, 0.28)
	var paper_m := CylinderMesh.new(); paper_m.top_radius = 0.042; paper_m.bottom_radius = 0.042; paper_m.height = 0.18; paper_m.radial_segments = 6
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color(0.99, 0.95, 0.82)
	paper_mat.emission_enabled = true
	paper_mat.emission = Color(1.0, 0.92, 0.62)
	paper_mat.emission_energy_multiplier = 0.85
	var glint_m := TorusMesh.new(); glint_m.inner_radius = 0.24; glint_m.outer_radius = 0.30; glint_m.rings = 14; glint_m.ring_segments = 5
	var glint_mat := StandardMaterial3D.new()
	glint_mat.albedo_color = Color(1.0, 0.94, 0.60, 0.68)
	glint_mat.emission_enabled = true
	glint_mat.emission = Color(1.0, 0.90, 0.45)
	glint_mat.emission_energy_multiplier = 1.4
	glint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for idx in range(GameState.drift_bottles.size()):
		var bt: Dictionary = GameState.drift_bottles[idx]
		if bool(bt.get("picked", false)):
			continue
		var px := float(bt["pos_x"])
		var pz := float(bt["pos_z"])
		var root := Node3D.new()
		root.position = Vector3(px, WATER_Y + 0.06, pz)
		_world_events_root.add_child(root)

		var tilt := Node3D.new()
		tilt.rotation = Vector3(0.45, float(idx) * 1.4 + 0.6, 0.28)
		root.add_child(tilt)
		var bb := MeshInstance3D.new(); bb.mesh = bot_body; bb.material_override = glass_mat; bb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tilt.add_child(bb)
		var pp := MeshInstance3D.new(); pp.mesh = paper_m; pp.material_override = paper_mat; pp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tilt.add_child(pp)
		var bn := MeshInstance3D.new(); bn.mesh = bot_neck; bn.position = Vector3(0, 0.19, 0); bn.material_override = glass_mat; bn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tilt.add_child(bn)
		var bc := MeshInstance3D.new(); bc.mesh = bot_cork; bc.position = Vector3(0, 0.27, 0); bc.material_override = cork_mat; bc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tilt.add_child(bc)

		var gl := MeshInstance3D.new(); gl.mesh = glint_m; gl.position = Vector3(0, -0.02, 0); gl.material_override = glint_mat; gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gl)

		bottle_nodes.append({"idx": idx, "node": root, "tilt": tilt, "glint": gl, "pos": root.position})

func play_villager_gift_reaction(npc_id: String, loved: bool) -> void:
	for nd in npcs:
		if String(nd["id"]) == npc_id:
			var nn: Node3D = nd["node"]
			_set_override_props("harvest_basket")
			_trigger_action("give_gift", 1.25, nn.position)
			nd["cheer"] = 2.2
			_spawn_vfx_burst("heart", nn.position + Vector3(0, 1.50, 0), 9 if loved else 5)
			if loved:
				_spawn_vfx_burst("sparkle", nn.position + Vector3(0, 1.35, 0), 14)
			break

# ==========================================================
# PLAYABLE ARTICULATED 3D PROTAGONIST + SILKY DAMPED 360° CAMERA
# ==========================================================
func _build_player_and_camera() -> void:
	player_root = Node3D.new()
	player_root.position = Vector3(-1.4, 0.0, 2.2)
	add_child(player_root)
	_add_contact_shadow(player_root, 0.52, 0.52, 0.46)

	hero_model = _spawn_glb("hero.glb", Vector3.ZERO, 0.0, 1.12, player_root)
	hero_torso = hero_model.find_child("TorsoPivot", true, false) as Node3D
	hero_head  = hero_model.find_child("HeadPivot", true, false) as Node3D
	hero_arm_l = hero_model.find_child("ArmLPivot", true, false) as Node3D
	hero_arm_r = hero_model.find_child("ArmRPivot", true, false) as Node3D
	hero_leg_l = hero_model.find_child("LegLPivot", true, false) as Node3D
	hero_leg_r = hero_model.find_child("LegRPivot", true, false) as Node3D

	# Held 3D tools & props attached cleanly to both hands!
	held_tool_node = Node3D.new()
	held_tool_node.position = Vector3(0.03, -0.28, 0.04)
	if hero_arm_r:
		hero_arm_r.add_child(held_tool_node)
	else:
		hero_model.add_child(held_tool_node)

	held_prop_l_node = Node3D.new()
	held_prop_l_node.position = Vector3(-0.03, -0.28, 0.04)
	if hero_arm_l:
		hero_arm_l.add_child(held_prop_l_node)
	else:
		hero_model.add_child(held_prop_l_node)

	_refresh_held_tool_mesh()

	# Smooth Damped 360° Orbit Camera Pivot!
	cam_pivot = Node3D.new()
	cam_pivot.position = player_root.position + Vector3(0.0, 2.05, -1.0)
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 40.5
	camera.near = 0.15
	camera.far = 230.0
	cam_pivot.add_child(camera)
	camera.make_current()
	_sync_camera_transform(1.0)

func _set_override_props(right_prop: String, left_prop: String = "") -> void:
	if _override_prop == right_prop and _override_prop_l == left_prop:
		return
	_override_prop = right_prop
	_override_prop_l = left_prop
	_refresh_held_tool_mesh()

func _refresh_held_tool_mesh() -> void:
	if not held_tool_node:
		return
	for c in held_tool_node.get_children():
		c.queue_free()
	rod_tip_marker = null
	if held_prop_l_node:
		for c in held_prop_l_node.get_children():
			c.queue_free()

	# Left-hand prop (cloth seed pouch or mini porcelain saucer)
	if _override_prop_l == "seed_pouch" and held_prop_l_node:
		var pm := SphereMesh.new(); pm.radius = 0.09; pm.height = 0.20
		var pmi := MeshInstance3D.new(); pmi.mesh = pm; pmi.position = Vector3(0.0, -0.02, 0.08)
		pmi.scale = Vector3(1.0, 1.12, 0.85)
		var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.84, 0.72, 0.50); pmat.roughness = 0.90
		pmi.material_override = pmat; held_prop_l_node.add_child(pmi)
		var neck := CylinderMesh.new(); neck.top_radius = 0.05; neck.bottom_radius = 0.04; neck.height = 0.04
		var nmi := MeshInstance3D.new(); nmi.mesh = neck; nmi.position = Vector3(0.0, 0.08, 0.08)
		var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.82, 0.28, 0.22); rmat.roughness = 0.7
		nmi.material_override = rmat; held_prop_l_node.add_child(nmi)

	# Determine active right-hand prop (override props work while seated or fishing from boat too!)
	var prop_id := _override_prop
	if prop_id == "":
		if ride_mode != RideMode.ON_FOOT:
			return
		var tid := GameState.active_tool
		if tid == GameState.ToolType.HOE:
			prop_id = "hoe"
		elif tid == GameState.ToolType.WATERING_CAN:
			prop_id = "watering_can"
		elif tid == GameState.ToolType.FISHING_ROD:
			prop_id = "fishing_rod"
		else:
			return

	if prop_id == "hoe":
		var hm := CylinderMesh.new(); hm.top_radius = 0.018; hm.bottom_radius = 0.018; hm.height = 0.96
		var h := MeshInstance3D.new(); h.mesh = hm; h.position = Vector3(0, 0, 0.35); h.rotation.x = PI * 0.45
		h.material_override = mat_lib.mats["mat_wood"]; held_tool_node.add_child(h)
		var bm := BoxMesh.new(); bm.size = Vector3(0.18, 0.03, 0.24)
		var b := MeshInstance3D.new(); b.mesh = bm; b.position = Vector3(0, -0.08, 0.78)
		var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.28, 0.30, 0.34); bmat.metallic = 0.65; bmat.roughness = 0.42
		b.material_override = bmat; held_tool_node.add_child(b)
	elif prop_id == "watering_can":
		var cm := CylinderMesh.new(); cm.top_radius = 0.11; cm.bottom_radius = 0.13; cm.height = 0.22
		var c := MeshInstance3D.new(); c.mesh = cm; c.position = Vector3(0, -0.05, 0.18)
		var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.18, 0.56, 0.82); cmat.roughness = 0.36
		c.material_override = cmat; held_tool_node.add_child(c)
		var sp := CylinderMesh.new(); sp.top_radius = 0.020; sp.bottom_radius = 0.035; sp.height = 0.24
		var s := MeshInstance3D.new(); s.mesh = sp; s.position = Vector3(0, 0.0, 0.36); s.rotation.x = PI * 0.35
		s.material_override = cmat; held_tool_node.add_child(s)
		var rose := CylinderMesh.new(); rose.top_radius = 0.044; rose.bottom_radius = 0.024; rose.height = 0.045
		var rs := MeshInstance3D.new(); rs.mesh = rose; rs.position = Vector3(0, 0.06, 0.47); rs.rotation.x = PI * 0.35
		var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.88, 0.72, 0.30); rmat.metallic = 0.6; rmat.roughness = 0.32
		rs.material_override = rmat; held_tool_node.add_child(rs)
	elif prop_id == "fishing_rod":
		# Shaft oriented along local (0, -0.368, 0.930) so at arm pitch -1.05 it arches forward & upward over the pond!
		var rm := CylinderMesh.new(); rm.top_radius = 0.008; rm.bottom_radius = 0.020; rm.height = 2.05
		var r := MeshInstance3D.new(); r.mesh = rm; r.position = Vector3(0.0, -0.35, 0.93); r.rotation.x = PI * 0.62
		r.material_override = mat_lib.mats["mat_bamboo_pole"]; held_tool_node.add_child(r)
		rod_tip_marker = Node3D.new()
		rod_tip_marker.position = Vector3(0.0, -0.73, 1.88)
		held_tool_node.add_child(rod_tip_marker)
	elif prop_id == "seed_scoop":
		var hnd := CylinderMesh.new(); hnd.top_radius = 0.014; hnd.bottom_radius = 0.014; hnd.height = 0.20
		var hm := MeshInstance3D.new(); hm.mesh = hnd; hm.position = Vector3(0, -0.02, 0.08); hm.rotation.x = PI * 0.48
		hm.material_override = mat_lib.mats["mat_wood"]; held_tool_node.add_child(hm)
		var bowl := SphereMesh.new(); bowl.radius = 0.075; bowl.height = 0.12
		var bm := MeshInstance3D.new(); bm.mesh = bowl; bm.position = Vector3(0, -0.02, 0.20); bm.scale = Vector3(1.1, 0.65, 1.3)
		bm.material_override = mat_lib.mats["mat_bamboo"]; held_tool_node.add_child(bm)
		var gr := SphereMesh.new(); gr.radius = 0.058; gr.height = 0.06
		var gm := MeshInstance3D.new(); gm.mesh = gr; gm.position = Vector3(0, 0.01, 0.20)
		var gmat := StandardMaterial3D.new(); gmat.albedo_color = Color(0.95, 0.80, 0.28); gmat.roughness = 0.65
		gm.material_override = gmat; held_tool_node.add_child(gm)
	elif prop_id == "spatula":
		var sh := CylinderMesh.new(); sh.top_radius = 0.012; sh.bottom_radius = 0.014; sh.height = 0.44
		var sm := MeshInstance3D.new(); sm.mesh = sh; sm.position = Vector3(0, 0.02, 0.22); sm.rotation.x = PI * 0.48
		var imat := StandardMaterial3D.new(); imat.albedo_color = Color(0.24, 0.24, 0.26); imat.metallic = 0.68; imat.roughness = 0.40
		sm.material_override = imat; held_tool_node.add_child(sm)
		var grip := CylinderMesh.new(); grip.top_radius = 0.020; grip.bottom_radius = 0.020; grip.height = 0.14
		var gm := MeshInstance3D.new(); gm.mesh = grip; gm.position = Vector3(0, 0.01, 0.05); gm.rotation.x = PI * 0.48
		gm.material_override = mat_lib.mats["mat_wood"]; held_tool_node.add_child(gm)
		var blade := BoxMesh.new(); blade.size = Vector3(0.11, 0.014, 0.14)
		var bl := MeshInstance3D.new(); bl.mesh = blade; bl.position = Vector3(0, 0.02, 0.47); bl.rotation.x = -0.22
		bl.material_override = imat; held_tool_node.add_child(bl)
	elif prop_id == "watermelon":
		# Crisp 3D triangular watermelon wedge (emerald rind + white pith + ruby flesh + black seeds!)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var w_half := 0.095; var h_tip := 0.145; var th := 0.024
		var v0 := Vector3(-w_half, 0.0,  th); var v1 := Vector3(w_half, 0.0,  th); var v2 := Vector3(0.0, h_tip,  th * 0.45)
		var b0 := Vector3(-w_half, 0.0, -th); var b1 := Vector3(w_half, 0.0, -th); var b2 := Vector3(0.0, h_tip, -th * 0.45)
		st.add_vertex(v0); st.add_vertex(v1); st.add_vertex(v2)
		st.add_vertex(b1); st.add_vertex(b0); st.add_vertex(b2)
		st.add_vertex(v0); st.add_vertex(v2); st.add_vertex(b2); st.add_vertex(v0); st.add_vertex(b2); st.add_vertex(b0)
		st.add_vertex(v2); st.add_vertex(v1); st.add_vertex(b1); st.add_vertex(v2); st.add_vertex(b1); st.add_vertex(b2)
		st.add_vertex(v0); st.add_vertex(b0); st.add_vertex(b1); st.add_vertex(v0); st.add_vertex(b1); st.add_vertex(v1)
		st.generate_normals()
		var wroot := Node3D.new(); wroot.position = Vector3(0.0, 0.02, 0.11); wroot.rotation = Vector3(-0.25, 0.35, 0.15)
		held_tool_node.add_child(wroot)
		var fmi := MeshInstance3D.new(); fmi.mesh = st.commit()
		var fmat := StandardMaterial3D.new(); fmat.albedo_color = Color(0.92, 0.24, 0.22); fmat.roughness = 0.28
		fmi.material_override = fmat; wroot.add_child(fmi)
		var rind := BoxMesh.new(); rind.size = Vector3(0.205, 0.026, 0.056)
		var rmi := MeshInstance3D.new(); rmi.mesh = rind; rmi.position = Vector3(0, -0.012, 0)
		var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.18, 0.48, 0.20); rmat.roughness = 0.45
		rmi.material_override = rmat; wroot.add_child(rmi)
		var pith := BoxMesh.new(); pith.size = Vector3(0.195, 0.014, 0.052)
		var pmi := MeshInstance3D.new(); pmi.mesh = pith; pmi.position = Vector3(0, 0.004, 0)
		var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.92, 0.94, 0.84); pmat.roughness = 0.55
		pmi.material_override = pmat; wroot.add_child(pmi)
		var sm := SphereMesh.new(); sm.radius = 0.009; sm.height = 0.018
		var smat := StandardMaterial3D.new(); smat.albedo_color = Color(0.12, 0.09, 0.08)
		for sx in [-0.036, 0.0, 0.036]:
			var sd := MeshInstance3D.new(); sd.mesh = sm; sd.position = Vector3(sx, 0.055 + (0.025 if sx == 0.0 else 0.0), 0.022)
			sd.material_override = smat; wroot.add_child(sd)
	elif prop_id == "tea_bowl":
		# Counter-rotate +1.05 rad around X so the blue-and-white porcelain cup stays upright with amber tea on top!
		var croot := Node3D.new(); croot.position = Vector3(0.0, -0.02, 0.10); croot.rotation.x = 1.05
		held_tool_node.add_child(croot)
		var cup := CylinderMesh.new(); cup.top_radius = 0.072; cup.bottom_radius = 0.046; cup.height = 0.088
		var cmi := MeshInstance3D.new(); cmi.mesh = cup; cmi.position = Vector3(0.0, 0.044, 0.0)
		var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.95, 0.96, 0.94); pmat.roughness = 0.20
		cmi.material_override = pmat; croot.add_child(cmi)
		var rim := CylinderMesh.new(); rim.top_radius = 0.074; rim.bottom_radius = 0.072; rim.height = 0.016
		var rmi := MeshInstance3D.new(); rmi.mesh = rim; rmi.position = Vector3(0.0, 0.078, 0.0)
		var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.20, 0.42, 0.72); bmat.roughness = 0.24
		rmi.material_override = bmat; croot.add_child(rmi)
		var tea := CylinderMesh.new(); tea.top_radius = 0.064; tea.bottom_radius = 0.064; tea.height = 0.010
		var tmi := MeshInstance3D.new(); tmi.mesh = tea; tmi.position = Vector3(0.0, 0.082, 0.0)
		var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color(0.76, 0.46, 0.14); tmat.roughness = 0.10
		tmi.material_override = tmat; croot.add_child(tmi)
	elif prop_id == "harvest_basket":
		var bk := CylinderMesh.new(); bk.top_radius = 0.14; bk.bottom_radius = 0.10; bk.height = 0.14
		var bmi := MeshInstance3D.new(); bmi.mesh = bk; bmi.position = Vector3(-0.08, -0.04, 0.16)
		bmi.material_override = mat_lib.mats["mat_bamboo"]; held_tool_node.add_child(bmi)
		var veg := SphereMesh.new(); veg.radius = 0.115; veg.height = 0.10
		var vmi := MeshInstance3D.new(); vmi.mesh = veg; vmi.position = Vector3(-0.08, 0.04, 0.16)
		var vmat := StandardMaterial3D.new(); vmat.albedo_color = Color(0.32, 0.66, 0.26); vmat.roughness = 0.72
		vmi.material_override = vmat; held_tool_node.add_child(vmi)
	elif prop_id == "dried_fish":
		var fbody := SphereMesh.new(); fbody.radius = 0.055; fbody.height = 0.18
		var fmi := MeshInstance3D.new(); fmi.mesh = fbody; fmi.position = Vector3(0.0, 0.0, 0.14)
		fmi.rotation.x = PI * 0.5; fmi.scale = Vector3(0.75, 1.0, 0.32)
		var fmat := StandardMaterial3D.new(); fmat.albedo_color = Color(0.88, 0.68, 0.38); fmat.roughness = 0.48
		fmi.material_override = fmat; held_tool_node.add_child(fmi)
		var tail := BoxMesh.new(); tail.size = Vector3(0.07, 0.018, 0.06)
		var tmi := MeshInstance3D.new(); tmi.mesh = tail; tmi.position = Vector3(0.0, 0.0, 0.25)
		tmi.material_override = fmat; held_tool_node.add_child(tmi)

func _build_ambient_particles() -> void:
	wake_root = Node3D.new()
	add_child(wake_root)
	vfx_root = Node3D.new()
	add_child(vfx_root)

	# Live 3D Red-and-White Fishing Bobber (浮漂) + Taut Fishing Line + Leaping Caught Fish!
	fishing_bobber = Node3D.new()
	fishing_bobber.visible = false
	add_child(fishing_bobber)
	var b_top := SphereMesh.new(); b_top.radius = 0.068; b_top.height = 0.11
	var b_tmi := MeshInstance3D.new(); b_tmi.mesh = b_top; b_tmi.position = Vector3(0, 0.04, 0)
	var b_rmat := StandardMaterial3D.new(); b_rmat.albedo_color = Color(0.92, 0.22, 0.18); b_rmat.roughness = 0.22
	b_rmat.emission_enabled = true; b_rmat.emission = Color(0.95, 0.30, 0.22); b_rmat.emission_energy_multiplier = 0.25
	b_tmi.material_override = b_rmat; fishing_bobber.add_child(b_tmi)
	var b_bot := SphereMesh.new(); b_bot.radius = 0.066; b_bot.height = 0.10
	var b_bmi := MeshInstance3D.new(); b_bmi.mesh = b_bot; b_bmi.position = Vector3(0, -0.02, 0)
	var b_wmat := StandardMaterial3D.new(); b_wmat.albedo_color = Color(0.98, 0.96, 0.90); b_wmat.roughness = 0.25
	b_bmi.material_override = b_wmat; fishing_bobber.add_child(b_bmi)
	var b_ant := CylinderMesh.new(); b_ant.top_radius = 0.008; b_ant.bottom_radius = 0.012; b_ant.height = 0.20
	var b_ami := MeshInstance3D.new(); b_ami.mesh = b_ant; b_ami.position = Vector3(0, 0.15, 0)
	var b_ymat := StandardMaterial3D.new(); b_ymat.albedo_color = Color(0.98, 0.84, 0.24); b_ymat.emission_enabled = true
	b_ymat.emission = Color(0.98, 0.84, 0.24); b_ymat.emission_energy_multiplier = 0.45
	b_ami.material_override = b_ymat; fishing_bobber.add_child(b_ami)

	var line_cyl := CylinderMesh.new(); line_cyl.top_radius = 0.006; line_cyl.bottom_radius = 0.006; line_cyl.height = 1.0; line_cyl.radial_segments = 5
	fishing_line_mi = MeshInstance3D.new()
	fishing_line_mi.mesh = line_cyl
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.96, 0.97, 0.92, 0.88)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fishing_line_mi.material_override = lmat
	fishing_line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fishing_line_mi.visible = false
	add_child(fishing_line_mi)

	_leaping_fish = _spawn_glb("decor_koi.glb", Vector3(0, -10, 0), 0.0, 1.35)
	_leaping_fish.visible = false

	# Soft Glowing Tap-to-Walk Target Ripple Ring on the ground
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.44
	tap_marker = MeshInstance3D.new()
	tap_marker.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(1.0, 0.96, 0.62, 0.88)
	tmat.emission_enabled = true
	tmat.emission = Color(1.0, 0.92, 0.48)
	tmat.emission_energy_multiplier = 1.6
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tap_marker.material_override = tmat
	tap_marker.visible = false
	add_child(tap_marker)

	# 16 Delicate Sunlit Lemon-Gold & Apricot Summer Butterflies fluttering over flowers & lotus pond!
	var wing_m := QuadMesh.new(); wing_m.size = Vector2(0.055, 0.072)
	var bf_colors := [Color(1.0, 0.86, 0.30), Color(0.98, 0.72, 0.36), Color(1.0, 0.94, 0.62)]
	for bi in range(16):
		var b_root := Node3D.new()
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = bf_colors[bi % bf_colors.size()]
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		bmat.emission_enabled = true
		bmat.emission = bf_colors[bi % bf_colors.size()]
		bmat.emission_energy_multiplier = 0.14
		var wl := MeshInstance3D.new(); wl.mesh = wing_m; wl.position = Vector3(-0.028, 0, 0); wl.material_override = bmat
		var wr := MeshInstance3D.new(); wr.mesh = wing_m; wr.position = Vector3( 0.028, 0, 0); wr.material_override = bmat
		b_root.add_child(wl)
		b_root.add_child(wr)
		var base_p := Vector3(randf_range(-9.5, 9.5), randf_range(0.50, 1.55), randf_range(-2.5, 13.0))
		b_root.position = base_p
		add_child(b_root)
		butterflies.append({
			"node": b_root, "wl": wl, "wr": wr,
			"base": base_p, "phase": randf() * TAU, "spd": randf_range(0.6, 1.25), "rad": randf_range(0.9, 2.4)
		})

	# 40 Delicate Glowing 3D Night Fireflies!
	var fm := SphereMesh.new(); fm.radius = 0.044; fm.height = 0.088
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
# BUTTERY DAMPED CAMERA ORBIT, ZOOM & PREVIEW HOOKS
# ==========================================================
func orbit_camera(delta_yaw: float, delta_pitch: float) -> void:
	cam_yaw_target -= delta_yaw
	cam_pitch_target = clampf(cam_pitch_target - delta_pitch, -0.95, -0.10)

func adjust_zoom(delta_dist: float) -> void:
	cam_dist_target = clampf(cam_dist_target + delta_dist, 5.2, 24.0)

func cycle_zoom() -> void:
	if cam_dist_target > 17.8:
		cam_dist_target = 7.4
		cam_pitch_target = -0.18
		GameState.toast_requested.emit("特写视角 · 贴近角色、小白与菜畦")
	elif cam_dist_target < 10.5:
		cam_dist_target = 15.6
		cam_pitch_target = -0.20
		GameState.toast_requested.emit("暖阳手绘庭院视角 · 蓝天白云与农舍荷塘尽收眼底")
	else:
		cam_dist_target = 21.0
		cam_pitch_target = -0.44
		GameState.toast_requested.emit("航拍全景 · 饱览江南梯田、石拱桥与荷塘")

var _preview_look_override: Vector3 = Vector3.ZERO

func _apply_preview_camera_if_requested() -> void:
	var mode := OS.get_environment("PREVIEW_CAM")
	if mode == "closeup":
		player_root.position = Vector3(0.55, 0.0, 5.25)
		hero_model.rotation.y = 0.55
		_preview_look_override = Vector3(0.35, 0.82, 4.95)
		cam_yaw = 0.55; cam_yaw_target = 0.55
		cam_pitch = -0.24; cam_pitch_target = -0.24
		cam_dist = 4.65; cam_dist_target = 4.65
	elif mode == "table_food":
		player_root.position = Vector3(-2.6, 0.0, 3.6)
		hero_model.rotation.y = 1.2
		_preview_look_override = STONE_TABLE_POS + Vector3(0.0, 0.92, 0.0)
		cam_yaw = 0.18; cam_yaw_target = 0.18
		cam_pitch = -0.58; cam_pitch_target = -0.58
		cam_dist = 2.65; cam_dist_target = 2.65
	elif mode == "garden_crops":
		player_root.position = Vector3(-2.6, 0.0, 6.4)
		hero_model.rotation.y = -1.35
		_preview_look_override = Vector3(-6.4, 0.68, 6.2)
		cam_yaw = 0.42; cam_yaw_target = 0.42
		cam_pitch = -0.34; cam_pitch_target = -0.34
		cam_dist = 6.2; cam_dist_target = 6.2
	elif mode == "pond":
		player_root.position = Vector3(5.6, 0.0, 0.6)
		hero_model.rotation.y = 1.3
		cam_yaw = -1.15; cam_yaw_target = -1.15
		cam_pitch = -0.24; cam_pitch_target = -0.24
		cam_dist = 10.5; cam_dist_target = 10.5
	elif mode == "road":
		player_root.position = Vector3(-11.5, 0.0, -5.0)
		cam_yaw = 0.65; cam_yaw_target = 0.65
		cam_pitch = -0.26; cam_pitch_target = -0.26
		cam_dist = 14.5; cam_dist_target = 14.5
	elif mode == "overview":
		player_root.position = Vector3(-0.8, 0.0, 2.2)
		cam_yaw = -0.28; cam_yaw_target = -0.28
		cam_pitch = -0.34; cam_pitch_target = -0.34
		cam_dist = 17.5; cam_dist_target = 17.5

	var pact := OS.get_environment("PREVIEW_ACTION")
	if pact != "":
		if pact == "pet_cat":
			cat_node.position = player_root.position + Vector3(0.46, 0.0, 0.62)
			cat_happy = 2.8
			_trigger_action("pet_cat", 2.4, cat_node.position)
			_spawn_vfx_burst("heart", cat_node.position + Vector3(0, 0.55, 0), 6)
		elif pact == "water":
			GameState.active_tool = GameState.ToolType.WATERING_CAN
			_refresh_held_tool_mesh()
			_trigger_action("water", 2.4, player_root.position + Vector3(0.6, 0.0, 0.7))
			_spawn_vfx_burst("water", player_root.position + Vector3(0.45, 0.55, 0.55), 10)
		elif pact == "swing_sit":
			if decor_nodes.has("wooden_swing"):
				decor_nodes["wooden_swing"].visible = true
			_sit_on_swing()
			_swing_angle = 0.34
			_swing_vel = 0.6
			if decor_swing_pivot:
				decor_swing_pivot.rotation.x = _swing_angle
			_preview_look_override = SWING_POS + Vector3(0.0, 1.15, 0.28)
			cam_yaw = 0.24; cam_yaw_target = 0.24
			cam_pitch = -0.18; cam_pitch_target = -0.18
			cam_dist = 4.4; cam_dist_target = 4.4
			_spawn_vfx_burst("leaf", SWING_POS + Vector3(0, 1.45, 0), 8)
		elif pact == "bench_sit":
			_sit_on_bench()
			_preview_look_override = BENCH_POS + Vector3(0.25, 0.95, 0.0)
			cam_yaw = 1.05; cam_yaw_target = 1.05
			cam_pitch = -0.20; cam_pitch_target = -0.20
			cam_dist = 4.6; cam_dist_target = 4.6
		elif pact == "table_eat":
			player_root.position = STONE_TABLE_POS + Vector3(0.4, 0.0, 1.8)
			_sit_at_table()
			_preview_look_override = STONE_TABLE_POS + Vector3(0.25, 0.88, 0.35)
			cam_yaw = -1.25; cam_yaw_target = -1.25
			cam_pitch = -0.26; cam_pitch_target = -0.26
			cam_dist = 4.4; cam_dist_target = 4.4
		elif pact == "fishing_live":
			player_root.position = DOCK_POS + Vector3(0.45, 0.02, -0.10)
			_begin_fishing_3d(false)
			action_timer = 0.0
			on_fishing_live_update("reel", true, "")
			_preview_look_override = DOCK_POS + Vector3(2.25, 0.45, -0.75)
			cam_yaw = 0.22; cam_yaw_target = 0.22
			cam_pitch = -0.22; cam_pitch_target = -0.22
			cam_dist = 6.1; cam_dist_target = 6.1
		elif pact == "feed_chickens":
			player_root.position = Vector3(-1.4, 0.0, 1.6)
			for ci in range(chickens.size()):
				var ang := float(ci) * 1.4 + 0.3
				var cn: Node3D = chickens[ci]["node"]
				cn.position = Vector3(-0.6 + cos(ang) * 0.95, 0.0, 2.5 + sin(ang) * 0.85)
			_interact_chicken(Vector3(-0.6, 0.0, 2.5))
			_preview_look_override = Vector3(-0.9, 0.65, 2.15)
			cam_yaw = 0.45; cam_yaw_target = 0.45
			cam_pitch = -0.28; cam_pitch_target = -0.28
			cam_dist = 4.7; cam_dist_target = 4.7
		elif pact == "cook_live":
			player_root.position = Vector3(2.12, get_terrain_height(2.12, -5.58), -5.58)
			on_cooking_live_update("start", "garlic_crayfish")
			on_cooking_live_update("toss_hit", "garlic_crayfish")
			_preview_look_override = Vector3(2.58, 1.28, -5.75)
			cam_yaw = -0.45; cam_yaw_target = -0.45
			cam_pitch = -0.18; cam_pitch_target = -0.18
			cam_dist = 3.8; cam_dist_target = 3.8
	_sync_camera_transform(1.0)

func _sync_camera_transform(alpha: float) -> void:
	# Smooth silky damping on yaw, pitch & zoom distance (zero jerky mobile swipe!)
	cam_yaw = lerpf(cam_yaw, cam_yaw_target, alpha)
	cam_pitch = lerpf(cam_pitch, cam_pitch_target, alpha)
	cam_dist = lerpf(cam_dist, cam_dist_target, alpha)
	var look_lift := 1.95 if ride_mode == RideMode.ON_FOOT else (1.35 if ride_mode >= RideMode.SWING else 1.55)
	var target_pt := _preview_look_override if _preview_look_override != Vector3.ZERO else (player_root.position + Vector3(0.0, look_lift, -0.65 if ride_mode == RideMode.ON_FOOT else 0.0))
	cam_pivot.position = cam_pivot.position.lerp(target_pt, alpha)
	var cos_p := cos(cam_pitch)
	var offset := Vector3(
		sin(cam_yaw) * cos_p * cam_dist,
		-sin(cam_pitch) * cam_dist,
		cos(cam_yaw) * cos_p * cam_dist
	)
	var desired := cam_pivot.position + offset
	var ground_y := get_terrain_height(desired.x, desired.z) + 0.72
	if desired.y < ground_y:
		desired.y = ground_y
	camera.global_position = desired
	camera.look_at(cam_pivot.position, Vector3.UP)

# ==========================================================
# DYNAMIC 3D GOURMET TABLE DISHES, EXPRESSIVE ACTIONS & 3D VFX
# ==========================================================
func refresh_table_dishes() -> void:
	if not table_dish_root:
		return
	for c in table_dish_root.get_children():
		c.queue_free()
	var slots: Array[Dictionary] = [
		{"pos": Vector3(-0.28, 0.0,  0.30), "rot": 0.25, "sc": 1.06},
		{"pos": Vector3( 0.28, 0.0,  0.32), "rot": -0.40, "sc": 1.06},
		{"pos": Vector3(-0.25, 0.0, -0.44), "rot": 1.25, "sc": 1.04}
	]
	var dishes: Array = GameState.table_dishes
	var pdish := OS.get_environment("PREVIEW_DISHES")
	if pdish != "":
		dishes = Array(pdish.split(",", false))
	for i in range(mini(dishes.size(), slots.size())):
		var did := String(dishes[i])
		var scn: PackedScene = dish_scenes.get(did, dish_scenes.get("chilled_watermelon", null))
		if scn == null:
			continue
		var inst := scn.instantiate() as Node3D
		var sl: Dictionary = slots[i]
		inst.position = sl["pos"]
		inst.rotation.y = float(sl["rot"])
		var s := float(sl["sc"])
		inst.scale = Vector3(s, s, s)
		mat_lib.apply_materials_to_glb(inst, true, false)
		table_dish_root.add_child(inst)

func _trigger_action(kind: String, dur: float, target_pos: Vector3 = Vector3.ZERO) -> void:
	action_kind = kind
	action_dur = dur
	action_timer = dur
	action_pos = target_pos if target_pos != Vector3.ZERO else (player_root.position + Vector3(0, 0.5, 0))
	_action_vfx_acc = 0.0
	_idle_time = 0.0
	if target_pos != Vector3.ZERO and ride_mode == RideMode.ON_FOOT:
		var d := target_pos - player_root.position
		d.y = 0.0
		if d.length() > 0.08:
			hero_model.rotation.y = atan2(d.x, d.z)

func _make_heart_mesh(rad: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	var segs := 18
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		var x := 16.0 * pow(sin(a), 3.0) / 16.0 * rad
		var y := (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 16.0 * rad
		pts.append(Vector2(x, y))
	var th := rad * 0.34
	var cf := Vector3(0.0, 0.0,  th)
	var cb := Vector3(0.0, 0.0, -th)
	for i in range(segs):
		var p0 := pts[i]
		var p1 := pts[(i + 1) % segs]
		var vf0 := Vector3(p0.x, p0.y,  th * 0.45)
		var vf1 := Vector3(p1.x, p1.y,  th * 0.45)
		var vb0 := Vector3(p0.x, p0.y, -th * 0.45)
		var vb1 := Vector3(p1.x, p1.y, -th * 0.45)
		st.add_vertex(cf); st.add_vertex(vf1); st.add_vertex(vf0)
		st.add_vertex(cb); st.add_vertex(vb0); st.add_vertex(vb1)
		st.add_vertex(vf0); st.add_vertex(vf1); st.add_vertex(vb1)
		st.add_vertex(vf0); st.add_vertex(vb1); st.add_vertex(vb0)
	st.generate_normals()
	return st.commit()

func _spawn_vfx_burst(kind: String, pos: Vector3, count: int = 8) -> void:
	if not vfx_root or vfx_particles.size() >= 96:
		return
	var col := Color(1.0, 0.92, 0.44, 0.92)
	var rad := 0.05
	var up_spd := 2.4
	var spread := 1.4
	var grav := 5.8
	var life := 0.72
	var emit_s := 1.2
	if kind == "water":
		col = Color(0.46, 0.84, 1.0, 0.88); rad = 0.042; up_spd = 2.0; spread = 1.1; grav = 7.4; life = 0.62; emit_s = 0.3
	elif kind == "soil":
		col = Color(0.46, 0.30, 0.18, 0.95); rad = 0.055; up_spd = 2.8; spread = 1.6; grav = 9.2; life = 0.64; emit_s = 0.0
	elif kind == "heart":
		col = Color(1.0, 0.30, 0.46, 0.96); rad = 0.115; up_spd = 1.15; spread = 0.55; grav = -0.35; life = 1.35; emit_s = 0.85
	elif kind == "dust":
		col = Color(0.86, 0.80, 0.66, 0.55); rad = 0.075; up_spd = 0.7; spread = 0.5; grav = -0.3; life = 0.52; emit_s = 0.0
	elif kind == "seed":
		col = Color(0.96, 0.86, 0.40, 0.95); rad = 0.036; up_spd = 2.1; spread = 1.2; grav = 7.2; life = 0.58; emit_s = 0.6
	elif kind == "leaf":
		col = Color(0.56, 0.92, 0.42, 0.95); rad = 0.056; up_spd = 2.6; spread = 1.5; grav = 3.2; life = 0.92; emit_s = 0.9
	elif kind == "ember":
		col = Color(1.0, 0.58, 0.14, 0.96); rad = 0.038; up_spd = 2.6; spread = 1.0; grav = 2.2; life = 0.68; emit_s = 2.2
	elif kind == "note":
		col = Color(0.98, 0.92, 0.54, 0.94); rad = 0.068; up_spd = 1.4; spread = 0.9; grav = -0.4; life = 1.05; emit_s = 1.4

	var pmesh: Mesh
	if kind == "heart":
		pmesh = _make_heart_mesh(rad)
	else:
		var sm := SphereMesh.new()
		sm.radius = rad; sm.height = rad * 2.0
		sm.radial_segments = 8; sm.rings = 5
		pmesh = sm
	for _i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = pmesh
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if kind == "heart":
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		elif emit_s > 0.0:
			m.emission_enabled = true
			m.emission = Color(col.r, col.g, col.b)
			m.emission_energy_multiplier = emit_s
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(randf_range(-0.18, 0.18), randf_range(0.0, 0.16), randf_range(-0.18, 0.18))
		vfx_root.add_child(mi)
		var ang := randf() * TAU
		var spd := randf_range(0.35, 1.0) * spread
		vfx_particles.append({
			"node": mi, "mat": m,
			"vel": Vector3(cos(ang) * spd, randf_range(0.65, 1.25) * up_spd, sin(ang) * spd),
			"grav": grav, "age": 0.0, "life": life * randf_range(0.85, 1.15), "kind": kind
		})

# ==========================================================
# LIVE 3D MINIGAME & DIALOGUE & SLEEP CALLBACKS (FROM HUD3D / ACTIONMINIGAMES)
# ==========================================================
func _begin_fishing_3d(from_boat: bool) -> void:
	fishing_active = true
	fishing_phase = "cast"
	fishing_reeling = false
	_fish_splash_acc = 0.0
	_set_override_props("fishing_rod")
	var fwd := Vector3(sin(player_root.rotation.y), 0.0, cos(player_root.rotation.y)) if from_boat else Vector3(1.0, 0.0, 0.0)
	if not from_boat:
		_fish_bobber_base = DOCK_POS + Vector3(3.85, WATER_Y, -1.55)
		var df := _fish_bobber_base - player_root.position
		hero_model.rotation.y = atan2(df.x, df.z)
	else:
		_fish_bobber_base = player_root.position + fwd * 3.2
		_fish_bobber_base.y = WATER_Y
	if fishing_bobber:
		fishing_bobber.position = _fish_bobber_base
		fishing_bobber.visible = true
	if fishing_line_mi:
		fishing_line_mi.visible = true
	_trigger_action("fish", 0.90, _fish_bobber_base)
	_spawn_wake_ring(_fish_bobber_base)
	_spawn_vfx_burst("water", _fish_bobber_base + Vector3(0, 0.15, 0), 8)
	SoundSynth.play_splash()

func on_fishing_live_update(phase: String, reeling: bool, fish_id: String) -> void:
	if phase == "end":
		fishing_active = false
		fishing_reeling = false
		if fishing_bobber:
			fishing_bobber.visible = false
		if fishing_line_mi:
			fishing_line_mi.visible = false
		_set_override_props("")
		return
	if phase == "catch":
		fishing_active = false
		fishing_reeling = false
		if fishing_bobber:
			fishing_bobber.visible = false
		if fishing_line_mi:
			fishing_line_mi.visible = false
		_set_override_props("")
		# Launch a gleaming 3D caught fish in a bright arc out of the pond splash!
		_spawn_wake_ring(_fish_bobber_base)
		_spawn_vfx_burst("water", _fish_bobber_base + Vector3(0, 0.15, 0), 14)
		_spawn_vfx_burst("sparkle", player_root.position + Vector3(0, 1.35, 0), 14)
		if _leaping_fish:
			_leap_start = _fish_bobber_base + Vector3(0, 0.10, 0)
			_leap_end = player_root.position + Vector3(0, 1.15, 0)
			_leap_t = 0.0
			_leaping_fish.visible = true
			_leaping_fish.position = _leap_start
		if ride_mode == RideMode.ON_FOOT:
			jump_vel = 3.8
			_trigger_action("celebrate", 1.25, _fish_bobber_base)
		return
	fishing_active = true
	fishing_phase = phase
	fishing_reeling = reeling
	if phase == "bite":
		_spawn_wake_ring(_fish_bobber_base)
		_spawn_vfx_burst("water", _fish_bobber_base + Vector3(0, 0.18, 0), 10)

func on_cooking_live_update(event_kind: String, _dish_id: String) -> void:
	if event_kind == "open" or event_kind == "start":
		cooking_active = true
		_set_override_props("spatula")
		var d := WOK_WORLD_POS - player_root.position
		d.y = 0.0
		if d.length() > 0.08:
			hero_model.rotation.y = atan2(d.x, d.z)
		_hearth_flare = 1.0
		_trigger_action("cook", 1.1, WOK_WORLD_POS)
	elif event_kind == "toss_hit":
		cooking_active = true
		_hearth_flare = 1.6
		_trigger_action("wok_toss", 0.72, WOK_WORLD_POS)
		_spawn_vfx_burst("ember", WOK_WORLD_POS + Vector3(0, 0.10, 0), 10)
		_spawn_vfx_burst("sparkle", WOK_WORLD_POS + Vector3(0, 0.25, 0), 8)
		for _s in range(3):
			_spawn_steam_puff(WOK_WORLD_POS + Vector3(randf_range(-0.14, 0.14), 0.12, randf_range(-0.14, 0.14)), 1.25, Color(1.0, 0.96, 0.86, 0.46))
	elif event_kind == "toss_miss":
		_hearth_flare = 0.4
		_trigger_action("cook", 0.55, WOK_WORLD_POS)
		_spawn_steam_puff(WOK_WORLD_POS + Vector3(0, 0.15, 0), 1.35, Color(0.55, 0.52, 0.48, 0.48))
	elif event_kind == "finish":
		cooking_active = false
		_hearth_flare = 0.0
		_set_override_props("")
		jump_vel = 3.2
		_trigger_action("celebrate", 1.2, WOK_WORLD_POS)
		_spawn_vfx_burst("sparkle", WOK_WORLD_POS + Vector3(0, 0.35, 0), 14)
		_spawn_vfx_burst("sparkle", STONE_TABLE_POS + Vector3(0, 1.05, 0), 12)
	elif event_kind == "end":
		cooking_active = false
		_hearth_flare = 0.0
		_set_override_props("")

func set_talking_npc(npc_id: String) -> void:
	_talking_npc_id = npc_id

func trigger_order_celebration() -> void:
	if ride_mode == RideMode.ON_FOOT:
		_trigger_action("give_gift", 1.05, player_root.position + Vector3(sin(hero_model.rotation.y), 0, cos(hero_model.rotation.y)))
	_spawn_vfx_burst("sparkle", player_root.position + Vector3(0, 1.15, 0), 14)
	_spawn_vfx_burst("heart", player_root.position + Vector3(0, 1.25, 0), 4)

func finish_sleep_dawn() -> void:
	GameState.advance_day()
	GameState.time_hours = 7.0
	SoundSynth.play_rooster()
	_sleep_in_progress = false
	if ride_mode == RideMode.ON_FOOT:
		player_root.position = FARMHOUSE_DOOR_POS + Vector3(0.0, 0.0, 0.75)
		hero_model.rotation.y = 0.0
		_trigger_action("stretch", 1.55, player_root.position + Vector3(0, 0.8, 1.5))
		_spawn_vfx_burst("sparkle", player_root.position + Vector3(0, 1.25, 0), 12)

# ==========================================================
# SEATED MODES (WOODEN SWING, PONDSIDE STONE BENCH, STONE TABLE STOOLS!)
# ==========================================================
func _stand_up_from_seat(do_hop: bool = true) -> void:
	if ride_mode == RideMode.ON_FOOT or ride_mode == RideMode.SCOOTER or ride_mode == RideMode.BOAT:
		return
	var exit_pos := player_root.position
	if ride_mode == RideMode.SWING:
		exit_pos = SWING_POS + Vector3(0.68, 0.0, 1.40)
	elif ride_mode == RideMode.BENCH:
		exit_pos = BENCH_POS + Vector3(-1.05, 0.0, 0.25)
	elif ride_mode == RideMode.TABLE_SEAT:
		exit_pos = _active_stool_exit if _active_stool_exit != Vector3.ZERO else (STONE_TABLE_POS + Vector3(0.0, 0.0, 2.05))
	ride_mode = RideMode.ON_FOOT
	player_root.rotation = Vector3.ZERO
	player_root.position = Vector3(exit_pos.x, get_terrain_height(exit_pos.x, exit_pos.z), exit_pos.z)
	hero_model.position = Vector3.ZERO
	_set_override_props("")
	_dismount_cooldown = 0.25
	if do_hop:
		jump_vel = 3.1
		_spawn_vfx_burst("dust", player_root.position + Vector3(0, 0.08, 0), 5)

func _sit_on_swing() -> void:
	cancel_auto_walk()
	ride_mode = RideMode.SWING
	_set_override_props("")
	_swing_vel = 1.55 if absf(_swing_vel) < 0.8 else (_swing_vel + signf(_swing_vel) * 0.9)
	decor_swing_boost = 1.0
	_seat_regen_acc = 0.0
	hero_model.position = Vector3.ZERO
	hero_model.rotation = Vector3.ZERO
	_spawn_vfx_burst("leaf", SWING_POS + Vector3(0.0, 1.45, 0.0), 8)
	_spawn_vfx_burst("sparkle", SWING_POS + Vector3(0.0, 1.20, 0.0), 8)
	GameState.restore_stamina(18.0)
	SoundSynth.play_harvest()
	GameState.toast_requested.emit("坐上老樟树藤木秋千！点「荡高」越荡越高，推动摇杆或点「下来」起身")

func _sit_on_bench() -> void:
	cancel_auto_walk()
	ride_mode = RideMode.BENCH
	player_root.rotation = Vector3.ZERO
	player_root.position = Vector3(BENCH_POS.x, 0.08, BENCH_POS.z)
	hero_model.position = Vector3.ZERO
	hero_model.rotation.y = -PI * 0.42 + PI
	_set_override_props("tea_bowl")
	_seat_regen_acc = 0.0
	_trigger_action("sip_tea", 1.35, BENCH_POS + Vector3(3.0, 0.0, 0.0))
	_spawn_vfx_burst("sparkle", BENCH_POS + Vector3(0.0, 1.15, 0.0), 8)
	if GameState.has_decor("grape_trellis"):
		_spawn_vfx_burst("leaf", BENCH_POS + Vector3(0.0, 2.20, 0.0), 8)
	SoundSynth.play_water()
	GameState.restore_stamina(15.0 + GameState.get_rest_stamina_bonus())
	var bonus_txt := "（葡萄凉棚荫下额外清凉，体力加速恢复！）" if GameState.has_decor("grape_trellis") else "（听风赏荷，体力缓慢恢复中~）"
	GameState.toast_requested.emit("坐在青石长凳品茗赏荷%s" % bonus_txt)

func _sit_at_table() -> void:
	cancel_auto_walk()
	# Compute exact world coords of the 4 carved stone drum stools (Blender -> Godot Y-up, rot_y=0.2, scale=1.08)
	var best_stool := STONE_TABLE_POS + Vector3(0.0, 0.0, 1.45)
	var best_exit := STONE_TABLE_POS + Vector3(0.0, 0.0, 2.15)
	var best_d := 999.0
	var tbl_rot := 0.2
	var tbl_sc := 1.08
	for ang in [0.48, 2.02, 3.62, 5.18]:
		var lx := cos(ang) * 1.34 * tbl_sc
		var lz := -sin(ang) * 1.34 * tbl_sc
		var wx := STONE_TABLE_POS.x + lx * cos(tbl_rot) + lz * sin(tbl_rot)
		var wz := STONE_TABLE_POS.z - lx * sin(tbl_rot) + lz * cos(tbl_rot)
		var sp := Vector3(wx, 0.0, wz)
		var d := player_root.position.distance_to(sp)
		if d < best_d:
			best_d = d
			best_stool = sp
			var out_dir := (sp - STONE_TABLE_POS).normalized()
			best_exit = sp + out_dir * 0.72

	ride_mode = RideMode.TABLE_SEAT
	_active_stool_pos = best_stool
	_active_stool_exit = best_exit
	player_root.rotation = Vector3.ZERO
	player_root.position = Vector3(best_stool.x, -0.05, best_stool.z)
	hero_model.position = Vector3.ZERO
	var face := STONE_TABLE_POS - best_stool
	hero_model.rotation.y = atan2(face.x, face.z)
	_seat_regen_acc = 0.0
	_taste_table_feast()

func _taste_table_feast() -> void:
	_set_override_props("watermelon")
	_trigger_action("eat", 1.35, STONE_TABLE_POS)
	_spawn_vfx_burst("sparkle", STONE_TABLE_POS + Vector3(0, 1.05, 0), 9)
	_spawn_vfx_burst("heart", player_root.position + Vector3(0, 1.35, 0), 3)
	var extra_e := GameState.get_rest_stamina_bonus()
	for dish in GameState.DISH_RECIPES:
		var did := String(dish["id"])
		if GameState.get_item_count(did) > 0:
			GameState.consume_item(did, 1)
			var gain := float(dish["energy"]) + extra_e
			GameState.restore_stamina(gain)
			SoundSynth.play_harvest()
			GameState.toast_requested.emit("坐在石鼓凳上细品「%s」，体力 +%d 精神满满！" % [String(dish["name"]), int(gain)])
			return
	var base_gain := 20.0 + extra_e
	GameState.restore_stamina(base_gain)
	SoundSynth.play_water()
	GameState.toast_requested.emit("坐在圆石桌旁啃着冰镇沙瓤西瓜、喝凉茶，体力 +%d！" % int(base_gain))

# ==========================================================
# PRIMARY & SECONDARY ACTION ROUTERS
# ==========================================================
func trigger_jump_or_horn() -> void:
	if ride_mode == RideMode.SCOOTER:
		SoundSynth.play_scooter_horn()
		var front := Vector3(sin(player_root.rotation.y), 0.0, cos(player_root.rotation.y)) * 0.95
		_spawn_vfx_burst("note", player_root.position + front + Vector3(0, 0.95, 0), 7)
		GameState.toast_requested.emit("滴滴~ 骑小电驴穿过绿油油的稻田乡道！")
	elif ride_mode == RideMode.BOAT:
		SoundSynth.play_splash()
		_spawn_wake_ring(player_root.position)
		_spawn_vfx_burst("water", player_root.position + Vector3(0, 0.15, 0), 6)
	elif ride_mode == RideMode.SWING or ride_mode == RideMode.BENCH or ride_mode == RideMode.TABLE_SEAT:
		_stand_up_from_seat(true)
	elif jump_y <= 0.02:
		jump_vel = 5.6
		_spawn_vfx_burst("dust", player_root.position + Vector3(0, 0.08, 0), 5)

func perform_primary_action() -> void:
	if ride_mode == RideMode.SWING:
		# Pump higher on the wooden swing!
		var push_dir := 1.0 if _swing_vel >= 0.0 else -1.0
		_swing_vel = clampf(_swing_vel + push_dir * 1.45, -3.2, 3.2)
		decor_swing_boost = 1.0
		_spawn_vfx_burst("leaf", SWING_POS + Vector3(0, 1.50, 0), 8)
		_spawn_vfx_burst("sparkle", player_root.position + Vector3(0, 1.10, 0), 6)
		GameState.restore_stamina(12.0)
		SoundSynth.play_chime()
		GameState.toast_requested.emit("双脚用力一蹬，藤木秋千越荡越高！树叶沙沙作响，体力 +12")
		return

	if ride_mode == RideMode.BENCH:
		# Sip lotus tea + toss crumbs to pond koi & ducks!
		_set_override_props("tea_bowl")
		_trigger_action("sip_tea", 1.35, BENCH_POS + Vector3(3.0, 0.0, 0.0))
		GameState.restore_stamina(15.0 + GameState.get_rest_stamina_bonus())
		SoundSynth.play_water()
		var splash_p := Vector3(9.4, WATER_Y, 3.8)
		pond_feed_pos = splash_p
		pond_feed_timer = 6.0
		_spawn_wake_ring(splash_p)
		_spawn_vfx_burst("sparkle", player_root.position + Vector3(0, 1.25, 0), 8)
		GameState.toast_requested.emit("轻抿一口荷叶清茶，撒点碎食引来荷塘游鱼与鸭鹅！")
		return

	if ride_mode == RideMode.TABLE_SEAT:
		_taste_table_feast()
		return

	if ride_mode == RideMode.SCOOTER:
		ride_mode = RideMode.ON_FOOT
		scooter_node.reparent(self, true)
		scooter_node.position.y = get_terrain_height(scooter_node.position.x, scooter_node.position.z)
		player_root.position += Vector3(-1.1, 0.0, 0.6)
		player_root.rotation.z = 0.0
		hero_model.position = Vector3.ZERO
		jump_vel = 3.2
		_spawn_vfx_burst("dust", player_root.position + Vector3(0, 0.08, 0), 6)
		_set_override_props("")
		GameState.toast_requested.emit("停好小电驴，步行漫游小院~")
		return

	if ride_mode == RideMode.BOAT:
		if player_root.position.distance_to(DOCK_POS) < 5.5:
			ride_mode = RideMode.ON_FOOT
			boat_node.reparent(self, true)
			boat_node.position.y = WATER_Y
			player_root.position = Vector3(6.8, get_terrain_height(6.8, -0.4), -0.4)
			player_root.rotation = Vector3.ZERO
			hero_model.position = Vector3.ZERO
			jump_vel = 3.4
			_set_override_props("")
			SoundSynth.play_splash()
			_spawn_vfx_burst("water", DOCK_POS + Vector3(0.4, 0.12, 0), 7)
			GameState.toast_requested.emit("系好小木船缆绳，轻盈跃上木栈道")
		else:
			_begin_fishing_3d(true)
			GameState.minigame_requested.emit("fishing", {"from_boat": true})
		return

	if _current_target.is_empty():
		if GameState.active_tool == GameState.ToolType.HOE:
			_trigger_action("hoe", 0.85, player_root.position + Vector3(sin(hero_model.rotation.y), 0, cos(hero_model.rotation.y)) * 0.9)
			SoundSynth.play_hoe()
		elif GameState.active_tool == GameState.ToolType.WATERING_CAN:
			_trigger_action("water", 1.0, player_root.position + Vector3(sin(hero_model.rotation.y), 0, cos(hero_model.rotation.y)) * 0.9)
			SoundSynth.play_water()
		else:
			# Joyful stretch/wave when pressing interact in open yard!
			_trigger_action("stretch", 1.25, player_root.position + Vector3(sin(hero_model.rotation.y), 0, cos(hero_model.rotation.y)))
			_spawn_vfx_burst("sparkle", player_root.position + Vector3(0, 1.30, 0), 6)
			SoundSynth.play_ui_tap()
		return

	_execute_target(_current_target)

func _interact_plot(idx: int) -> void:
	var st: Dictionary = GameState.plot_states[idx]
	var crop_id := String(st["crop"])
	var ppos := PLOT_POSITIONS[idx]

	# 1. Reclaim overgrown weed-covered garden bed!
	if bool(st.get("weedy", false)):
		if not GameState.spend_stamina(3.0):
			return
		GameState.active_tool = GameState.ToolType.HOE
		_set_override_props("")
		_trigger_action("hoe", 0.90, ppos)
		plot_bounce[idx] = 0.95
		_spawn_vfx_burst("leaf", ppos + Vector3(0, 0.28, 0), 12)
		_spawn_vfx_burst("soil", ppos + Vector3(0, 0.20, 0), 10)
		st["weedy"] = false
		st["tilled"] = true
		GameState.total_plots_cleared += 1
		var c_rew := randi_range(8, 14)
		GameState.add_coins(c_rew)
		SoundSynth.play_hoe()
		var extra := ""
		if randf() < 0.35:
			var wild_id := "bokchoy" if randf() < 0.55 else "scallion"
			GameState.add_item(wild_id, 1)
			extra = "，草丛里还翻出 1 份「%s」" % GameState.get_item_name(wild_id)
		GameState.toast_requested.emit("除尽荒草并开垦了第 %d 块菜畦！+%d 铜钱%s！" % [idx + 1, c_rew, extra])
		GameState.save_game()
		return

	# 2. Harvest mature crop (with Golden Giant Crop jackpot!)
	if crop_id != "" and float(st["progress"]) >= 1.0:
		var was_golden := bool(st.get("golden", false))
		GameState.active_tool = GameState.ToolType.HAND
		_set_override_props("harvest_basket")
		_trigger_action("harvest", 0.95, ppos)
		plot_bounce[idx] = 1.0
		_spawn_vfx_burst("leaf", ppos + Vector3(0, 0.35, 0), 10)
		_spawn_vfx_burst("sparkle", ppos + Vector3(0, 0.48, 0), 18 if was_golden else 8)
		st["crop"] = ""
		st["progress"] = 0.0
		st["watered"] = false
		st["golden"] = false
		var yld := GameState.get_harvest_yield()
		GameState.add_item(crop_id, yld)
		GameState.total_crops_harvested += 1
		GameState.today_stats["harvested"] = int(GameState.today_stats.get("harvested", 0)) + 1
		if was_golden:
			var gid := String(GameState.CROPS.get(crop_id, {}).get("gold_id", ""))
			if gid != "":
				GameState.add_item(gid, 1)
				GameState.total_golden_harvested += 1
				SoundSynth.play_quest_done()
				GameState.toast_requested.emit("★★★ 金星大丰收！！收获 %d 份「%s」+ 稀世特产「%s」（估值 %d 铜钱）！" % [
					yld, GameState.get_item_name(crop_id), GameState.get_item_name(gid), GameState.get_item_sell_price(gid)
				])
			else:
				SoundSynth.play_harvest()
				GameState.toast_requested.emit("收获了 %d 份新鲜「%s」！" % [yld, GameState.get_item_name(crop_id)])
		else:
			SoundSynth.play_harvest()
			GameState.toast_requested.emit("收获了 %d 份新鲜「%s」！" % [yld, GameState.get_item_name(crop_id)])
		GameState.save_game()
		return

	if not bool(st["tilled"]):
		if not GameState.spend_stamina(3.0):
			return
		GameState.active_tool = GameState.ToolType.HOE
		_set_override_props("")
		_trigger_action("hoe", 0.85, ppos)
		plot_bounce[idx] = 0.85
		_spawn_vfx_burst("soil", ppos + Vector3(0, 0.20, 0), 10)
		st["tilled"] = true
		SoundSynth.play_hoe()
		GameState.toast_requested.emit("翻松了第 %d 块肥沃菜畦！" % (idx + 1))
		return

	if crop_id == "":
		var sid := GameState.selected_seed
		var cost := int(GameState.CROPS[sid]["seed_cost"])
		if not GameState.spend_coins(cost):
			return
		GameState.active_tool = GameState.ToolType.SEEDS
		_set_override_props("seed_scoop", "seed_pouch")
		_trigger_action("seed", 0.88, ppos)
		plot_bounce[idx] = 0.95
		_spawn_vfx_burst("seed", ppos + Vector3(0, 0.42, 0), 9)
		st["crop"] = sid
		st["progress"] = 0.08
		st["golden"] = false
		st["watered"] = (GameState.weather == "rain") or GameState.has_decor("bamboo_fountain")
		SoundSynth.play_hoe()
		var seas_note := "（应季加速 + 金星概率翻倍！）" if GameState.is_crop_in_season(sid) else ""
		var irr_note := "，山泉竹筒已自动浇灌" if GameState.has_decor("bamboo_fountain") else "，再点一次浇水加速"
		GameState.toast_requested.emit("播下了「%s」种子%s%s！" % [GameState.get_item_name(sid), seas_note, irr_note])
		return

	if not bool(st["watered"]):
		if not GameState.spend_stamina(2.0):
			return
		GameState.active_tool = GameState.ToolType.WATERING_CAN
		_set_override_props("")
		_trigger_action("water", 1.05, ppos)
		plot_bounce[idx] = 0.90
		_spawn_vfx_burst("water", ppos + Vector3(0, 0.55, 0), 12)
		st["watered"] = true
		st["progress"] = minf(1.0, float(st["progress"]) + 0.16)
		if float(st["progress"]) >= 1.0:
			GameState.try_roll_golden_mutation(st)
		SoundSynth.play_water()
		GameState.toast_requested.emit("用蓝色水壶浇湿了土壤，菜苗加速生长！")
		return

	GameState.toast_requested.emit("「%s」正沐浴阳光成长中（%d%%）" % [GameState.get_item_name(crop_id), int(float(st["progress"]) * 100.0)])

func _interact_cat() -> void:
	cat_happy = 3.2
	cat_pause = 5.2
	cat_in_bed = false
	SoundSynth.play_cat_meow()

	# Priority 1: Unwrap Little White's village expedition mystery gift box!
	if GameState.cat_gift_ready:
		var gift := GameState.claim_cat_expedition_gift()
		_set_override_props("harvest_basket")
		_trigger_action("pet_cat", 1.30, cat_node.position)
		_spawn_vfx_burst("heart", cat_node.position + Vector3(0, 0.62, 0), 10)
		_spawn_vfx_burst("sparkle", cat_node.position + Vector3(0, 0.55, 0), 14)
		SoundSynth.play_quest_done()
		var g_item := String(gift.get("item", ""))
		var g_coins := int(gift.get("coins", 35))
		GameState.toast_requested.emit("★ 拆开小白巡村叼回的神秘礼盒！获得「%s」与 +%d 铜钱！" % [GameState.get_item_name(g_item), g_coins])
		return

	GameState.cat_pet_count_today += 1
	var bed_mult := 2 if GameState.has_decor("cat_bed") else 1
	if GameState.get_item_count("dried_fish") > 0:
		GameState.consume_item("dried_fish", 1)
		_set_override_props("dried_fish")
		_trigger_action("feed_cat", 1.35, cat_node.position)
		_spawn_vfx_burst("heart", cat_node.position + Vector3(0, 0.58, 0), 10)
		_spawn_vfx_burst("sparkle", cat_node.position + Vector3(0, 0.45, 0), 8)
		var aff := 12 * bed_mult
		var bonus_c := 58 if bed_mult > 1 else 48
		GameState.cat_affection += aff
		GameState.add_coins(bonus_c)
		SoundSynth.play_coin()
		GameState.toast_requested.emit("蹲下亲手把咸香腊鱼干喂给小白！亲密度 +%d，小白开心打滚并叼来 %d 铜钱！" % [aff, bonus_c])
	else:
		_set_override_props("")
		_trigger_action("pet_cat", 1.25, cat_node.position)
		_spawn_vfx_burst("heart", cat_node.position + Vector3(0, 0.55, 0), 7)
		var aff := 4 * bed_mult
		GameState.cat_affection += aff
		if GameState.cat_pet_count_today == 2 and GameState.total_cat_gifts == 0:
			GameState.cat_gift_ready = true
			_refresh_world_events()
			SoundSynth.play_coin()
			GameState.toast_requested.emit("小白被撸得呼噜直响，兴冲冲从草丛叼来一只【神秘礼盒】！再点它即可拆开！")
		else:
			var quotes := [
				"小白眯起金眼睛呼噜呼噜：『喵~ 今天的石板晒得暖洋洋的！』",
				"小白翻出软乎乎的小肚子蹭着你的手心，明天清晨还会出门替你寻宝哦~",
				"小白摇摇尾巴，从草丛里给你叼来了一枚亮晶晶的铜钱！"
			]
			GameState.toast_requested.emit(quotes[randi() % quotes.size()])
			if randf() < (0.72 if bed_mult > 1 else 0.42):
				GameState.add_coins(22 if bed_mult > 1 else 15)
				SoundSynth.play_coin()
	GameState.save_game()

func _interact_drying() -> void:
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) != "" and float(sl["progress"]) >= 1.0:
			var out_id := String(sl["output"])
			sl["item"] = ""
			sl["output"] = ""
			sl["progress"] = 0.0
			GameState.add_item(out_id, 1)
			_set_override_props("harvest_basket")
			_trigger_action("spread_dry", 1.05, DRYING_POS)
			_spawn_vfx_burst("sparkle", DRYING_POS + Vector3(0, 1.15, 0), 10)
			SoundSynth.play_harvest()
			GameState.toast_requested.emit("从竹匾收下了晒得金黄喷香的「%s」！" % GameState.get_item_name(out_id))
			GameState.save_game()
			return
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) == "":
			if GameState.consume_item("carp", 1):
				sl["item"] = "carp"; sl["output"] = "dried_fish"; sl["progress"] = 0.06
				_set_override_props("dried_fish")
				_trigger_action("spread_dry", 1.05, DRYING_POS)
				_spawn_vfx_burst("sparkle", DRYING_POS + Vector3(0, 1.12, 0), 6)
				SoundSynth.play_ui_tap()
				GameState.toast_requested.emit("双手把活鲫鱼仔细摊上竹匾，晒成小白最爱的咸香腊鱼干！")
				return
			elif GameState.consume_item("cabbage", 1):
				sl["item"] = "cabbage"; sl["output"] = "preserved_greens"; sl["progress"] = 0.06
				_set_override_props("")
				_trigger_action("spread_dry", 1.05, DRYING_POS)
				_spawn_vfx_burst("leaf", DRYING_POS + Vector3(0, 1.12, 0), 6)
				SoundSynth.play_ui_tap()
				GameState.toast_requested.emit("把大白菜细心摊上竹架日晒，准备晒成江南梅干菜！")
				return
			else:
				_trigger_action("spread_dry", 0.75, DRYING_POS)
				GameState.toast_requested.emit("竹匾空着呢，钓到【活鲫鱼】或种出【大白菜】就能拿来晒货！")
				return
	_trigger_action("spread_dry", 0.75, DRYING_POS)
	var pct := int(float(GameState.drying_slots[0]["progress"]) * 100.0)
	GameState.toast_requested.emit("竹匾正在盛夏阳光下慢慢晒透（进度 %d%%）…" % pct)

func _interact_chicken(target_pos: Vector3) -> void:
	chicken_feed_pos = target_pos
	chicken_feed_timer = 5.5
	_egg_acc += 14.0
	_set_override_props("seed_scoop", "seed_pouch")
	_trigger_action("scatter_feed", 1.15, target_pos)
	_spawn_vfx_burst("seed", target_pos + Vector3(0, 0.30, 0), 14)
	_spawn_vfx_burst("heart", target_pos + Vector3(0, 0.55, 0), 4)
	SoundSynth.play_rooster()
	for ch in chickens:
		ch["pause"] = 0.0
		ch["flutter"] = 0.75
	GameState.toast_requested.emit("撒出一把金黄谷粒！大公鸡与母鸡们扑腾着翅膀跑来啄食，产蛋加速啦！")

func _interact_pond_feed(target_pos: Vector3) -> void:
	var feed_p := Vector3(maxf(target_pos.x, _pond_shore_x(target_pos.z) + 2.2), WATER_Y, clampf(target_pos.z, -10.0, 14.0))
	pond_feed_pos = feed_p
	pond_feed_timer = 6.5
	_set_override_props("seed_scoop", "seed_pouch")
	_trigger_action("toss_pond", 1.05, feed_p)
	_spawn_vfx_burst("seed", feed_p + Vector3(0, 0.35, 0), 10)
	_spawn_wake_ring(feed_p)
	_spawn_vfx_burst("water", feed_p + Vector3(0, 0.14, 0), 8)
	SoundSynth.play_splash()
	if randf() < 0.35:
		GameState.add_coins(10)
		SoundSynth.play_coin()
		GameState.toast_requested.emit("抛洒鱼食入荷塘！鸭鹅与锦鲤欢快围拢过来，荷叶下闪出 10 铜钱！")
	else:
		GameState.toast_requested.emit("抛洒碎食入碧绿荷塘，鸭鹅与锦鲤摇尾游过来抢食啦！")

func _interact_wind_chime() -> void:
	decor_chime_boost = 1.0
	_set_override_props("")
	_trigger_action("reach_up", 1.05, WIND_CHIME_POS)
	_spawn_vfx_burst("sparkle", WIND_CHIME_POS + Vector3(0.45, 1.65, 0.0), 10)
	_spawn_vfx_burst("leaf", WIND_CHIME_POS + Vector3(0.45, 1.55, 0.0), 6)
	SoundSynth.play_chime()
	if _chime_stamina_cd <= 0.0:
		_chime_stamina_cd = 8.0
		GameState.restore_stamina(8.0)
		GameState.toast_requested.emit("轻轻拂过青花瓷风铃红签，清越铃声随荷风飘散，体力 +8！")
	else:
		GameState.toast_requested.emit("叮铃~ 青花风铃在夏风里发出清脆悠扬的鸣响~")

func _interact_bamboo_fountain() -> void:
	decor_fountain_kick = 1.0
	_set_override_props("")
	_trigger_action("wash_face", 1.15, FOUNTAIN_POS)
	_spawn_vfx_burst("water", FOUNTAIN_POS + Vector3(0.0, 0.55, 0.18), 14)
	_spawn_vfx_burst("sparkle", FOUNTAIN_POS + Vector3(0.0, 0.72, 0.15), 6)
	SoundSynth.play_water()
	if _wash_stamina_cd <= 0.0:
		_wash_stamina_cd = 8.0
		GameState.restore_stamina(12.0)
		GameState.toast_requested.emit("掬一捧冰凉甘甜的山泉水扑在脸上，暑气全消，体力 +12！")
	else:
		GameState.toast_requested.emit("咔哒~ 竹筒山泉轻敲石钵，溅起细密清凉水花！")

func _interact_water_jar(jar_pos: Vector3) -> void:
	GameState.active_tool = GameState.ToolType.WATERING_CAN
	_set_override_props("")
	_trigger_action("scoop_water", 1.10, jar_pos)
	_spawn_vfx_burst("water", jar_pos + Vector3(0.0, 0.85, 0.0), 12)
	_spawn_vfx_burst("sparkle", jar_pos + Vector3(0.0, 0.95, 0.0), 6)
	SoundSynth.play_water()
	if _wash_stamina_cd <= 0.0:
		_wash_stamina_cd = 8.0
		GameState.restore_stamina(8.0)
		GameState.toast_requested.emit("从荷花大水缸舀满清凉井水，顺便洗了把手，体力 +8！")
	else:
		GameState.toast_requested.emit("水缸里的迷你小莲叶随着瓢水轻轻荡漾~")

func _interact_clothesline() -> void:
	_laundry_wave = 1.0
	_set_override_props("")
	_trigger_action("reach_up", 1.0, CLOTHESLINE_POS)
	_spawn_vfx_burst("sparkle", CLOTHESLINE_POS + Vector3(0.0, 1.55, 0.0), 10)
	SoundSynth.play_ui_tap()
	GameState.toast_requested.emit("轻轻拍了拍晾晒的夏衣，满满都是老樟树荫下暖烘烘的阳光味！")

func _interact_debris(idx: int) -> void:
	if idx < 0 or idx >= GameState.DEBRIS_SPOTS.size() or GameState.is_debris_cleared(idx):
		return
	if not GameState.spend_stamina(2.5):
		return
	var spec: Dictionary = GameState.DEBRIS_SPOTS[idx]
	var pos: Vector3 = spec["pos"]
	GameState.active_tool = GameState.ToolType.HOE
	_set_override_props("")
	_trigger_action("hoe", 0.85, pos)
	_spawn_vfx_burst("leaf", pos + Vector3(0, 0.28, 0), 12)
	_spawn_vfx_burst("soil", pos + Vector3(0, 0.16, 0), 8)
	var res := GameState.clear_yard_debris(idx)
	var c_gain := int(res.get("coins", 10))
	var itm := String(res.get("item", ""))
	if bool(res.get("all_cleared", false)):
		SoundSynth.play_quest_done()
		_spawn_vfx_burst("sparkle", player_root.position + Vector3(0, 1.3, 0), 18)
		GameState.toast_requested.emit("★★★ 小院所有荒草乱石全部清理完毕！！青石院落焕然一新，获得 +120 铜钱嘉奖！")
	else:
		SoundSynth.play_hoe()
		var rem := GameState.get_remaining_debris_count()
		var extra := ("，意外翻出「%s」" % GameState.get_item_name(itm)) if itm != "" else ""
		GameState.toast_requested.emit("清除了「%s」！+%d 铜钱%s（还剩 %d 处杂物）" % [String(spec["label"]), c_gain, extra, rem])

func _interact_dig_spot(spot_idx: int) -> void:
	if spot_idx < 0 or spot_idx >= GameState.dig_spots.size():
		return
	var sp: Dictionary = GameState.dig_spots[spot_idx]
	if bool(sp.get("dug", false)):
		return
	if not GameState.spend_stamina(4.0):
		return
	var pos := Vector3(float(sp["pos_x"]), 0.0, float(sp["pos_z"]))
	pos.y = get_terrain_height(pos.x, pos.z)
	GameState.active_tool = GameState.ToolType.HOE
	_set_override_props("")
	_trigger_action("hoe", 0.95, pos)
	_spawn_vfx_burst("soil", pos + Vector3(0, 0.25, 0), 14)
	_spawn_vfx_burst("sparkle", pos + Vector3(0, 0.45, 0), 16)
	var res := GameState.dig_treasure_spot(spot_idx)
	var itm := String(res.get("item", ""))
	var c_gain := int(res.get("coins", 0))
	if itm != "":
		SoundSynth.play_quest_done()
		GameState.toast_requested.emit("★★★ 挖到江南古物「%s」（估值 %d 铜钱）与 +%d 铜钱！" % [
			GameState.get_item_name(itm), GameState.get_item_sell_price(itm), c_gain
		])
	else:
		SoundSynth.play_coin()
		GameState.toast_requested.emit("★ 刨开发光土堆！挖出一只鼓囊囊的旧钱袋，获得 +%d 铜钱！" % c_gain)

func _interact_bottle(bot_idx: int) -> void:
	if bot_idx < 0 or bot_idx >= GameState.drift_bottles.size():
		return
	var bt: Dictionary = GameState.drift_bottles[bot_idx]
	if bool(bt.get("picked", false)):
		return
	var pos := Vector3(float(bt["pos_x"]), WATER_Y, float(bt["pos_z"]))
	_set_override_props("")
	_trigger_action("harvest", 0.95, pos)
	_spawn_wake_ring(pos)
	_spawn_vfx_burst("water", pos + Vector3(0, 0.18, 0), 10)
	_spawn_vfx_burst("sparkle", pos + Vector3(0, 0.45, 0), 14)
	SoundSynth.play_chime()
	GameState.pickup_drift_bottle(bot_idx)

func _interact_npc(nd: Dictionary) -> void:
	var nn: Node3D = nd["node"]
	var nid := String(nd["id"])
	_talking_npc_id = nid
	var npc_tag := String(nd["name"]) + "|" + String(nd["portrait"])
	var res := GameState.talk_to_villager(nid)
	var lines: Array = res.get("lines", nd.get("intro", []))
	var reward := int(res.get("reward", 0))
	var is_ev := bool(res.get("is_event", false))

	_set_override_props("")
	_trigger_action("talk", 0.95, nn.position)
	if is_ev:
		nd["cheer"] = 2.4
		_spawn_vfx_burst("heart", nn.position + Vector3(0, 1.55, 0), 8)
		_spawn_vfx_burst("sparkle", nn.position + Vector3(0, 1.35, 0), 14)
		SoundSynth.play_quest_done()
	else:
		if bool(res.get("first_today", false)):
			_spawn_vfx_burst("heart", nn.position + Vector3(0, 1.45, 0), 3)
		SoundSynth.play_ui_tap()
	GameState.npc_dialogue_opened.emit(nid, npc_tag, String(nd["role"]), lines, reward)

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
# 3D RAYCAST TAP-TO-WALK & TAP-TO-INTERACT + SMOOTH SLIDING
# ==========================================================
func cancel_auto_walk() -> void:
	_auto_walk_active = false
	_auto_interact_target = {}

func _ray_dist_to_point(ro: Vector3, rd: Vector3, pt: Vector3) -> float:
	var v := pt - ro
	var t := maxf(0.0, v.dot(rd))
	return (ro + rd * t).distance_to(pt)

func handle_screen_tap(screen_pos: Vector2) -> void:
	if not camera or _sleep_in_progress:
		return
	# If sitting on Swing / Bench / Stone Table and tapping anywhere in the world -> stand up gracefully!
	if ride_mode == RideMode.SWING or ride_mode == RideMode.BENCH or ride_mode == RideMode.TABLE_SEAT:
		_stand_up_from_seat(true)
		return

	var ro := camera.project_ray_origin(screen_pos)
	var rd := camera.project_ray_normal(screen_pos)
	if absf(rd.y) < 0.01:
		return

	# 1. When on foot, check if the player directly tapped any interactive 3D object/NPC/cat/animal/plot!
	if ride_mode == RideMode.ON_FOOT:
		var picked: Dictionary = {}
		var best_d := 1.45

		var cands: Array[Dictionary] = [
			{"kind": "cat", "pos": cat_node.position + Vector3(0, 0.35, 0), "walk": cat_node.position, "reach": 1.75, "rad": 1.15},
			{"kind": "scooter", "pos": scooter_node.position + Vector3(0, 0.65, 0), "walk": scooter_node.position, "reach": 2.05, "rad": 1.35},
			{"kind": "boat", "pos": boat_node.position + Vector3(0, 0.35, 0), "walk": DOCK_POS, "reach": 2.45, "rad": 1.65},
			{"kind": "dock_fish", "pos": DOCK_POS + Vector3(0, 0.25, 0), "walk": DOCK_POS, "reach": 1.9, "rad": 1.35},
			{"kind": "stove", "pos": STOVE_POS + Vector3(0, 0.95, 0), "walk": Vector3(2.15, 0.48, -5.50), "reach": 2.35, "rad": 1.35},
			{"kind": "table", "pos": STONE_TABLE_POS + Vector3(0, 0.65, 0), "walk": STONE_TABLE_POS + Vector3(0.0, 0.0, 1.45), "reach": 2.45, "rad": 1.35},
			{"kind": "bench", "pos": BENCH_POS + Vector3(0, 0.55, 0), "walk": BENCH_POS + Vector3(-1.05, 0.0, 0.15), "reach": 2.25, "rad": 1.25},
			{"kind": "drying", "pos": DRYING_POS + Vector3(0, 0.75, 0), "walk": DRYING_POS + Vector3(1.4, 0.0, 0.6), "reach": 2.45, "rad": 1.45},
			{"kind": "noticeboard", "pos": NOTICEBOARD_POS + Vector3(0, 1.15, 0), "walk": NOTICEBOARD_POS + Vector3(0.2, 0.0, 1.1), "reach": 2.25, "rad": 1.35},
			{"kind": "farmhouse", "pos": FARMHOUSE_DOOR_POS + Vector3(0, 1.1, 0), "walk": FARMHOUSE_DOOR_POS, "reach": 2.1, "rad": 1.35},
			{"kind": "water_jar", "pos": WATER_JAR_1_POS + Vector3(0, 0.55, 0), "walk": WATER_JAR_1_POS + Vector3(-0.85, 0.0, 0.0), "reach": 1.95, "rad": 0.95, "jar_pos": WATER_JAR_1_POS},
			{"kind": "water_jar", "pos": WATER_JAR_2_POS + Vector3(0, 0.55, 0), "walk": WATER_JAR_2_POS + Vector3(0.85, 0.0, 0.0), "reach": 1.95, "rad": 0.95, "jar_pos": WATER_JAR_2_POS},
			{"kind": "clothesline", "pos": CLOTHESLINE_POS + Vector3(0, 1.35, 0), "walk": CLOTHESLINE_POS + Vector3(0.2, 0.0, 1.15), "reach": 2.20, "rad": 1.15}
		]
		if GameState.has_decor("wooden_swing"):
			cands.append({"kind": "swing", "pos": SWING_POS + Vector3(0, 1.0, 0), "walk": SWING_POS + Vector3(0.55, 0.0, 1.2), "reach": 2.45, "rad": 1.45})
		if GameState.has_decor("wind_chime"):
			cands.append({"kind": "wind_chime", "pos": WIND_CHIME_POS + Vector3(0.25, 1.35, 0), "walk": WIND_CHIME_POS + Vector3(-0.95, 0.0, 0.25), "reach": 2.15, "rad": 1.05})
		if GameState.has_decor("bamboo_fountain"):
			cands.append({"kind": "bamboo_fountain", "pos": FOUNTAIN_POS + Vector3(0, 0.50, 0), "walk": FOUNTAIN_POS + Vector3(0.95, 0.0, 0.25), "reach": 2.15, "rad": 1.05})
		for i in range(8):
			cands.append({"kind": "plot", "idx": i, "pos": PLOT_POSITIONS[i] + Vector3(0, 0.35, 0), "walk": PLOT_POSITIONS[i], "reach": 1.85, "rad": 1.45})
		if chicken_eggs_ready > 0:
			cands.append({"kind": "chicken_egg", "pos": chicken_egg_node.position + Vector3(0, 0.2, 0), "walk": chicken_egg_node.position, "reach": 1.75, "rad": 1.05})
		if duck_eggs_ready > 0:
			cands.append({"kind": "duck_egg", "pos": duck_egg_node.position + Vector3(0, 0.2, 0), "walk": duck_egg_node.position, "reach": 1.95, "rad": 1.15})
		for ch in chickens:
			var cn: Node3D = ch["node"]
			cands.append({"kind": "chicken", "pos": cn.position + Vector3(0, 0.30, 0), "walk": cn.position, "reach": 2.25, "rad": 0.90, "feed_pos": cn.position})
		for wf in waterfowl:
			var wn: Node3D = wf["node"]
			var shore_x := _pond_shore_x(wn.position.z) - 0.95
			var shore_p := Vector3(shore_x, 0.0, clampf(wn.position.z, -5.0, 10.0))
			cands.append({"kind": "pond_feed", "pos": wn.position + Vector3(0, 0.28, 0), "walk": shore_p, "reach": 2.45, "rad": 1.05, "feed_pos": wn.position})
		if GameState.has_decor("koi_school"):
			for kf in koi_fish:
				var kn: Node3D = kf["node"]
				var shore_x := _pond_shore_x(kn.position.z) - 0.95
				var shore_p := Vector3(shore_x, 0.0, clampf(kn.position.z, -4.0, 9.0))
				cands.append({"kind": "pond_feed", "pos": kn.position + Vector3(0, 0.15, 0), "walk": shore_p, "reach": 2.45, "rad": 0.95, "feed_pos": kn.position})
		for nd in npcs:
			var nn: Node3D = nd["node"]
			cands.append({"kind": "npc", "data": nd, "pos": nn.position + Vector3(0, 0.85, 0), "walk": nn.position, "reach": 2.15, "rad": 1.25})
		for di in range(yard_debris_nodes.size()):
			if not GameState.is_debris_cleared(di):
				var dp := yard_debris_nodes[di].position
				cands.append({"kind": "debris", "idx": di, "pos": dp + Vector3(0, 0.28, 0), "walk": dp, "reach": 1.85, "rad": 1.05})
		for dsd in dig_spot_nodes:
			var dsp: Vector3 = dsd["pos"]
			cands.append({"kind": "dig_spot", "idx": int(dsd["idx"]), "pos": dsp + Vector3(0, 0.30, 0), "walk": dsp, "reach": 1.95, "rad": 1.15})
		for btd in bottle_nodes:
			var btp: Vector3 = btd["pos"]
			var shore_x := _pond_shore_x(btp.z) - 0.85
			var shore_p := Vector3(shore_x, 0.0, clampf(btp.z, -5.0, 9.0))
			cands.append({"kind": "drift_bottle", "idx": int(btd["idx"]), "pos": btp + Vector3(0, 0.22, 0), "walk": shore_p, "reach": 2.65, "rad": 1.20})

		for cd in cands:
			var d := _ray_dist_to_point(ro, rd, cd["pos"])
			if d < float(cd["rad"]) and d < best_d:
				best_d = d
				picked = cd

		if not picked.is_empty():
			SoundSynth.play_ui_tap()
			var wp: Vector3 = picked["walk"]
			_show_tap_marker(Vector3(wp.x, get_terrain_height(wp.x, wp.z) + 0.08, wp.z))
			if player_root.position.distance_to(wp) <= float(picked["reach"]):
				_execute_target(picked)
				cancel_auto_walk()
			else:
				_auto_walk_active = true
				_auto_walk_pos = wp
				_auto_interact_target = picked
				_auto_walk_timeout = 8.0
			return

	# 1b. When rowing the boat, tapping a drifting bottle rows right over and scoops it up!
	if ride_mode == RideMode.BOAT:
		for btd in bottle_nodes:
			var btp: Vector3 = btd["pos"]
			if _ray_dist_to_point(ro, rd, btp + Vector3(0, 0.22, 0)) < 1.35:
				SoundSynth.play_ui_tap()
				var tgt := {"kind": "drift_bottle", "idx": int(btd["idx"]), "reach": 2.4}
				if player_root.position.distance_to(btp) <= 2.4:
					_execute_target(tgt)
					cancel_auto_walk()
				else:
					_auto_walk_active = true
					_auto_walk_pos = Vector3(btp.x, WATER_Y, btp.z)
					_auto_interact_target = tgt
					_auto_walk_timeout = 8.0
					_show_tap_marker(Vector3(btp.x, WATER_Y + 0.08, btp.z))
				return

	# 2. Otherwise intersect ray with ground / pond plane -> Tap-to-Walk / Ride / Row!
	var plane_y := WATER_Y if ride_mode == RideMode.BOAT else 0.0
	var t_hit := (plane_y - ro.y) / rd.y
	if t_hit <= 0.2 or t_hit > 95.0:
		return
	var hit := ro + rd * t_hit
	hit.x = clampf(hit.x, -44.0, 44.0)
	hit.z = clampf(hit.z, -44.0, 44.0)

	# If riding boat and tapped near the wooden dock -> row right up to dock & disembark!
	if ride_mode == RideMode.BOAT and Vector2(hit.x - DOCK_POS.x, hit.z - DOCK_POS.z).length() < 3.4:
		_auto_walk_active = true
		_auto_walk_pos = Vector3(10.0, WATER_Y, 0.4)
		_auto_interact_target = {"kind": "boat_disembark", "reach": 2.2}
		_auto_walk_timeout = 8.0
		_show_tap_marker(Vector3(DOCK_POS.x, 0.08, DOCK_POS.z))
		SoundSynth.play_ui_tap()
		return

	_auto_walk_active = true
	_auto_walk_pos = hit
	_auto_interact_target = {}
	_auto_walk_timeout = 8.5
	var mh := WATER_Y + 0.06 if ride_mode == RideMode.BOAT else (get_terrain_height(hit.x, hit.z) + 0.07)
	_show_tap_marker(Vector3(hit.x, mh, hit.z))
	SoundSynth.play_ui_tap()

func _show_tap_marker(pos: Vector3) -> void:
	if tap_marker:
		tap_marker.position = pos
		tap_marker.scale = Vector3(1.0, 1.0, 1.0)
		tap_marker.visible = true
		_tap_marker_age = 0.0

func _execute_target(tgt: Dictionary) -> void:
	var kind := String(tgt.get("kind", ""))
	if kind == "plot":
		_interact_plot(int(tgt["idx"]))
	elif kind == "debris":
		_interact_debris(int(tgt["idx"]))
	elif kind == "dig_spot":
		_interact_dig_spot(int(tgt["idx"]))
	elif kind == "drift_bottle":
		_interact_bottle(int(tgt["idx"]))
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
		jump_vel = 2.6
		_set_override_props("")
		_spawn_vfx_burst("dust", player_root.position + Vector3(0, 0.08, 0), 6)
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
		_set_override_props("")
		_spawn_wake_ring(player_root.position)
		_spawn_vfx_burst("water", player_root.position + Vector3(0, 0.14, 0), 7)
		SoundSynth.play_splash()
		GameState.toast_requested.emit("解缆泛舟！轻点水面即可自动划过去，远离木栈道还能船上垂钓")
	elif kind == "boat_disembark":
		if ride_mode == RideMode.BOAT:
			perform_primary_action()
	elif kind == "dock_fish":
		GameState.active_tool = GameState.ToolType.FISHING_ROD
		_begin_fishing_3d(false)
		GameState.minigame_requested.emit("fishing", {"from_boat": false})
	elif kind == "stove":
		on_cooking_live_update("open", "")
		GameState.minigame_requested.emit("cooking", {})
	elif kind == "table":
		_sit_at_table()
	elif kind == "bench":
		_sit_on_bench()
	elif kind == "swing":
		_sit_on_swing()
	elif kind == "drying":
		_interact_drying()
	elif kind == "chicken":
		var fpos: Vector3 = tgt.get("feed_pos", player_root.position + Vector3(sin(hero_model.rotation.y), 0, cos(hero_model.rotation.y)))
		_interact_chicken(fpos)
	elif kind == "pond_feed":
		var fpos: Vector3 = tgt.get("feed_pos", DOCK_POS + Vector3(3.0, WATER_Y, 0.0))
		_interact_pond_feed(fpos)
	elif kind == "wind_chime":
		_interact_wind_chime()
	elif kind == "bamboo_fountain":
		_interact_bamboo_fountain()
	elif kind == "water_jar":
		var jp: Vector3 = tgt.get("jar_pos", WATER_JAR_1_POS)
		_interact_water_jar(jp)
	elif kind == "clothesline":
		_interact_clothesline()
	elif kind == "chicken_egg":
		if chicken_eggs_ready > 0:
			var qty := chicken_eggs_ready
			chicken_eggs_ready = 0
			_set_override_props("harvest_basket")
			_trigger_action("harvest", 0.90, chicken_egg_node.position)
			_spawn_vfx_burst("sparkle", chicken_egg_node.position + Vector3(0, 0.3, 0), 8)
			GameState.add_item("egg", qty)
			SoundSynth.play_rooster()
			GameState.toast_requested.emit("从草窝拾起了 %d 枚热乎乎的【土鸡蛋】！" % qty)
	elif kind == "duck_egg":
		if duck_eggs_ready > 0:
			var qty := duck_eggs_ready
			duck_eggs_ready = 0
			_set_override_props("harvest_basket")
			_trigger_action("harvest", 0.90, duck_egg_node.position)
			_spawn_vfx_burst("sparkle", duck_egg_node.position + Vector3(0, 0.3, 0), 8)
			GameState.add_item("duck_egg", qty)
			SoundSynth.play_duck()
			GameState.toast_requested.emit("从柳岸苇窝捡到了 %d 枚【青壳鸭蛋】！" % qty)
	elif kind == "npc":
		_interact_npc(tgt["data"])
	elif kind == "noticeboard":
		_set_override_props("")
		_trigger_action("read_board", 0.95, NOTICEBOARD_POS)
		SoundSynth.play_ui_tap()
		hub_requested.emit(0)
	elif kind == "farmhouse":
		if not _sleep_in_progress:
			_sleep_in_progress = true
			_set_override_props("")
			_trigger_action("door", 0.95, FARMHOUSE_DOOR_POS)
			SoundSynth.play_ui_tap()
			sleep_requested.emit()

func _resolve_land_move(cur_x: float, cur_z: float, cand_x: float, cand_z: float) -> Vector2:
	# Smooth tangent circle push-out so character glides naturally around table, trees & house!
	var nx := clampf(cand_x, -45.5, 45.5)
	var nz := clampf(cand_z, -45.5, 45.5)
	for _pass in range(2):
		for ob in obstacles:
			var dx := nx - ob.x
			var dz := nz - ob.y
			var dist := sqrt(dx * dx + dz * dz)
			if dist < ob.z:
				if dist < 0.001:
					dx = 0.0; dz = 1.0; dist = 1.0
				nx = ob.x + (dx / dist) * (ob.z + 0.01)
				nz = ob.y + (dz / dist) * (ob.z + 0.01)
	var on_dock := nx >= 5.6 and nx <= 9.6 and absf(nz + 0.4) <= 1.30
	var on_bridge := nx >= -6.2 and nx <= 2.4 and absf(nz + 22.2) <= 1.65
	if not on_dock and not on_bridge and get_terrain_height(nx, nz) < -0.18:
		# Slide along shoreline cleanly instead of hard freezing!
		var try_x := get_terrain_height(nx, cur_z) >= -0.18 or (nx >= 5.6 and nx <= 9.6 and absf(cur_z + 0.4) <= 1.30)
		var try_z := get_terrain_height(cur_x, nz) >= -0.18 or (cur_x >= 5.6 and cur_x <= 9.6 and absf(nz + 0.4) <= 1.30)
		if try_x:
			return Vector2(nx, cur_z)
		if try_z:
			return Vector2(cur_x, nz)
		return Vector2(cur_x, cur_z)
	return Vector2(nx, nz)

func _process(delta: float) -> void:
	_anim_t += delta
	var prev_action := action_timer
	if action_timer > 0.0:
		action_timer = maxf(0.0, action_timer - delta)
		if prev_action > 0.0 and action_timer <= 0.0:
			if (not fishing_active) and (not cooking_active) and ride_mode == RideMode.ON_FOOT:
				_set_override_props("")

	if _dismount_cooldown > 0.0:
		_dismount_cooldown = maxf(0.0, _dismount_cooldown - delta)
	if _chime_stamina_cd > 0.0:
		_chime_stamina_cd = maxf(0.0, _chime_stamina_cd - delta)
	if _wash_stamina_cd > 0.0:
		_wash_stamina_cd = maxf(0.0, _wash_stamina_cd - delta)
	if chicken_feed_timer > 0.0:
		chicken_feed_timer = maxf(0.0, chicken_feed_timer - delta)
	if pond_feed_timer > 0.0:
		pond_feed_timer = maxf(0.0, pond_feed_timer - delta)
	if _laundry_wave > 0.0:
		_laundry_wave = maxf(0.0, _laundry_wave - delta * 0.75)
	if decor_chime_boost > 0.0:
		decor_chime_boost = maxf(0.0, decor_chime_boost - delta * 0.42)
	if decor_fountain_kick > 0.0:
		decor_fountain_kick = maxf(0.0, decor_fountain_kick - delta * 0.85)
	if _hearth_flare > 0.0 and not cooking_active:
		_hearth_flare = maxf(0.0, _hearth_flare - delta * 1.4)
	elif _hearth_flare > 0.85 and cooking_active:
		_hearth_flare = lerpf(_hearth_flare, 0.85, clampf(delta * 2.5, 0.0, 1.0))

	_update_animals(delta)
	_update_player_and_animation(delta)
	_update_fishing_and_leap(delta)
	_update_plots(delta)
	_update_particles(delta)
	_day_night_acc += delta
	if _day_night_acc >= 0.25:
		_day_night_acc = 0.0
		_update_day_night_and_season(false)
	elif hearth_light and hearth_light.visible:
		var flk := sin(_anim_t * 13.0) * 0.14 + cos(_anim_t * 19.0) * 0.08
		hearth_light.light_energy = maxf(0.15, (0.55 + _hearth_flare * 1.65) + flk * (1.0 + _hearth_flare))
	_prompt_acc += delta
	if _prompt_acc >= 0.10:
		_prompt_acc = 0.0
		_update_proximity_prompt()
	_sync_camera_transform(clampf(delta * 9.5, 0.0, 1.0))

func _update_fishing_and_leap(delta: float) -> void:
	if fishing_active and fishing_bobber and fishing_line_mi:
		var bob_y := WATER_Y + 0.02 + sin(_anim_t * 3.2) * 0.028
		var bob_x := _fish_bobber_base.x
		var bob_z := _fish_bobber_base.z
		if fishing_phase == "bite" or fishing_phase == "reel":
			var yank := 1.0 if fishing_reeling else 0.55
			bob_x += sin(_anim_t * 14.0) * 0.14 * yank
			bob_z += cos(_anim_t * 11.5) * 0.16 * yank
			bob_y = WATER_Y - 0.03 + sin(_anim_t * 20.0) * 0.075
			_fish_splash_acc += delta
			if _fish_splash_acc >= (0.20 if fishing_reeling else 0.34):
				_fish_splash_acc = 0.0
				_spawn_wake_ring(Vector3(bob_x, WATER_Y, bob_z))
				_spawn_vfx_burst("water", Vector3(bob_x, WATER_Y + 0.12, bob_z), 4)
		fishing_bobber.position = Vector3(bob_x, bob_y, bob_z)
		fishing_bobber.rotation.z = sin(_anim_t * (12.0 if fishing_phase == "reel" else 2.5)) * (0.28 if fishing_phase == "reel" else 0.08)

		if rod_tip_marker and is_instance_valid(rod_tip_marker):
			var p0 := rod_tip_marker.global_position
			var p1 := fishing_bobber.global_position + Vector3(0.0, 0.14, 0.0)
			var diff := p1 - p0
			var dist := diff.length()
			if dist > 0.05:
				fishing_line_mi.visible = true
				var up_dir := diff / dist
				var ref_v := Vector3.UP if absf(up_dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
				var rx := up_dir.cross(ref_v).normalized()
				var rz := rx.cross(up_dir).normalized()
				fishing_line_mi.global_transform = Transform3D(Basis(rx, up_dir * dist, rz), (p0 + p1) * 0.5)

	if _leaping_fish and _leaping_fish.visible:
		_leap_t += delta * 1.35
		if _leap_t >= 1.0:
			_leaping_fish.visible = false
			_spawn_vfx_burst("sparkle", _leap_end, 10)
		else:
			var prev := _leaping_fish.position
			var cur := _leap_start.lerp(_leap_end, _leap_t)
			cur.y += sin(_leap_t * PI) * 2.15
			_leaping_fish.position = cur
			var v := cur - prev
			if v.length() > 0.002:
				_leaping_fish.look_at(cur + v, Vector3.UP)
			var kt := _leaping_fish.find_child("TailPivot", true, false) as Node3D
			if kt:
				kt.rotation.y = sin(_anim_t * 28.0) * 0.55

func _update_player_and_animation(delta: float) -> void:
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var inp := joy_input if joy_input.length() > 0.06 else kb
	if inp.length() > 1.0:
		inp = inp.normalized()

	var is_seated := (ride_mode == RideMode.SWING or ride_mode == RideMode.BENCH or ride_mode == RideMode.TABLE_SEAT)
	if is_seated:
		# Moving joystick or WASD stands up smoothly from any seat!
		if inp.length() > 0.24 and _dismount_cooldown <= 0.0:
			_stand_up_from_seat(true)
			is_seated = false
		else:
			_seat_regen_acc += delta
			if _seat_regen_acc >= 1.0:
				_seat_regen_acc -= 1.0
				var regen := 4.5 if ride_mode == RideMode.SWING else ((7.5 if GameState.has_decor("grape_trellis") else 4.0) if ride_mode == RideMode.BENCH else 3.5)
				if GameState.stamina < GameState.max_stamina:
					GameState.restore_stamina(regen)

	var move_dir := Vector3.ZERO
	var move_mag := 0.0

	if not is_seated and not fishing_active and not cooking_active and not _sleep_in_progress:
		if inp.length() > 0.06:
			cancel_auto_walk()
			var cam_fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw)).normalized()
			var cam_right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw)).normalized()
			move_dir = (cam_right * inp.x - cam_fwd * inp.y)
			move_mag = clampf(move_dir.length(), 0.0, 1.0)
		elif _auto_walk_active:
			_auto_walk_timeout -= delta
			if _auto_walk_timeout <= 0.0:
				cancel_auto_walk()
			else:
				if not _auto_interact_target.is_empty() and String(_auto_interact_target.get("kind", "")) == "cat":
					_auto_walk_pos = cat_node.position
				var diff := _auto_walk_pos - player_root.position
				diff.y = 0.0
				var d := diff.length()
				var reach := float(_auto_interact_target.get("reach", 0.35)) if not _auto_interact_target.is_empty() else 0.35
				if d <= reach:
					var pending := _auto_interact_target
					cancel_auto_walk()
					if not pending.is_empty():
						_execute_target(pending)
				else:
					move_dir = diff / d
					move_mag = clampf(d / 1.1, 0.35, 1.0)

	var moving := move_mag > 0.06
	if moving:
		move_dir = move_dir.normalized()
		_idle_time = 0.0

	# Jump physics + landing footstep foley
	var was_in_air := jump_y > 0.02
	if (not is_seated) and (jump_y > 0.0 or jump_vel > 0.0):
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

	var spd := (4.8 * move_mag) if ride_mode == RideMode.ON_FOOT else ((10.0 * move_mag) if ride_mode == RideMode.SCOOTER else (5.0 * move_mag))
	var yaw_diff := 0.0
	if moving and not is_seated:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		if ride_mode == RideMode.ON_FOOT:
			yaw_diff = angle_difference(hero_model.rotation.y, target_yaw)
			hero_model.rotation.y = lerp_angle(hero_model.rotation.y, target_yaw, delta * 13.0)
		else:
			yaw_diff = angle_difference(player_root.rotation.y, target_yaw)
			player_root.rotation.y = lerp_angle(player_root.rotation.y, target_yaw, delta * 8.0)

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
				_spawn_vfx_burst("water", player_root.position + Vector3(0.0, 0.14, 0.0), 4)
		else:
			var resolved := _resolve_land_move(player_root.position.x, player_root.position.z, cand_x, cand_z)
			player_root.position.x = resolved.x
			player_root.position.z = resolved.y
		walk_phase += delta * ((11.2 * maxf(0.55, move_mag)) if ride_mode == RideMode.ON_FOOT else 7.0)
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
				if move_mag > 0.72 and not on_stone:
					_spawn_vfx_burst("dust", Vector3(px_s, gh_s + 0.06, pz_s), 2)
		elif ride_mode == RideMode.SCOOTER and move_mag > 0.55:
			_wake_acc += delta
			if _wake_acc > 0.22:
				_wake_acc = 0.0
				var back := Vector3(-sin(player_root.rotation.y), 0.0, -cos(player_root.rotation.y)) * 0.72
				_spawn_vfx_burst("dust", player_root.position + back + Vector3(0, 0.10, 0), 2)
	else:
		walk_phase = lerpf(walk_phase, 0.0, delta * 8.0)
		_step_idx = 0
		_oar_audio_acc = 0.55

	# Smooth lean/bank on scooter curves & exact surface/seat placement!
	var desired_bank := clampf(-yaw_diff * 0.34, -0.24, 0.24) if (ride_mode == RideMode.SCOOTER and moving) else 0.0
	_turn_bank = lerpf(_turn_bank, desired_bank, clampf(delta * 7.5, 0.0, 1.0))

	if ride_mode == RideMode.SWING and _swing_seat_anchor:
		player_root.global_position = _swing_seat_anchor.global_position
		player_root.global_basis = _swing_seat_anchor.global_transform.basis.orthonormalized()
	elif ride_mode == RideMode.BENCH:
		player_root.position = Vector3(BENCH_POS.x, 0.08, BENCH_POS.z)
		player_root.rotation = Vector3.ZERO
	elif ride_mode == RideMode.TABLE_SEAT:
		player_root.position = Vector3(_active_stool_pos.x, -0.05, _active_stool_pos.z)
		player_root.rotation = Vector3.ZERO
	elif ride_mode == RideMode.BOAT:
		player_root.rotation.z = lerpf(player_root.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
		player_root.position.y = WATER_Y + sin(_anim_t * 2.5) * 0.045
		boat_node.rotation.z = sin(_anim_t * 2.2) * 0.045 + clampf(-yaw_diff * 0.14, -0.10, 0.10)
	else:
		player_root.rotation.z = _turn_bank if ride_mode == RideMode.SCOOTER else lerpf(player_root.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
		var px := player_root.position.x
		var pz := player_root.position.z
		var ground := get_terrain_height(px, pz)
		if px >= 5.6 and px <= 9.6 and absf(pz + 0.4) <= 1.30:
			ground = maxf(ground, 0.02)
		if px >= -6.2 and px <= 2.4 and absf(pz + 22.2) <= 1.65:
			var bt := clampf((px + 6.2) / 8.6, 0.0, 1.0)
			ground = maxf(ground, sin(bt * PI) * 1.28)
		player_root.position.y = ground + jump_y

	# Expressive Full-Body Character Animation (17 Actions + 3 Seated Modes + Live Fishing/Cooking + Living Idle!)
	var sm := clampf(delta * 14.0, 0.0, 1.0)
	var t_pos_y := 0.56
	var t_rot := Vector3.ZERO
	var h_rot := Vector3.ZERO
	var al_rot := Vector3.ZERO
	var ar_rot := Vector3.ZERO
	var ll_rot := Vector3.ZERO
	var lr_rot := Vector3.ZERO

	if ride_mode == RideMode.SCOOTER:
		var steer := clampf(yaw_diff * 0.35, -0.25, 0.25)
		al_rot = Vector3(-0.88 - steer * 0.25, 0.0, -0.14)
		ar_rot = Vector3(-0.88 + steer * 0.25, 0.0,  0.14)
		ll_rot = Vector3(-1.05, 0.0, 0.0)
		lr_rot = Vector3(-1.05, 0.0, 0.0)
		t_pos_y = 0.56 + sin(_anim_t * 18.0) * (0.014 if moving else 0.004)
		t_rot = Vector3(0.14 if moving else 0.05, 0.0, _turn_bank * 0.55)
		h_rot = Vector3(-0.06, clampf(yaw_diff * 0.42, -0.38, 0.38), 0.0)
	elif ride_mode == RideMode.BOAT:
		ll_rot = Vector3(-1.26, 0.0, 0.0)
		lr_rot = Vector3(-1.26, 0.0, 0.0)
		if fishing_active:
			t_pos_y = 0.55
			if fishing_reeling:
				var tug := sin(_anim_t * 11.0)
				t_rot = Vector3(-0.22, tug * 0.12, 0.0)
				ar_rot = Vector3(-1.32 + tug * 0.16, 0.0, 0.14)
				al_rot = Vector3(-1.14 + tug * 0.12, 0.24, -0.18)
				h_rot = Vector3(-0.08, tug * 0.08, 0.0)
			else:
				var br := sin(_anim_t * 2.2)
				t_rot = Vector3(0.06, 0.0, 0.0)
				ar_rot = Vector3(-0.88 + br * 0.05, 0.0, 0.08)
				al_rot = Vector3(-0.52, 0.20, -0.12)
				h_rot = Vector3(0.10, sin(_anim_t * 0.9) * 0.10, 0.0)
		else:
			var row_freq := 5.2 if moving else 1.4
			var row_amp := 1.0 if moving else 0.16
			var row_ph := _anim_t * row_freq
			var pull := sin(row_ph) * row_amp
			var dip := cos(row_ph) * row_amp
			t_pos_y = 0.54
			t_rot = Vector3(-0.08 + pull * 0.24, 0.0, 0.0)
			h_rot = Vector3(0.06 - pull * 0.10, sin(_anim_t * 0.8) * 0.12, 0.0)
			al_rot = Vector3(-0.72 + pull * 0.48, 0.0, -0.22 - dip * 0.08)
			ar_rot = Vector3(-0.72 + pull * 0.48, 0.0,  0.22 + dip * 0.08)
			if boat_oar_l and boat_oar_r:
				var sweep := sin(row_ph) * (0.44 if moving else 0.06)
				var oar_dip := cos(row_ph) * (0.16 if moving else 0.02)
				boat_oar_r.rotation.y = lerpf(boat_oar_r.rotation.y,  sweep, sm)
				boat_oar_l.rotation.y = lerpf(boat_oar_l.rotation.y, -sweep, sm)
				boat_oar_r.rotation.z = lerpf(boat_oar_r.rotation.z, -oar_dip, sm)
				boat_oar_l.rotation.z = lerpf(boat_oar_l.rotation.z,  oar_dip, sm)
	elif ride_mode == RideMode.SWING:
		# Seated on swinging wooden plank, gripping twin hemp ropes & pumping legs smoothly!
		var pump := -1.16 - clampf(_swing_angle * 1.15, -0.52, 0.52)
		t_pos_y = 0.55
		t_rot = Vector3(-0.14 - _swing_angle * 0.28, 0.0, sin(_anim_t * 1.4) * 0.04)
		h_rot = Vector3(0.04 - _swing_angle * 0.25, sin(_anim_t * 0.9) * 0.18, sin(_anim_t * 1.2) * 0.06)
		al_rot = Vector3(-1.12, 0.0, -0.54)
		ar_rot = Vector3(-1.12, 0.0,  0.54)
		ll_rot = Vector3(pump, 0.0, -0.05)
		lr_rot = Vector3(pump - sin(_anim_t * 2.8) * 0.06, 0.0, 0.05)
	elif ride_mode == RideMode.BENCH:
		# Seated comfortably on carved stone bench under grape pergola, sipping tea & admiring lotus pond!
		var foot_sw := sin(_anim_t * 2.1) * 0.09
		t_pos_y = 0.55 + sin(_anim_t * 2.0) * 0.008
		ll_rot = Vector3(-1.30 + foot_sw, 0.0, -0.06)
		lr_rot = Vector3(-1.30 - foot_sw, 0.0,  0.06)
		if action_timer > 0.0 and action_kind == "sip_tea":
			var p := clampf(1.0 - (action_timer / maxf(action_dur, 0.01)), 0.0, 1.0)
			var env := sin(p * PI)
			t_rot = Vector3(-0.04 * env, 0.0, 0.03 * env)
			ar_rot = Vector3(lerpf(-0.62, -1.48, env), -0.30 * env, 0.10)
			al_rot = Vector3(-0.24, 0.0, -0.16)
			h_rot = Vector3(-0.06 * env + sin(p * PI * 2.0) * 0.08, 0.0, 0.06 * env)
		else:
			t_rot = Vector3(-0.04, sin(_anim_t * 0.6) * 0.05, 0.0)
			al_rot = Vector3(-0.24, 0.0, -0.18)
			ar_rot = Vector3(-0.62, -0.18, 0.08)
			h_rot = Vector3(0.04 + sin(_anim_t * 0.9) * 0.05, sin(_anim_t * 0.55) * 0.34, sin(_anim_t * 0.7) * 0.05)
	elif ride_mode == RideMode.TABLE_SEAT:
		# Seated on carved stone drum stool at the stone table savoring watermelon & cooked dishes!
		t_pos_y = 0.55
		ll_rot = Vector3(-1.28, 0.0, -0.08)
		lr_rot = Vector3(-1.28, 0.0,  0.08)
		if action_timer > 0.0 and action_kind == "eat":
			var p := clampf(1.0 - (action_timer / maxf(action_dur, 0.01)), 0.0, 1.0)
			var env := sin(p * PI)
			var bite := sin(p * PI * 4.0)
			t_pos_y = 0.55 + absf(bite) * 0.025
			t_rot = Vector3(0.10 * env, 0.0, bite * 0.05)
			ar_rot = Vector3(lerpf(-0.68, -1.46, env) + bite * 0.22, -0.28 * env, 0.10)
			al_rot = Vector3(-0.48 * env - 0.20, 0.14, -0.10)
			h_rot = Vector3(0.14 * absf(bite), 0.0, bite * 0.09)
		else:
			t_rot = Vector3(0.05, sin(_anim_t * 0.8) * 0.04, 0.0)
			al_rot = Vector3(-0.45, 0.12, -0.10)
			ar_rot = Vector3(-0.68, -0.16, 0.08)
			h_rot = Vector3(0.10, sin(_anim_t * 0.65) * 0.22, 0.04)
	else:
		# Reset moored oars gently when not rowing
		if boat_oar_l and boat_oar_r:
			boat_oar_l.rotation.y = lerpf(boat_oar_l.rotation.y, 0.0, clampf(delta * 4.0, 0.0, 1.0))
			boat_oar_r.rotation.y = lerpf(boat_oar_r.rotation.y, 0.0, clampf(delta * 4.0, 0.0, 1.0))
			boat_oar_l.rotation.z = lerpf(boat_oar_l.rotation.z, 0.0, clampf(delta * 4.0, 0.0, 1.0))
			boat_oar_r.rotation.z = lerpf(boat_oar_r.rotation.z, 0.0, clampf(delta * 4.0, 0.0, 1.0))

		if action_timer > 0.0:
			var p := clampf(1.0 - (action_timer / maxf(action_dur, 0.01)), 0.0, 1.0)
			var env := sin(p * PI)
			_action_vfx_acc += delta
			if action_kind == "hoe":
				var strike := sin(p * PI * 2.0)
				if p < 0.42:
					var u := p / 0.42
					t_pos_y = 0.56 + u * 0.03
					t_rot = Vector3(-0.18 * u, -0.14 * u, 0.0)
					ar_rot = Vector3(lerpf(-0.4, -2.25, u), 0.0, 0.14)
					al_rot = Vector3(lerpf(-0.3, -1.85, u), 0.0, -0.14)
					h_rot = Vector3(-0.12 * u, 0.0, 0.0)
				else:
					var u := clampf((p - 0.42) / 0.58, 0.0, 1.0)
					var hit := sin(u * PI)
					t_pos_y = 0.56 - hit * 0.10
					t_rot = Vector3(0.42 * hit, 0.16 * hit, 0.0)
					ar_rot = Vector3(lerpf(-2.25, -0.35, minf(1.0, u * 1.65)), 0.0, 0.10)
					al_rot = Vector3(lerpf(-1.85, -0.45, minf(1.0, u * 1.65)), 0.0, -0.10)
					h_rot = Vector3(0.24 * hit, 0.0, 0.0)
				ll_rot = Vector3(-0.18 * env, 0.0, 0.0)
				lr_rot = Vector3( 0.24 * env + strike * 0.05, 0.0, 0.0)
			elif action_kind == "water":
				var sweep := sin(p * PI * 3.0)
				t_pos_y = 0.56 - env * 0.05
				t_rot = Vector3(0.26 * env, sweep * 0.18, 0.0)
				ar_rot = Vector3(-1.05 * env, sweep * 0.34, 0.12 + sweep * 0.12)
				al_rot = Vector3( 0.22 * env, 0.0, -0.20)
				h_rot = Vector3(0.22 * env, sweep * 0.16, 0.0)
				ll_rot = Vector3(-0.12 * env, 0.0, 0.0)
				lr_rot = Vector3( 0.14 * env, 0.0, 0.0)
				if _action_vfx_acc >= 0.14 and p > 0.12 and p < 0.88:
					_action_vfx_acc = 0.0
					var spout_p := player_root.position + Vector3(sin(hero_model.rotation.y) * 0.72, 0.78, cos(hero_model.rotation.y) * 0.72)
					_spawn_vfx_burst("water", spout_p.lerp(action_pos + Vector3(0, 0.35, 0), 0.45), 3)
			elif action_kind == "seed" or action_kind == "scatter_feed":
				var sc_sw := sin(p * PI * 4.5)
				t_pos_y = 0.56 - env * 0.04
				t_rot = Vector3(0.18 * env, sc_sw * 0.20, 0.0)
				al_rot = Vector3(-0.76 * env, 0.28, -0.10)
				ar_rot = Vector3(-0.92 * env + sc_sw * 0.24, sc_sw * 0.52, 0.26)
				h_rot = Vector3(0.20 * env, sc_sw * 0.14, 0.0)
				if _action_vfx_acc >= 0.16 and p < 0.85:
					_action_vfx_acc = 0.0
					_spawn_vfx_burst("seed", action_pos + Vector3(0, 0.38, 0), 4)
			elif action_kind == "toss_pond":
				if p < 0.38:
					var u := p / 0.38
					t_rot = Vector3(-0.14 * u, 0.32 * u, 0.0)
					ar_rot = Vector3(lerpf(-0.4, -2.15, u), 0.0, 0.24)
					al_rot = Vector3(-0.62 * u, 0.22, -0.10)
				else:
					var u := clampf((p - 0.38) / 0.62, 0.0, 1.0)
					var fl := sin(u * PI)
					t_rot = Vector3(0.26 * fl, -0.22 * fl, 0.0)
					ar_rot = Vector3(lerpf(-2.15, -0.65, minf(1.0, u * 1.7)), -0.18 * fl, 0.12)
					al_rot = Vector3(-0.45 * (1.0 - u), 0.16, -0.10)
					h_rot = Vector3(0.14 * fl, 0.0, 0.0)
			elif action_kind == "harvest":
				var sq := sin(clampf(p * 1.45, 0.0, 1.0) * PI)
				var lift := sin(clampf((p - 0.52) / 0.48, 0.0, 1.0) * PI)
				t_pos_y = 0.56 - sq * 0.20 + lift * 0.04
				t_rot = Vector3(sq * 0.46 - lift * 0.08, 0.0, 0.0)
				ll_rot = Vector3(-sq * 0.58, 0.0, 0.0)
				lr_rot = Vector3(-sq * 0.52, 0.0, 0.0)
				al_rot = Vector3(-sq * 0.85 - lift * 1.25, 0.0, -0.14 - lift * 0.16)
				ar_rot = Vector3(-sq * 0.90 - lift * 1.30, 0.0,  0.14 + lift * 0.16)
				h_rot = Vector3(sq * 0.24 - lift * 0.16, 0.0, 0.0)
			elif action_kind == "pet_cat":
				var stroke := sin(p * PI * 5.0)
				t_pos_y = 0.56 - env * 0.23
				t_rot = Vector3(0.46 * env, 0.0, stroke * 0.04)
				ll_rot = Vector3(-0.62 * env, 0.0, 0.0)
				lr_rot = Vector3(-0.56 * env, 0.0, 0.0)
				al_rot = Vector3(-0.35 * env, 0.0, -0.16)
				ar_rot = Vector3(-0.98 * env + stroke * 0.14, stroke * 0.32, 0.10)
				h_rot = Vector3(0.28 * env, stroke * 0.08, stroke * 0.08)
				if _action_vfx_acc >= 0.28 and p > 0.15 and p < 0.85:
					_action_vfx_acc = 0.0
					_spawn_vfx_burst("heart", cat_node.position + Vector3(0, 0.56, 0), 2)
			elif action_kind == "feed_cat":
				var offer := sin(p * PI * 2.0)
				t_pos_y = 0.56 - env * 0.24
				t_rot = Vector3(0.48 * env, 0.0, 0.04 * env)
				ll_rot = Vector3(-0.64 * env, 0.0, 0.0)
				lr_rot = Vector3(-0.56 * env, 0.0, 0.0)
				al_rot = Vector3(-0.42 * env, 0.0, -0.14)
				ar_rot = Vector3(-1.18 * env + offer * 0.18, -0.15 * env, 0.08)
				h_rot = Vector3(0.26 * env, 0.0, 0.14 * env)
				if _action_vfx_acc >= 0.26 and p > 0.18 and p < 0.85:
					_action_vfx_acc = 0.0
					_spawn_vfx_burst("heart", cat_node.position + Vector3(0, 0.62, 0), 3)
			elif action_kind == "eat":
				var bite := sin(p * PI * 4.0)
				t_pos_y = 0.56 + absf(bite) * 0.03
				t_rot = Vector3(0.06 * env, 0.0, bite * 0.05)
				ar_rot = Vector3(-1.35 * env + bite * 0.28, -0.25 * env, 0.12)
				al_rot = Vector3(-0.35 * env, 0.0, -0.10)
				h_rot = Vector3(0.14 * absf(bite), 0.0, bite * 0.10)
			elif action_kind == "cook":
				var stir := sin(p * PI * 6.0)
				var stir2 := cos(p * PI * 6.0)
				t_pos_y = 0.56 + absf(stir) * 0.025
				t_rot = Vector3(0.20 * env, stir * 0.14, stir2 * 0.05)
				ar_rot = Vector3(-1.05 * env + stir * 0.26, stir2 * 0.34, 0.18)
				al_rot = Vector3(-0.72 * env, 0.18, -0.16)
				h_rot = Vector3(0.18 * env, stir * 0.10, 0.0)
				if _action_vfx_acc >= 0.22:
					_action_vfx_acc = 0.0
					_spawn_steam_puff(WOK_WORLD_POS + Vector3(0, 0.12, 0), 1.05, Color(0.99, 0.96, 0.88, 0.44))
			elif action_kind == "wok_toss":
				# Dramatic sizzling wok toss & flame flourish!
				var snap := sin(p * PI * 2.0)
				t_pos_y = 0.56 + env * 0.05
				t_rot = Vector3(-0.14 * env + 0.26 * (1.0 - env), snap * 0.22, 0.0)
				ar_rot = Vector3(-1.95 * env - 0.55 * (1.0 - env), snap * 0.40, 0.24)
				al_rot = Vector3(-1.35 * env - 0.40 * (1.0 - env), 0.22, -0.18)
				h_rot = Vector3(-0.12 * env, snap * 0.12, 0.0)
				ll_rot = Vector3(-0.16 * env, 0.0, 0.0)
				lr_rot = Vector3( 0.18 * env, 0.0, 0.0)
			elif action_kind == "fish":
				if p < 0.36:
					var u := p / 0.36
					t_rot = Vector3(-0.22 * u, 0.24 * u, 0.0)
					ar_rot = Vector3(lerpf(-0.5, -2.55, u), 0.0, 0.22)
					al_rot = Vector3(-0.45 * u, 0.0, -0.18)
					h_rot = Vector3(-0.14 * u, 0.0, 0.0)
				else:
					var u := clampf((p - 0.36) / 0.64, 0.0, 1.0)
					var whip := sin(u * PI)
					t_rot = Vector3(0.28 * whip, -0.18 * whip, 0.0)
					ar_rot = Vector3(lerpf(-2.55, -0.86, minf(1.0, u * 1.9)), 0.0, 0.12)
					al_rot = Vector3(0.25 * whip, 0.0, -0.22)
					h_rot = Vector3(0.12 * whip, 0.0, 0.0)
			elif action_kind == "reach_up":
				var sw := sin(p * PI * 4.0)
				t_pos_y = 0.56 + env * 0.045
				t_rot = Vector3(-0.10 * env, 0.0, -0.06 * env)
				ar_rot = Vector3(-2.55 * env, 0.0, 0.24 * env + sw * 0.22)
				al_rot = Vector3(-0.32 * env, 0.0, -0.14)
				h_rot = Vector3(-0.28 * env, sw * 0.08, 0.08 * env)
			elif action_kind == "wash_face":
				if p < 0.45:
					var u := sin((p / 0.45) * PI * 0.5)
					t_pos_y = 0.56 - u * 0.18
					t_rot = Vector3(0.48 * u, 0.0, 0.0)
					ll_rot = Vector3(-0.45 * u, 0.0, 0.0)
					lr_rot = Vector3(-0.42 * u, 0.0, 0.0)
					al_rot = Vector3(-1.05 * u, 0.18 * u, -0.08)
					ar_rot = Vector3(-1.05 * u, -0.18 * u, 0.08)
					h_rot = Vector3(0.26 * u, 0.0, 0.0)
				else:
					var u := clampf((p - 0.45) / 0.55, 0.0, 1.0)
					var spl := sin(u * PI)
					t_pos_y = 0.56 - 0.08 * (1.0 - u)
					t_rot = Vector3(0.16 * (1.0 - u) - 0.08 * spl, 0.0, 0.0)
					al_rot = Vector3(-1.55 * spl, 0.28 * spl, -0.08)
					ar_rot = Vector3(-1.55 * spl, -0.28 * spl, 0.08)
					h_rot = Vector3(-0.14 * spl, sin(u * PI * 4.0) * 0.22, 0.0)
			elif action_kind == "scoop_water":
				var dip := sin(p * PI)
				t_pos_y = 0.56 - dip * 0.12
				t_rot = Vector3(0.36 * dip, 0.12 * dip, 0.0)
				ar_rot = Vector3(-1.25 * dip, 0.0, 0.14)
				al_rot = Vector3(0.20 * dip, 0.0, -0.18)
				h_rot = Vector3(0.24 * dip, 0.0, 0.0)
			elif action_kind == "spread_dry":
				var sw := sin(p * PI * 4.0)
				t_pos_y = 0.56 - env * 0.03
				t_rot = Vector3(0.14 * env, sw * 0.14, 0.0)
				al_rot = Vector3(-1.12 * env, 0.18 + sw * 0.20, -0.12)
				ar_rot = Vector3(-1.12 * env, -0.18 + sw * 0.20, 0.12)
				h_rot = Vector3(0.16 * env, sw * 0.10, 0.0)
			elif action_kind == "read_board":
				t_pos_y = 0.56
				t_rot = Vector3(-0.04 * env, 0.0, 0.04 * env)
				ar_rot = Vector3(-1.55 * env, -0.22 * env, 0.14)
				al_rot = Vector3(-0.35 * env, 0.15 * env, -0.10)
				h_rot = Vector3(-0.22 * env, sin(p * PI * 2.0) * 0.18, 0.08 * env)
			elif action_kind == "give_gift":
				t_pos_y = 0.56 - env * 0.04
				t_rot = Vector3(0.22 * env, 0.0, 0.0)
				al_rot = Vector3(-1.22 * env, 0.26 * env, -0.10)
				ar_rot = Vector3(-1.22 * env, -0.26 * env, 0.10)
				h_rot = Vector3(0.20 * env, 0.0, 0.0)
			elif action_kind == "door":
				var kn := sin(p * PI * 4.0)
				t_pos_y = 0.56
				t_rot = Vector3(0.10 * env, 0.0, 0.0)
				ar_rot = Vector3(-1.42 * env + kn * 0.18, -0.12 * env, 0.10)
				al_rot = Vector3(-0.18 * env, 0.0, -0.10)
				h_rot = Vector3(-0.08 * env, 0.0, 0.06 * env)
			elif action_kind == "stretch":
				t_pos_y = 0.56 + env * 0.055
				t_rot = Vector3(-0.18 * env, 0.0, sin(p * PI * 2.0) * 0.06)
				al_rot = Vector3(-2.78 * env, 0.0, -0.34 * env)
				ar_rot = Vector3(-2.78 * env, 0.0,  0.34 * env)
				h_rot = Vector3(-0.22 * env, 0.0, sin(p * PI * 2.0) * 0.10)
			elif action_kind == "celebrate":
				var hop_w := absf(sin(p * PI * 3.0))
				t_pos_y = 0.56 + hop_w * 0.06
				t_rot = Vector3(-0.10 * env, sin(p * PI * 3.0) * 0.14, 0.0)
				al_rot = Vector3(-2.55 * env, 0.0, -0.42 * env)
				ar_rot = Vector3(-2.55 * env, 0.0,  0.42 * env)
				h_rot = Vector3(-0.18 * env, sin(p * PI * 2.0) * 0.14, 0.0)
			else:
				# "talk": warm friendly greeting wave & happy nod!
				var wv := sin(p * PI * 5.0)
				t_pos_y = 0.56 + absf(wv) * 0.02
				t_rot = Vector3(0.05 * env, 0.0, -0.06 * env)
				ar_rot = Vector3(-2.30 * env, 0.0, 0.38 * env + wv * 0.34)
				al_rot = Vector3(-0.12 * env, 0.0, -0.12)
				h_rot = Vector3(0.08 * sin(p * PI * 2.0), 0.0, 0.10 * env)
		elif fishing_active:
			# Continuous live dock-fishing stance holding the bamboo rod taut over the pond!
			if fishing_reeling:
				var tug := sin(_anim_t * 11.0)
				t_pos_y = 0.55 - absf(tug) * 0.03
				t_rot = Vector3(-0.14, tug * 0.12, 0.0)
				ar_rot = Vector3(-1.12 + tug * 0.14, 0.0, 0.10)
				al_rot = Vector3(-0.98 + tug * 0.12, 0.24, -0.16)
				ll_rot = Vector3(-0.20, 0.0, 0.0)
				lr_rot = Vector3( 0.22, 0.0, 0.0)
				h_rot = Vector3(-0.04, tug * 0.08, 0.0)
			else:
				var br := sin(_anim_t * 2.2)
				var alert_b := absf(sin(_anim_t * 10.0)) * 0.04 if fishing_phase == "bite" else 0.0
				t_pos_y = 0.56 + br * 0.012 + alert_b
				t_rot = Vector3(0.06, 0.0, 0.0)
				ar_rot = Vector3(-0.88 + br * 0.05 - alert_b * 2.5, 0.0, 0.08)
				al_rot = Vector3(-0.56, 0.20, -0.10)
				h_rot = Vector3(0.10, sin(_anim_t * 0.8) * 0.08, 0.0)
		elif cooking_active:
			# Continuous live brick-stove simmering stance with cast-iron wok spatula!
			var stir := sin(_anim_t * 5.2)
			var stir2 := cos(_anim_t * 5.2)
			t_pos_y = 0.56 + absf(stir) * 0.02
			t_rot = Vector3(0.16, stir * 0.10, stir2 * 0.03)
			ar_rot = Vector3(-1.02 + stir * 0.18, stir2 * 0.26, 0.16)
			al_rot = Vector3(-0.66, 0.18, -0.14)
			h_rot = Vector3(0.16, stir * 0.08, 0.0)
		elif jump_y > 0.04:
			t_pos_y = 0.58
			t_rot = Vector3(-0.10, 0.0, 0.0)
			h_rot = Vector3(-0.14, 0.0, 0.0)
			al_rot = Vector3(-1.35, 0.0, -0.35)
			ar_rot = Vector3(-1.35, 0.0,  0.35)
			ll_rot = Vector3(-0.55, 0.0, 0.0)
			lr_rot = Vector3( 0.42, 0.0, 0.0)
		elif moving:
			var sw := sin(walk_phase) * clampf(0.55 + move_mag * 0.28, 0.45, 0.85)
			var bounce := absf(sin(walk_phase))
			t_pos_y = 0.56 + bounce * 0.055 * move_mag
			t_rot = Vector3(0.11 * move_mag, -sw * 0.16, sw * 0.075)
			h_rot = Vector3(-0.04 * move_mag + bounce * 0.05, sw * 0.06, -sw * 0.04)
			ll_rot = Vector3( sw, 0.0, 0.0)
			lr_rot = Vector3(-sw, 0.0, 0.0)
			al_rot = Vector3(-sw * 0.92, 0.0, -0.10)
			ar_rot = Vector3( sw * 0.92, 0.0,  0.10)
		else:
			# Living breathing Idle + autonomous straw-hat brim adjustment + curious head turns!
			_idle_time += delta
			if _idle_hat_t > 0.0:
				_idle_hat_t = maxf(0.0, _idle_hat_t - delta)
			elif _idle_time >= 6.8:
				_idle_time = 0.0
				_idle_hat_t = 1.65
			var br := sin(_anim_t * 2.2)
			t_pos_y = 0.56 + br * 0.012
			t_rot = Vector3(br * 0.022, sin(_anim_t * 0.65) * 0.04, 0.0)
			al_rot = Vector3(br * 0.04, 0.0, -0.07 - br * 0.025)
			if _idle_hat_t > 0.0:
				var hp := sin((1.0 - _idle_hat_t / 1.65) * PI)
				ar_rot = Vector3(-2.15 * hp, -0.18 * hp, 0.24 * hp)
				h_rot = Vector3(-0.06 * hp, sin(_anim_t * 1.4) * 0.12, 0.10 * hp)
			else:
				ar_rot = Vector3(-br * 0.04, 0.0,  0.07 + br * 0.025)
				var look_yaw := sin(_anim_t * 0.55) * 0.24
				var look_pitch := sin(_anim_t * 0.9) * 0.05
				if cat_node and cat_node.position.distance_to(player_root.position) < 3.6:
					var dc := cat_node.position - player_root.position
					look_yaw = clampf(angle_difference(hero_model.rotation.y, atan2(dc.x, dc.z)), -0.65, 0.65)
					look_pitch = 0.22
				h_rot = Vector3(look_pitch, look_yaw, sin(_anim_t * 0.7) * 0.05)

	if hero_torso:
		hero_torso.position.y = lerpf(hero_torso.position.y, t_pos_y, sm)
		hero_torso.rotation = hero_torso.rotation.lerp(t_rot, sm)
	if hero_head:
		hero_head.rotation = hero_head.rotation.lerp(h_rot, sm)
	if hero_arm_l and hero_arm_r and hero_leg_l and hero_leg_r:
		hero_arm_l.rotation = hero_arm_l.rotation.lerp(al_rot, sm)
		hero_arm_r.rotation = hero_arm_r.rotation.lerp(ar_rot, sm)
		hero_leg_l.rotation = hero_leg_l.rotation.lerp(ll_rot, sm)
		hero_leg_r.rotation = hero_leg_r.rotation.lerp(lr_rot, sm)

func _update_plots(delta: float) -> void:
	var auto_irr := GameState.has_decor("bamboo_fountain")
	for i in range(8):
		var st: Dictionary = GameState.plot_states[i]
		var vis: Dictionary = plot_visuals[i]
		var cid := String(st["crop"])
		var is_weedy := bool(st.get("weedy", false))

		if vis.has("weeds"):
			(vis["weeds"] as Node3D).visible = is_weedy

		if cid != "" and not is_weedy:
			var is_wet := bool(st["watered"]) or auto_irr or (GameState.weather == "rain" and GameState.season_idx != 3)
			if is_wet and not bool(st["watered"]):
				st["watered"] = true
			if float(st["progress"]) < 1.0:
				var gsec := float(GameState.CROPS.get(cid, {"grow_sec": 28.0})["grow_sec"])
				var gmult := GameState.get_crop_grow_multiplier(cid, is_wet)
				var prev_p := float(st["progress"])
				st["progress"] = minf(1.0, prev_p + (delta / gsec) * gmult)
				if prev_p < 1.0 and float(st["progress"]) >= 1.0:
					if GameState.try_roll_golden_mutation(st):
						SoundSynth.play_chime()
						GameState.toast_requested.emit("★ 奇遇！第 %d 块菜畦竟结出了「金星巨型%s」！快去采摘！" % [i + 1, GameState.get_item_name(cid)])

		var soil: MeshInstance3D = vis["soil"]
		var wet := (not is_weedy) and (bool(st["watered"]) or auto_irr or (GameState.weather == "rain" and GameState.season_idx != 3))
		soil.material_override = mat_lib.soil_wet_mat if wet else mat_lib.soil_dry_mat

		if String(vis["rendered_crop"]) != cid:
			_rebuild_plot_crop_meshes(i, cid)

		if plot_bounce[i] > 0.0:
			plot_bounce[i] = maxf(0.0, plot_bounce[i] - delta * 2.2)

		var holder: Node3D = vis["holder"]
		var badge: Node3D = vis["badge"]
		var gold_aura: Node3D = vis.get("gold_aura")
		if cid != "":
			var prog := float(st["progress"])
			var is_gold := bool(st.get("golden", false)) and prog >= 1.0
			var sc := lerpf(0.32, 1.38 if is_gold else 1.06, prog)
			var b_phase := plot_bounce[i]
			var spring := sin(b_phase * PI * 3.0) * b_phase * 0.22
			holder.scale = Vector3(sc * (1.0 - spring * 0.45), sc * (1.0 + spring), sc * (1.0 - spring * 0.45))
			holder.rotation.z = sin(_anim_t * 2.1 + float(i) * 0.9) * (0.045 * prog)
			holder.rotation.x = cos(_anim_t * 1.7 + float(i) * 1.3) * (0.030 * prog)
			badge.visible = prog >= 1.0
			badge.position.y = (1.12 if is_gold else 0.88) + sin(_anim_t * 3.6 + float(i)) * 0.10
			var pulse := (1.30 if is_gold else 0.85) + sin(_anim_t * 5.0 + float(i)) * 0.22
			badge.scale = Vector3(pulse, pulse, pulse)
			if gold_aura:
				gold_aura.visible = is_gold
				if is_gold:
					gold_aura.rotation.y = _anim_t * 1.4 + float(i)
					var gs := 0.94 + sin(_anim_t * 4.2 + float(i)) * 0.08
					gold_aura.scale = Vector3(gs, 1.0, gs)
		else:
			holder.rotation = Vector3.ZERO
			badge.visible = false
			if gold_aura:
				gold_aura.visible = false

	# Animate Little White's expedition gift box, glowing dig-spot sparks & bobbing pond bottles!
	if cat_gift_halo and cat_gift_halo.visible:
		cat_gift_halo.position.y = 0.72 + sin(_anim_t * 4.2) * 0.08
		cat_gift_halo.rotation.y = _anim_t * 1.8

	for dsd in dig_spot_nodes:
		var sparks: Array = dsd["sparks"]
		for sk in range(sparks.size()):
			var sm: Node3D = sparks[sk]
			var ang := _anim_t * 2.2 + float(sk) * (TAU / 3.0)
			sm.position = Vector3(cos(ang) * 0.19, 0.28 + sin(_anim_t * 4.0 + float(sk) * 1.7) * 0.10, sin(ang) * 0.19)

	for btd in bottle_nodes:
		var bn: Node3D = btd["node"]
		var tilt: Node3D = btd["tilt"]
		var gl: Node3D = btd["glint"]
		var ph := float(btd["idx"]) * 1.9
		bn.position.y = WATER_Y + 0.06 + sin(_anim_t * 2.6 + ph) * 0.04
		tilt.rotation.z = 0.26 + sin(_anim_t * 2.1 + ph) * 0.14
		var gs := 0.92 + sin(_anim_t * 3.8 + ph) * 0.14
		gl.scale = Vector3(gs, 1.0, gs)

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

	var sm := clampf(delta * 10.0, 0.0, 1.0)

	# 1. Fully Articulated White Cat 小白 (4-Leg Trot + Woven Cat-Bed Napping + Joyful Pet/Feed Hop!)
	var cat_moving := false
	if cat_happy > 0.0:
		cat_happy = maxf(0.0, cat_happy - delta)
		cat_in_bed = false
		var hop := absf(sin(_anim_t * 11.0))
		cat_node.position.y = get_terrain_height(cat_node.position.x, cat_node.position.z) + hop * 0.24
		var d_hero := player_root.position - cat_node.position
		d_hero.y = 0.0
		if d_hero.length() > 0.1:
			cat_node.rotation.y = lerp_angle(cat_node.rotation.y, atan2(d_hero.x, d_hero.z), delta * 8.0)
	else:
		if cat_pause > 0.0:
			cat_pause -= delta
		else:
			cat_in_bed = false
			var diff := cat_target - cat_node.position
			diff.y = 0.0
			if diff.length() < 0.28:
				if GameState.has_decor("cat_bed") and cat_node.position.distance_to(CAT_BED_POS) < 0.45:
					cat_in_bed = true
					cat_pause = randf_range(7.0, 12.0)
					cat_target = Vector3(randf_range(-2.6, 3.6), 0.0, randf_range(2.6, 8.0))
				else:
					cat_pause = randf_range(3.5, 7.0)
					if GameState.has_decor("cat_bed") and randf() < 0.38:
						cat_target = CAT_BED_POS
					else:
						cat_target = Vector3(randf_range(-2.6, 3.8), 0.0, randf_range(2.6, 8.2))
			else:
				cat_moving = true
				var dir := diff.normalized()
				cat_node.position += dir * 1.15 * delta
				cat_node.rotation.y = lerp_angle(cat_node.rotation.y, atan2(dir.x, dir.z), delta * 6.0)
				cat_walk_phase += delta * 13.5
		cat_node.position.y = (0.14 if cat_in_bed else get_terrain_height(cat_node.position.x, cat_node.position.z))

	if cat_tail:
		cat_tail.rotation.z = sin(_anim_t * (12.0 if cat_happy > 0.0 else (5.5 if cat_moving else (1.5 if cat_in_bed else 2.6)))) * (0.42 if cat_happy > 0.0 else (0.18 if cat_in_bed else 0.26))
		cat_tail.rotation.x = lerpf(cat_tail.rotation.x, -0.22 if cat_happy > 0.0 else 0.0, sm)
	if cat_body:
		if cat_happy > 0.0:
			cat_body.position.y = lerpf(cat_body.position.y, 0.24, sm)
			cat_body.rotation = cat_body.rotation.lerp(Vector3(-0.18, 0.0, sin(_anim_t * 11.0) * 0.14), sm)
		elif cat_moving:
			cat_body.position.y = lerpf(cat_body.position.y, 0.22 + absf(sin(cat_walk_phase)) * 0.032, sm)
			cat_body.rotation = cat_body.rotation.lerp(Vector3(0.05, 0.0, sin(cat_walk_phase) * 0.07), sm)
		elif cat_in_bed:
			cat_body.position.y = lerpf(cat_body.position.y, 0.14 + sin(_anim_t * 1.8) * 0.008, sm)
			cat_body.rotation = cat_body.rotation.lerp(Vector3(0.06, 0.0, 0.08), sm)
		else:
			cat_body.position.y = lerpf(cat_body.position.y, 0.195 + sin(_anim_t * 2.4) * 0.006, sm)
			cat_body.rotation = cat_body.rotation.lerp(Vector3(-0.26, 0.0, 0.0), sm)
	if cat_head:
		var hero_d := cat_node.position.distance_to(player_root.position)
		if cat_happy > 0.0:
			cat_head.rotation = cat_head.rotation.lerp(Vector3(-0.28, 0.0, sin(_anim_t * 9.0) * 0.26), sm)
		elif cat_in_bed:
			cat_head.rotation = cat_head.rotation.lerp(Vector3(0.18, sin(_anim_t * 0.7) * 0.12, 0.16), sm)
		elif (not cat_moving) and hero_d < 4.4:
			var dh := player_root.position - cat_node.position
			var rel_y := clampf(angle_difference(cat_node.rotation.y, atan2(dh.x, dh.z)), -0.75, 0.75)
			cat_head.rotation = cat_head.rotation.lerp(Vector3(-0.26, rel_y, sin(_anim_t * 1.8) * 0.08), sm)
		else:
			var look_y := sin(_anim_t * 0.9) * (0.14 if cat_moving else 0.36)
			var look_x := (0.18 if cat_moving else 0.22 + sin(_anim_t * 1.6) * 0.08)
			cat_head.rotation = cat_head.rotation.lerp(Vector3(look_x if not cat_moving else 0.02, look_y, 0.0), sm)
	if cat_leg_fl and cat_leg_fr and cat_leg_bl and cat_leg_br:
		if cat_happy > 0.0:
			var kick := sin(_anim_t * 12.0) * 0.45
			cat_leg_fl.rotation.x = lerpf(cat_leg_fl.rotation.x, -0.55 + kick, sm)
			cat_leg_fr.rotation.x = lerpf(cat_leg_fr.rotation.x, -0.55 - kick, sm)
			cat_leg_bl.rotation.x = lerpf(cat_leg_bl.rotation.x,  0.35 - kick, sm)
			cat_leg_br.rotation.x = lerpf(cat_leg_br.rotation.x,  0.35 + kick, sm)
		elif cat_moving:
			var stride := sin(cat_walk_phase) * 0.58
			cat_leg_fl.rotation.x =  stride
			cat_leg_br.rotation.x =  stride
			cat_leg_fr.rotation.x = -stride
			cat_leg_bl.rotation.x = -stride
		elif cat_in_bed:
			cat_leg_fl.rotation.x = lerpf(cat_leg_fl.rotation.x, -0.75, sm)
			cat_leg_fr.rotation.x = lerpf(cat_leg_fr.rotation.x, -0.75, sm)
			cat_leg_bl.rotation.x = lerpf(cat_leg_bl.rotation.x, -0.75, sm)
			cat_leg_br.rotation.x = lerpf(cat_leg_br.rotation.x, -0.75, sm)
		else:
			cat_leg_fl.rotation.x = lerpf(cat_leg_fl.rotation.x,  0.22, sm)
			cat_leg_fr.rotation.x = lerpf(cat_leg_fr.rotation.x,  0.22, sm)
			cat_leg_bl.rotation.x = lerpf(cat_leg_bl.rotation.x, -0.55, sm)
			cat_leg_br.rotation.x = lerpf(cat_leg_br.rotation.x, -0.55, sm)

	# 2. Articulated Courtyard Rooster & Hens (Sprint to Scattered Grain + Excited Pecking + Strut!)
	for ci in range(chickens.size()):
		var ch: Dictionary = chickens[ci]
		var n: Node3D = ch["node"]
		var hp: Node3D = ch.get("head", null)
		var wl: Node3D = ch.get("wing_l", null)
		var wr: Node3D = ch.get("wing_r", null)
		var ll: Node3D = ch.get("leg_l", null)
		var lr: Node3D = ch.get("leg_r", null)
		var ph := float(ch["phase"])

		ch["next_flutter"] = float(ch["next_flutter"]) - delta
		if float(ch["next_flutter"]) <= 0.0:
			ch["flutter"] = randf_range(0.55, 0.90)
			ch["next_flutter"] = randf_range(5.5, 11.5)
		if float(ch["flutter"]) > 0.0:
			ch["flutter"] = maxf(0.0, float(ch["flutter"]) - delta)

		var feeding := chicken_feed_timer > 0.0
		var walking := false
		if feeding:
			var ang := float(ci) * (TAU / maxf(1.0, float(chickens.size()))) + 0.4
			var spot := chicken_feed_pos + Vector3(cos(ang) * 0.52, 0.0, sin(ang) * 0.52)
			var fdiff := spot - n.position
			fdiff.y = 0.0
			if fdiff.length() > 0.24:
				walking = true
				var dir := fdiff.normalized()
				n.position += dir * 2.35 * delta
				var step_ph := _anim_t * 17.5 + ph
				n.position.y = get_terrain_height(n.position.x, n.position.z) + absf(sin(step_ph)) * 0.06
				n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), delta * 10.0)
				n.rotation.z = sin(step_ph) * 0.11
				if ll and lr:
					var ls := sin(step_ph) * 0.72
					ll.rotation.x = ls; lr.rotation.x = -ls
				if hp:
					hp.rotation.x = sin(step_ph * 2.0) * 0.28 + 0.12
			else:
				# Rapid joyful grain pecking facing feed center!
				var face := chicken_feed_pos - n.position
				face.y = 0.0
				if face.length() > 0.05:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(face.x, face.z), delta * 9.0)
				n.rotation.z = lerpf(n.rotation.z, 0.0, sm)
				var peck := pow(maxf(0.0, sin(_anim_t * 11.5 + ph)), 2.0) * 1.05
				if hp:
					hp.rotation.x = lerpf(hp.rotation.x, peck, clampf(delta * 22.0, 0.0, 1.0))
					hp.rotation.y = 0.0
				if ll and lr:
					ll.rotation.x = lerpf(ll.rotation.x, 0.0, sm)
					lr.rotation.x = lerpf(lr.rotation.x, 0.0, sm)
		else:
			var p: float = ch["pause"]
			if p > 0.0:
				ch["pause"] = p - delta
				n.rotation.z = lerpf(n.rotation.z, 0.0, sm)
				var peck_wave := maxf(0.0, sin(_anim_t * 7.8 + ph))
				var peck_burst := 1.0 if sin(_anim_t * 1.4 + ph) > -0.15 else 0.0
				var peck_a := pow(peck_wave, 2.0) * 0.92 * peck_burst
				if hp:
					hp.rotation.x = lerpf(hp.rotation.x, peck_a, clampf(delta * 18.0, 0.0, 1.0))
					hp.rotation.y = lerpf(hp.rotation.y, sin(_anim_t * 1.8 + ph) * 0.25 * (1.0 - peck_burst), sm)
				if ll and lr:
					ll.rotation.x = lerpf(ll.rotation.x, 0.0, sm)
					lr.rotation.x = lerpf(lr.rotation.x, 0.0, sm)
			else:
				var diff: Vector3 = ch["target"] - n.position
				diff.y = 0.0
				if diff.length() < 0.30:
					ch["pause"] = randf_range(1.8, 4.4)
					ch["target"] = Vector3(randf_range(-4.5, 3.6), 0.0, randf_range(-1.5, 8.2))
				else:
					walking = true
					var dir := diff.normalized()
					n.position += dir * 1.25 * delta
					var step_ph := _anim_t * 12.5 + ph
					n.position.y = get_terrain_height(n.position.x, n.position.z) + absf(sin(step_ph)) * 0.045
					n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), delta * 7.0)
					n.rotation.z = sin(step_ph) * 0.08
					if ll and lr:
						var ls := sin(step_ph) * 0.62
						ll.rotation.x =  ls
						lr.rotation.x = -ls
					if hp:
						hp.rotation.x = sin(step_ph * 2.0) * 0.24 + 0.08
						hp.rotation.y = lerpf(hp.rotation.y, 0.0, sm)
		if wl and wr:
			var fl := float(ch["flutter"])
			if fl > 0.0:
				var flap := (sin(_anim_t * 32.0 + ph) * 0.5 + 0.5) * 0.85
				wl.rotation.z = -flap
				wr.rotation.z =  flap
			else:
				var idle_w := (0.08 if walking else 0.02) + sin(_anim_t * 3.0 + ph) * 0.02
				wl.rotation.z = lerpf(wl.rotation.z, -idle_w, sm)
				wr.rotation.z = lerpf(wr.rotation.z,  idle_w, sm)

	# 3. Articulated Pond White Geese & Mallard Ducks (Converge on Pond Feed + Water Dabbling!)
	for wi in range(waterfowl.size()):
		var wf: Dictionary = waterfowl[wi]
		var n: Node3D = wf["node"]
		var hp: Node3D = wf.get("head", null)
		var wl: Node3D = wf.get("wing_l", null)
		var wr: Node3D = wf.get("wing_r", null)
		var ph := float(wf["phase"])

		wf["next_dabble"] = float(wf["next_dabble"]) - delta
		if float(wf["next_dabble"]) <= 0.0:
			wf["dabble"] = randf_range(0.85, 1.35)
			wf["next_dabble"] = randf_range(4.5, 9.5)
			_spawn_wake_ring(n.position)
		if float(wf["dabble"]) > 0.0:
			wf["dabble"] = maxf(0.0, float(wf["dabble"]) - delta)

		wf["wake_cd"] = float(wf["wake_cd"]) - delta
		if float(wf["wake_cd"]) <= 0.0:
			wf["wake_cd"] = randf_range(2.2, 3.8)
			if wake_rings.size() < 16:
				_spawn_wake_ring(n.position)

		var tgt_p: Vector3 = wf["target"]
		var spd_boost := 1.0
		if pond_feed_timer > 0.0:
			var fang := float(wi) * 1.25
			tgt_p = pond_feed_pos + Vector3(cos(fang) * 0.95, 0.0, sin(fang) * 0.95)
			spd_boost = 1.65
			if n.position.distance_to(tgt_p) < 1.1:
				wf["dabble"] = maxf(float(wf["dabble"]), 0.4)

		var diff: Vector3 = tgt_p - n.position
		diff.y = 0.0
		if diff.length() < 0.55:
			if pond_feed_timer <= 0.0:
				var nz := randf_range(-11.0, 16.0)
				var nx := _pond_shore_x(nz) + randf_range(2.5, 13.0)
				wf["target"] = Vector3(nx, WATER_Y, nz)
		else:
			var dir := diff.normalized()
			var swim_mult := (0.35 if float(wf["dabble"]) > 0.0 else 1.0) * spd_boost
			n.position += dir * float(wf["speed"]) * swim_mult * delta
			n.position.y = WATER_Y + sin(_anim_t * 3.0 + ph) * 0.035
			n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), delta * 4.5)
			n.rotation.z = sin(_anim_t * 2.4 + ph) * 0.045

		var dab := float(wf["dabble"])
		if hp:
			if dab > 0.0:
				var dip_a := sin(dab * 6.0) * 0.32 + 0.62
				hp.rotation.x = lerpf(hp.rotation.x, dip_a, sm)
				hp.rotation.y = lerpf(hp.rotation.y, sin(_anim_t * 5.0 + ph) * 0.16, sm)
			else:
				hp.rotation.x = lerpf(hp.rotation.x, sin(_anim_t * 2.2 + ph) * 0.08, sm)
				hp.rotation.y = lerpf(hp.rotation.y, sin(_anim_t * 1.1 + ph) * 0.24, sm)
		if wl and wr:
			var shake := (sin(_anim_t * 24.0 + ph) * 0.5 + 0.5) * 0.45 if (dab > 0.0 and dab < 0.32) else 0.0
			wl.rotation.z = lerpf(wl.rotation.z, -shake, sm)
			wr.rotation.z = lerpf(wr.rotation.z,  shake, sm)

	if ride_mode != RideMode.BOAT:
		boat_node.position.y = WATER_Y + sin(_anim_t * 2.2) * 0.04
		boat_node.rotation.z = sin(_anim_t * 1.8) * 0.035

	for idx in range(laundry_items.size()):
		var wave_boost := _laundry_wave * 0.36 * sin(_anim_t * 9.5 - float(idx) * 0.9)
		laundry_items[idx].rotation.x = sin(_anim_t * 2.3 + float(idx) * 0.7) * 0.16 + 0.08 + wave_boost

	# 4. Expressive Living NPCs (Warm Conversation Nods, Quest Cheer Hops, Greeting Waves & Live Painting!)
	for idx in range(npcs.size()):
		var nd: Dictionary = npcs[idx]
		var nn: Node3D = nd["node"]
		var nt: Node3D = nd.get("torso", null)
		var nh: Node3D = nd.get("head", null)
		var nal: Node3D = nd.get("arm_l", null)
		var nar: Node3D = nd.get("arm_r", null)
		var nid := String(nd["id"])
		var d_pl := nn.position.distance_to(player_root.position)
		var near := d_pl < 5.0
		var talking := (_talking_npc_id == nid)
		var cheer_t := float(nd.get("cheer", 0.0))
		if cheer_t > 0.0:
			cheer_t = maxf(0.0, cheer_t - delta)
			nd["cheer"] = cheer_t

		if near or talking:
			var d := player_root.position - nn.position
			nn.rotation.y = lerp_angle(nn.rotation.y, atan2(d.x, d.z), delta * 4.5)
		else:
			nn.rotation.y = lerp_angle(nn.rotation.y, float(nd.get("base_rot", 0.0)), delta * 2.0)

		var base_y := get_terrain_height(nn.position.x, nn.position.z)
		nn.position.y = base_y + (absf(sin(_anim_t * 9.5)) * 0.18 if cheer_t > 0.0 else 0.0)

		var nph := float(idx) * 2.1
		if nt:
			nt.position.y = 0.56 + sin(_anim_t * 2.0 + nph) * 0.012
			nt.rotation.z = sin(_anim_t * 1.1 + nph) * 0.025
		if nh:
			var nod := sin(_anim_t * (5.2 if talking else 3.4) + nph) * (0.11 if talking else 0.08) if (near or talking) else sin(_anim_t * 0.8 + nph) * 0.06
			var tilt := sin(_anim_t * 1.6 + nph) * 0.08
			nh.rotation = nh.rotation.lerp(Vector3(nod, 0.0 if (near or talking) else sin(_anim_t * 0.5 + nph) * 0.22, tilt), sm)
		if nal:
			if cheer_t > 0.0:
				nal.rotation = nal.rotation.lerp(Vector3(-2.35, 0.0, -0.35), sm)
			elif talking:
				nal.rotation = nal.rotation.lerp(Vector3(-0.55 + sin(_anim_t * 3.8 + nph) * 0.14, 0.18, -0.10), sm)
			else:
				nal.rotation = nal.rotation.lerp(Vector3(-0.35 if nid == "painter_lin" else sin(_anim_t * 1.8 + nph) * 0.06, 0.0, -0.08), sm)
		if nar:
			if cheer_t > 0.0:
				nar.rotation = nar.rotation.lerp(Vector3(-2.35, 0.0, 0.35 + sin(_anim_t * 10.0) * 0.20), sm)
			elif talking:
				# Warm natural conversational hand gesture instead of nonstop overhead waving!
				nar.rotation = nar.rotation.lerp(Vector3(-0.68 + sin(_anim_t * 4.5 + nph) * 0.18, -0.20, 0.14), sm)
			elif near:
				var wv := sin(_anim_t * 6.5 + nph) * 0.30
				nar.rotation = nar.rotation.lerp(Vector3(-2.15, 0.0, 0.38 + wv), sm)
			elif nid == "painter_lin":
				var stroke_x := -1.18 + sin(_anim_t * 3.8) * 0.22
				var stroke_y := cos(_anim_t * 2.5) * 0.32
				nar.rotation = nar.rotation.lerp(Vector3(stroke_x, stroke_y, 0.14), sm)
			else:
				nar.rotation = nar.rotation.lerp(Vector3(sin(_anim_t * 1.8 + nph) * 0.06, 0.0, 0.08), sm)

	# 5. Live Animated 3D Courtyard Decorations (Real Pendulum Swing, Chime Boost, Spring Fountain & Koi Feeding!)
	if decor_chime_pivot and GameState.has_decor("wind_chime"):
		var cb := 1.0 + decor_chime_boost * 2.8
		decor_chime_pivot.rotation.z = sin(_anim_t * (2.8 + decor_chime_boost * 4.5)) * 0.16 * cb + sin(_anim_t * 5.2) * 0.05
		decor_chime_pivot.rotation.x = cos(_anim_t * (2.1 + decor_chime_boost * 3.5)) * 0.10 * cb
	if decor_swing_pivot and GameState.has_decor("wooden_swing"):
		# True damped pendulum physics so hero & empty swing both swing organically!
		_swing_vel -= sin(_swing_angle) * 6.8 * delta
		_swing_vel *= exp((-0.34 if ride_mode == RideMode.SWING else -0.85) * delta)
		if ride_mode == RideMode.SWING and absf(_swing_vel) < 0.25 and absf(_swing_angle) < 0.08:
			_swing_vel += 0.65 * delta
		elif ride_mode != RideMode.SWING:
			_swing_vel += sin(_anim_t * 1.35) * 0.14 * delta
		_swing_angle = clampf(_swing_angle + _swing_vel * delta, -0.78, 0.78)
		decor_swing_pivot.rotation.x = _swing_angle
	if decor_fountain_pivot and GameState.has_decor("bamboo_fountain"):
		var cyc := fmod(_anim_t * 0.55, 1.0)
		var tilt := 0.0
		if decor_fountain_kick > 0.0:
			tilt = lerpf(0.0, 0.56, sin(decor_fountain_kick * PI))
		elif cyc < 0.70:
			tilt = lerpf(-0.18, 0.12, cyc / 0.70)
		elif cyc < 0.84:
			tilt = lerpf(0.12, 0.52, (cyc - 0.70) / 0.14)
		else:
			tilt = lerpf(0.52, -0.18, (cyc - 0.84) / 0.16)
		decor_fountain_pivot.rotation.x = tilt
		_fountain_drip_acc += delta
		if _fountain_drip_acc >= 0.45:
			_fountain_drip_acc = 0.0
			_spawn_vfx_burst("water", Vector3(-6.80, 0.58, 4.18), 2)
	if GameState.has_decor("koi_school"):
		for ki in range(koi_fish.size()):
			var kf: Dictionary = koi_fish[ki]
			var kn: Node3D = kf["node"]
			var kt: Node3D = kf.get("tail", null)
			var prev := kn.position
			if pond_feed_timer > 0.0:
				var ang := _anim_t * (1.8 + float(ki) * 0.25) + float(kf["phase"])
				var rad := 0.55 + float(ki % 3) * 0.35
				var tgt := Vector3(pond_feed_pos.x + cos(ang) * rad, WATER_Y - 0.015, pond_feed_pos.z + sin(ang) * rad)
				kn.position = kn.position.lerp(tgt, clampf(delta * 2.2, 0.0, 1.0))
			else:
				var t := _anim_t * float(kf["spd"]) + float(kf["phase"])
				var c: Vector3 = kf["center"]
				var rx := float(kf["rx"])
				var rz := float(kf["rz"])
				var nx := c.x + cos(t) * rx
				var nz := c.z + sin(t * 2.0) * rz * 0.65
				var natural := Vector3(nx, WATER_Y - 0.025 + sin(t * 3.0) * 0.012, nz)
				kn.position = kn.position.lerp(natural, clampf(delta * 3.5, 0.0, 1.0))
			var vel := kn.position - prev
			vel.y = 0.0
			if vel.length() > 0.0005:
				kn.rotation.y = lerp_angle(kn.rotation.y, atan2(vel.x, vel.z), delta * 6.0)
			if kt:
				kt.rotation.y = sin(_anim_t * (15.0 if pond_feed_timer > 0.0 else 9.5) + float(kf["phase"])) * 0.42

func _spawn_steam_puff(pos: Vector3, scale_mul: float, col: Color) -> void:
	if not vfx_root or steam_puffs.size() >= 18:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _shared_steam_mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(randf_range(-0.06, 0.06), 0.0, randf_range(-0.06, 0.06))
	vfx_root.add_child(mi)
	steam_puffs.append({
		"node": mi, "mat": m, "base_a": col.a, "sc_mul": scale_mul,
		"age": 0.0, "life": randf_range(1.9, 2.7),
		"vx": randf_range(0.06, 0.18), "vy": randf_range(0.32, 0.52) * scale_mul,
		"vz": randf_range(-0.06, 0.08), "phase": randf() * TAU
	})

func _update_particles(delta: float) -> void:
	# Tap-to-walk glowing ripple ring animation
	if tap_marker and tap_marker.visible:
		_tap_marker_age += delta
		if _auto_walk_active:
			var p := 0.88 + sin(_anim_t * 7.0) * 0.14
			tap_marker.scale = Vector3(p, 1.0, p)
		else:
			var fade := clampf(1.0 - _tap_marker_age * 2.2, 0.0, 1.0)
			var sc := 1.0 + _tap_marker_age * 1.4
			tap_marker.scale = Vector3(sc, 1.0, sc)
			if fade <= 0.02:
				tap_marker.visible = false

	# Soft golden sparkle beacon above bamboo drying rack when sun-dried fish/greens are ready!
	_drying_glow_acc += delta
	if _drying_glow_acc >= 0.95:
		_drying_glow_acc = 0.0
		for sl in GameState.drying_slots:
			if String(sl["item"]) != "" and float(sl["progress"]) >= 1.0:
				_spawn_vfx_burst("sparkle", DRYING_POS + Vector3(randf_range(-0.6, 0.6), 1.15, 0.0), 3)
				break

	# Expressive 3D Action VFX Particles (Water, Soil, Hearts, Seeds, Leaves, Embers, Notes, Dust!)
	for i in range(vfx_particles.size() - 1, -1, -1):
		var vp: Dictionary = vfx_particles[i]
		var age := float(vp["age"]) + delta
		var life := float(vp["life"])
		vp["age"] = age
		var mi: MeshInstance3D = vp["node"]
		var m: StandardMaterial3D = vp["mat"]
		if age >= life:
			mi.queue_free()
			vfx_particles.remove_at(i)
			continue
		var vel: Vector3 = vp["vel"]
		vel.y -= float(vp["grav"]) * delta
		vp["vel"] = vel
		mi.position += vel * delta
		var t := age / life
		if String(vp["kind"]) == "heart":
			mi.position.x += sin(age * 8.0) * 0.25 * delta
			var hs := (1.0 + t * 0.45) * (1.0 - t * 0.35)
			mi.scale = Vector3(hs, hs, hs)
		else:
			var sc := clampf(1.0 - t * 0.72, 0.15, 1.2)
			mi.scale = Vector3(sc, sc, sc)
		m.albedo_color.a = clampf(1.0 - t, 0.0, 1.0)

	# Rising Savory Steam over Hot Stone-Table Dishes + Wood-Fired Wok & Chimney Smoke!
	_steam_acc += delta
	var steam_interval := 0.52 if cooking_active else 0.95
	if _steam_acc >= steam_interval:
		_steam_acc = 0.0
		if GameState.table_dishes.size() > 0:
			var ox := randf_range(-0.34, 0.34)
			var oz := randf_range(-0.32, 0.32)
			_spawn_steam_puff(STONE_TABLE_POS + Vector3(ox, 1.04, oz), 0.65, Color(1.0, 0.98, 0.94, 0.16))
		_spawn_steam_puff(Vector3(3.08, 1.50, -5.94), 1.08 if cooking_active else 0.85, Color(0.99, 0.96, 0.90, 0.34 if cooking_active else 0.20))
		_spawn_steam_puff(Vector3(3.64, 3.55, -6.28), 1.40, Color(0.94, 0.93, 0.90, 0.22))

	for i in range(steam_puffs.size() - 1, -1, -1):
		var sp: Dictionary = steam_puffs[i]
		var age := float(sp["age"]) + delta
		var life := float(sp["life"])
		sp["age"] = age
		var mi: MeshInstance3D = sp["node"]
		var m: StandardMaterial3D = sp["mat"]
		if age >= life:
			mi.queue_free()
			steam_puffs.remove_at(i)
			continue
		var t := age / life
		mi.position.x += (float(sp["vx"]) + sin(age * 2.6 + float(sp["phase"])) * 0.12) * delta
		mi.position.y += float(sp["vy"]) * delta
		mi.position.z += float(sp["vz"]) * delta
		var sc := (0.60 + t * 1.45) * float(sp.get("sc_mul", 1.0))
		mi.scale = Vector3(sc * 0.85, sc * 1.25, sc * 0.85)
		m.albedo_color.a = float(sp["base_a"]) * sin(t * PI)

	# Boat & Bobber wake rings expand & fade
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

	# Daytime fluttering sunlit summer butterflies!
	var show_bf := (not GameState.is_night()) and GameState.season_idx <= 2 and GameState.weather != "rain"
	for bf in butterflies:
		var bn: Node3D = bf["node"]
		bn.visible = show_bf
		if show_bf:
			var t := _anim_t * float(bf["spd"]) + float(bf["phase"])
			var b: Vector3 = bf["base"]
			var rad: float = bf["rad"]
			var nx := b.x + sin(t) * rad
			var nz := b.z + cos(t * 0.85) * rad
			var ny := b.y + sin(t * 2.7) * 0.35
			var prev := bn.position
			bn.position = Vector3(nx, ny, nz)
			var vel := bn.position - prev
			if vel.length() > 0.001:
				bn.rotation.y = atan2(vel.x, vel.z)
			var flap := sin(_anim_t * 16.0 + float(bf["phase"])) * 0.72
			(bf["wl"] as Node3D).rotation.z = flap
			(bf["wr"] as Node3D).rotation.z = -flap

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
	if _flake_mat == null and has_meta("flake_mat"):
		_flake_mat = get_meta("flake_mat")
		_flake_mesh = get_meta("flake_mesh")
	var wsig := "%s|%d|%s" % [GameState.weather, GameState.season_idx, "1" if show_wf else "0"]
	if wsig != _last_weather_sig:
		_last_weather_sig = wsig
		if show_wf and _flake_mat and _flake_mesh:
			if GameState.weather == "rain" and GameState.season_idx != 3:
				_flake_mat.albedo_color = Color(0.84, 0.93, 1.0, 0.65)
				_flake_mesh.size = Vector2(0.035, 0.52)
			elif GameState.season_idx == 0:
				_flake_mat.albedo_color = Color(1.0, 0.80, 0.88, 0.86)
				_flake_mesh.size = Vector2(0.085, 0.085)
			elif GameState.season_idx == 2:
				_flake_mat.albedo_color = Color(0.92, 0.44, 0.14, 0.88)
				_flake_mesh.size = Vector2(0.095, 0.095)
			else:
				_flake_mat.albedo_color = Color(0.97, 0.99, 1.0, 0.88)
				_flake_mesh.size = Vector2(0.075, 0.075)
		for wf in weather_flakes:
			(wf["node"] as MeshInstance3D).visible = show_wf
	if show_wf:
		var fall_mult := 1.8 if (GameState.weather == "rain" and GameState.season_idx != 3) else 0.22
		for wf in weather_flakes:
			var mi: MeshInstance3D = wf["node"]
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

	var night_f := 0.0
	var sunset_f := 0.0
	var sun_col := Color(1.0, 0.91, 0.72)
	var sun_energy := 1.06
	var amb_col := Color(0.62, 0.70, 0.70)
	var amb_energy := 0.56
	var zenith := Color(0.36, 0.62, 0.78)
	var horizon := Color(0.84, 0.88, 0.78)
	var cloud_lit := Color(0.99, 0.96, 0.86)
	var cloud_sh := Color(0.76, 0.82, 0.82)
	var water_sky := Color(0.46, 0.72, 0.78)
	var sun_elev := -36.0
	var sun_azim := -32.0

	if h >= 19.2 or h < 5.2:
		night_f = 1.0
		sun_col = Color(0.54, 0.68, 0.92)
		sun_energy = 0.38
		amb_col = Color(0.24, 0.35, 0.52)
		amb_energy = 0.46
		zenith = Color(0.05, 0.10, 0.24)
		horizon = Color(0.14, 0.22, 0.38)
		cloud_lit = Color(0.24, 0.34, 0.52)
		cloud_sh = Color(0.11, 0.17, 0.28)
		water_sky = Color(0.14, 0.28, 0.46)
		sun_elev = -40.0
		sun_azim = 32.0
	elif h >= 16.5 and h < 19.2:
		sunset_f = clampf((h - 16.5) / 1.4, 0.0, 1.0)
		night_f = clampf((h - 17.9) / 1.3, 0.0, 1.0)
		sun_col = Color(1.0, 0.91, 0.72).lerp(Color(0.98, 0.60, 0.32), sunset_f).lerp(Color(0.54, 0.68, 0.92), night_f)
		sun_energy = lerpf(lerpf(1.06, 0.90, sunset_f), 0.38, night_f)
		amb_col = Color(0.62, 0.70, 0.70).lerp(Color(0.74, 0.54, 0.44), sunset_f).lerp(Color(0.24, 0.35, 0.52), night_f)
		amb_energy = lerpf(0.56, 0.46, night_f)
		zenith = Color(0.36, 0.62, 0.78).lerp(Color(0.26, 0.38, 0.62), sunset_f).lerp(Color(0.05, 0.10, 0.24), night_f)
		horizon = Color(0.84, 0.88, 0.78).lerp(Color(0.96, 0.64, 0.40), sunset_f).lerp(Color(0.14, 0.22, 0.38), night_f)
		cloud_lit = Color(0.99, 0.96, 0.86).lerp(Color(0.98, 0.76, 0.50), sunset_f).lerp(Color(0.24, 0.34, 0.52), night_f)
		cloud_sh = Color(0.76, 0.82, 0.82).lerp(Color(0.56, 0.42, 0.48), sunset_f).lerp(Color(0.11, 0.17, 0.28), night_f)
		water_sky = Color(0.46, 0.72, 0.78).lerp(Color(0.78, 0.50, 0.38), sunset_f).lerp(Color(0.14, 0.28, 0.46), night_f)
		sun_elev = lerpf(-36.0, -15.0, sunset_f)
		sun_azim = lerpf(-32.0, -76.0, sunset_f)
	elif h >= 5.2 and h < 8.5:
		var m := 1.0 - clampf((h - 5.2) / 3.3, 0.0, 1.0)
		sun_col = Color(1.0, 0.91, 0.72).lerp(Color(0.98, 0.78, 0.58), m)
		sun_energy = lerpf(1.06, 0.80, m)
		horizon = Color(0.84, 0.88, 0.78).lerp(Color(0.94, 0.80, 0.68), m)
		sun_elev = lerpf(-36.0, -22.0, m)
		sun_azim = lerpf(-32.0, 52.0, m)

	if is_rain:
		sun_energy *= 0.68
		zenith = zenith.lerp(Color(0.48, 0.54, 0.60), 0.60)
		horizon = horizon.lerp(Color(0.66, 0.72, 0.76), 0.60)

	sun_light.rotation_degrees = Vector3(sun_elev, sun_azim, 0.0)
	sun_light.light_color = sun_col
	sun_light.light_energy = sun_energy
	env_res.ambient_light_color = amb_col
	env_res.ambient_light_energy = amb_energy
	env_res.fog_light_color = horizon.lerp(Color(0.82, 0.87, 0.78), 0.24 * (1.0 - night_f))

	var sdir := -sun_light.global_transform.basis.z
	mat_lib.sky_mat.set_shader_parameter("zenith_color", Vector3(zenith.r, zenith.g, zenith.b))
	mat_lib.sky_mat.set_shader_parameter("horizon_color", Vector3(horizon.r, horizon.g, horizon.b))
	mat_lib.sky_mat.set_shader_parameter("cloud_lit_color", Vector3(cloud_lit.r, cloud_lit.g, cloud_lit.b))
	mat_lib.sky_mat.set_shader_parameter("cloud_shade_color", Vector3(cloud_sh.r, cloud_sh.g, cloud_sh.b))
	mat_lib.sky_mat.set_shader_parameter("sun_dir", sdir)
	mat_lib.sky_mat.set_shader_parameter("night_amount", night_f)
	mat_lib.sky_mat.set_shader_parameter("cloud_cover", 0.34 if is_rain else 0.44)

	mat_lib.water_mat.set_shader_parameter("sky_reflect_color", water_sky)
	mat_lib.water_mat.set_shader_parameter("sun_sparkle", 0.16 if (night_f > 0.5 or is_rain) else 0.40)
	mat_lib.water_mat.set_shader_parameter("night_amount", night_f)

	var glow_f := maxf(night_f, sunset_f * 0.75)
	env_res.glow_enabled = glow_f > 0.25 and quality_mode > 0
	mat_lib.update_night_glow(glow_f, ride_mode == RideMode.SCOOTER)
	if mat_lib.cloud_card_mat:
		mat_lib.cloud_card_mat.albedo_color = Color(cloud_lit.r, cloud_lit.g, cloud_lit.b, lerpf(0.94, 0.48, night_f))
	var pe := glow_f * 2.8
	porch_light.light_energy = pe
	porch_light.visible = pe > 0.02
	var be := glow_f * 1.8
	bench_light.light_energy = be
	bench_light.visible = be > 0.02
	if hearth_light:
		var hearth_on := cooking_active or _hearth_flare > 0.05 or glow_f > 0.15
		hearth_light.visible = hearth_on
		if hearth_on:
			var flicker := sin(_anim_t * 13.0) * 0.14 + cos(_anim_t * 19.0) * 0.08
			hearth_light.light_energy = (0.55 + glow_f * 1.15 + _hearth_flare * 1.65) + flicker * (1.0 + _hearth_flare)
	if arch_light:
		var ae := (glow_f * 3.0) if GameState.has_decor("lantern_arch") else 0.0
		arch_light.light_energy = ae
		arch_light.visible = ae > 0.02
	var se := 4.0 if (ride_mode == RideMode.SCOOTER and glow_f > 0.25) else 0.0
	scooter_spot.light_energy = se
	scooter_spot.visible = se > 0.02
	if force:
		_refresh_held_tool_mesh()

func _emit_prompt(label_text: String, can_act: bool, mode_str: String, short_btn: String) -> void:
	var sig := "%s|%s|%s|%s" % [label_text, "1" if can_act else "0", mode_str, short_btn]
	if sig != _last_prompt_sig:
		_last_prompt_sig = sig
		prompt_updated.emit(label_text, can_act, mode_str, short_btn)

func _update_proximity_prompt() -> void:
	plot_ring.visible = false
	if ride_mode == RideMode.SCOOTER:
		_current_target = {}
		_emit_prompt("小电驴兜风中 · 轻点乡道或左划骑行", true, "scooter", "下车")
		return
	if ride_mode == RideMode.BOAT:
		_current_target = {}
		if player_root.position.distance_to(DOCK_POS) < 5.5:
			_emit_prompt("已靠近木栈道 · 点「靠岸」下船", true, "boat_dock", "靠岸")
		else:
			_emit_prompt("荷塘泛舟中 · 轻点水面划船 · 点「垂钓」甩竿", true, "boat_fish", "垂钓")
		return
	if ride_mode == RideMode.SWING:
		_current_target = {}
		_emit_prompt("藤木秋千 · 点「荡高」摇高 · 推摇杆或「下来」", true, "swing", "荡高")
		return
	if ride_mode == RideMode.BENCH:
		_current_target = {}
		_emit_prompt("青石长凳品茗 · 点「品茶」喂鱼 · 「起身」离开", true, "bench", "品茶")
		return
	if ride_mode == RideMode.TABLE_SEAT:
		_current_target = {}
		_emit_prompt("圆石桌盛宴 · 点「品尝」吃瓜 · 「起身」离开", true, "table_seat", "品尝")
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
			var btn := "照料"
			if bool(st.get("weedy", false)):
				lbl = "◆ 除草开垦第 %d 块荒芜菜畦" % (i + 1)
				btn = "除草"
			elif cid != "" and float(st["progress"]) >= 1.0:
				if bool(st.get("golden", false)):
					lbl = "★★★ 采摘金星巨型「%s」！" % GameState.get_item_name(cid)
					btn = "金收"
				else:
					lbl = "★ 采摘成熟「%s」" % GameState.get_item_name(cid)
					btn = "采摘"
			elif not bool(st["tilled"]):
				lbl = "◆ 翻松第 %d 块菜畦" % (i + 1)
				btn = "松土"
			elif cid == "":
				var s_tag := "（应季!）" if GameState.is_crop_in_season(GameState.selected_seed) else ""
				lbl = "✿ 播下「%s」%s（%d钱）" % [GameState.get_item_name(GameState.selected_seed), s_tag, int(GameState.CROPS[GameState.selected_seed]["seed_cost"])]
				btn = "播种"
			elif not bool(st["watered"]):
				lbl = "● 浇水加速成长（%d%%）" % int(float(st["progress"]) * 100.0)
				btn = "浇水"
			else:
				lbl = "✿ 「%s」成长中（%d%%）" % [GameState.get_item_name(cid), int(float(st["progress"]) * 100.0)]
				btn = "查看"
			best = {"kind": "plot", "idx": i, "label": lbl, "btn": btn}

	for di in range(yard_debris_nodes.size()):
		if not GameState.is_debris_cleared(di):
			var ddb := pos.distance_to(yard_debris_nodes[di].position)
			if ddb < 2.15 and ddb < best_d:
				best_d = ddb
				best = {"kind": "debris", "idx": di, "label": "◆ 清理「%s」（换铜钱与翻宝）" % String(GameState.DEBRIS_SPOTS[di]["label"]), "btn": "清理"}

	for dsd in dig_spot_nodes:
		var ddg := pos.distance_to(dsd["pos"])
		if ddg < 2.35 and ddg < best_d:
			best_d = ddg
			best = {"kind": "dig_spot", "idx": int(dsd["idx"]), "label": "★ 拿锄头刨开发光藏宝土堆", "btn": "挖宝"}

	for btd in bottle_nodes:
		var dbt := pos.distance_to(btd["pos"])
		if dbt < 3.55 and dbt < best_d:
			best_d = dbt
			best = {"kind": "drift_bottle", "idx": int(btd["idx"]), "label": "★ 捞起荷塘漂流瓶拆神秘来信", "btn": "捞瓶"}

	var dc := pos.distance_to(cat_node.position)
	if dc < 2.25 and dc < best_d:
		best_d = dc
		if GameState.cat_gift_ready:
			best = {"kind": "cat", "label": "★ 拆开小白巡村叼回的神秘礼盒！", "btn": "拆礼"}
		else:
			var has_df := GameState.get_item_count("dried_fish") > 0
			best = {"kind": "cat", "label": "♥ 蹲下亲手喂小白咸香腊鱼干" if has_df else "♥ 蹲下轻抚小白猫", "btn": "喂鱼" if has_df else "撸猫"}

	var ds := pos.distance_to(scooter_node.position)
	if ds < 2.45 and ds < best_d:
		best_d = ds
		best = {"kind": "scooter", "label": "▶ 骑上小电驴沿稻田乡道兜风", "btn": "骑车"}

	var db := pos.distance_to(boat_node.position)
	if db < 3.6 and db < best_d:
		best_d = db
		best = {"kind": "boat", "label": "▶ 登船摇橹泛舟荷塘", "btn": "登船"}

	var df := pos.distance_to(DOCK_POS)
	if df < 2.5 and df < best_d:
		best_d = df
		best = {"kind": "dock_fish", "label": "◆ 在荷塘木栈道甩竿垂钓", "btn": "垂钓"}

	var dst := pos.distance_to(STOVE_POS)
	if dst < 2.5 and dst < best_d:
		best_d = dst
		best = {"kind": "stove", "label": "☀ 农家土灶生火颠勺炒菜", "btn": "炒菜"}

	var dt := pos.distance_to(STONE_TABLE_POS)
	if dt < 2.55 and dt < best_d:
		best_d = dt
		best = {"kind": "table", "label": "✿ 坐上石鼓凳吃瓜品尝农家菜", "btn": "入座"}

	var dbn := pos.distance_to(BENCH_POS)
	if dbn < 2.35 and dbn < best_d:
		best_d = dbn
		best = {"kind": "bench", "label": "✿ 坐上青石长凳品茗赏荷" + ("（葡萄棚荫下）" if GameState.has_decor("grape_trellis") else ""), "btn": "坐下"}

	var dr := pos.distance_to(DRYING_POS)
	if dr < 2.7 and dr < best_d:
		best_d = dr
		best = {"kind": "drying", "label": "❖ 竹架晒网（晒腊鱼 / 收干货）", "btn": "晒货"}

	var dnb := pos.distance_to(NOTICEBOARD_POS)
	if dnb < 2.55 and dnb < best_d:
		best_d = dnb
		best = {"kind": "noticeboard", "label": "★ 乡邻点单告示栏 · 接单换钱 / 小院装扮", "btn": "告示"}

	if GameState.has_decor("wooden_swing"):
		var dsw := pos.distance_to(SWING_POS)
		if dsw < 2.55 and dsw < best_d:
			best_d = dsw
			best = {"kind": "swing", "label": "✿ 坐上老樟树藤木秋千荡一荡", "btn": "秋千"}

	if GameState.has_decor("wind_chime"):
		var dwc := pos.distance_to(WIND_CHIME_POS)
		if dwc < 2.20 and dwc < best_d:
			best_d = dwc
			best = {"kind": "wind_chime", "label": "♪ 伸手轻摇青花竹亭风铃", "btn": "摇铃"}

	if GameState.has_decor("bamboo_fountain"):
		var dbf := pos.distance_to(FOUNTAIN_POS)
		if dbf < 2.25 and dbf < best_d:
			best_d = dbf
			best = {"kind": "bamboo_fountain", "label": "● 掬一捧山泉水洗脸消暑", "btn": "戏水"}

	for jp in [WATER_JAR_1_POS, WATER_JAR_2_POS]:
		var dj := pos.distance_to(jp)
		if dj < 2.05 and dj < best_d:
			best_d = dj
			best = {"kind": "water_jar", "jar_pos": jp, "label": "● 从荷花大水缸舀清凉井水", "btn": "舀水"}

	var dcl := pos.distance_to(CLOTHESLINE_POS)
	if dcl < 2.25 and dcl < best_d:
		best_d = dcl
		best = {"kind": "clothesline", "label": "☀ 轻拍晒得暖烘烘的夏衣", "btn": "拍衣"}

	if chicken_eggs_ready > 0:
		var de := pos.distance_to(chicken_egg_node.position)
		if de < 2.25 and de < best_d:
			best_d = de
			best = {"kind": "chicken_egg", "label": "● 拾取新鲜土鸡蛋（%d 枚）" % chicken_eggs_ready, "btn": "捡蛋"}

	if duck_eggs_ready > 0:
		var dde := pos.distance_to(duck_egg_node.position)
		if dde < 2.45 and dde < best_d:
			best_d = dde
			best = {"kind": "duck_egg", "label": "● 拾取柳岸青壳鸭蛋（%d 枚）" % duck_eggs_ready, "btn": "捡蛋"}

	for ch in chickens:
		var cn: Node3D = ch["node"]
		var dch := pos.distance_to(cn.position)
		if dch < 2.05 and dch < best_d:
			best_d = dch
			best = {"kind": "chicken", "feed_pos": cn.position, "label": "✿ 撒把谷粒喂鸡群（加速产蛋）", "btn": "喂鸡"}

	for nd in npcs:
		var nn: Node3D = nd["node"]
		var dn := pos.distance_to(nn.position)
		if dn < 2.65 and dn < best_d:
			best_d = dn
			var nh := GameState.get_npc_hearts(String(nd["id"]))
			best = {"kind": "npc", "data": nd, "label": "♥ 与「%s」（%d/5♥）聊天 · 送礼" % [String(nd["name"]), nh], "btn": "对话"}

	var dh := pos.distance_to(FARMHOUSE_DOOR_POS)
	if dh < 2.4 and dh < best_d:
		best_d = dh
		best = {"kind": "farmhouse", "label": "☀ 推门回白墙黛瓦老屋安眠并结算今日", "btn": "安眠"}

	_current_target = best
	if best.is_empty():
		_emit_prompt("", false, "foot", "伸懒腰")
	else:
		if String(best["kind"]) == "plot":
			plot_ring.position = PLOT_POSITIONS[int(best["idx"])] + Vector3(0, 0.14, 0)
			plot_ring.visible = true
		_emit_prompt(String(best["label"]), true, "foot", String(best["btn"]))

