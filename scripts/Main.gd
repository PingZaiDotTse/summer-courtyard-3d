extends Node3D

var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var world_builder: CourtyardWorldBuilder
var vehicles: Vehicles3D
var living_cast: AnimalsAndNPCs
var player: PlayerController
var hud: MobileHUD

func _ready() -> void:
	_setup_sky_and_lighting()

	var toon_shader: Shader = load("res://shaders/ghibli_toon.gdshader")

	world_builder = CourtyardWorldBuilder.new()
	add_child(world_builder)
	world_builder.build_world()

	vehicles = Vehicles3D.new()
	add_child(vehicles)
	vehicles.build_vehicles(toon_shader)

	living_cast = AnimalsAndNPCs.new()
	add_child(living_cast)
	living_cast.build_living_cast(toon_shader)

	player = PlayerController.new()
	add_child(player)
	player.setup(world_builder, vehicles, living_cast, toon_shader)

	hud = MobileHUD.new()
	add_child(hud)
	hud.setup(player, world_builder)

	GameState.season_changed.connect(func(idx: int): world_builder.update_season_palette(idx))

func _setup_sky_and_lighting() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 75.0
	sun_light.shadow_bias = 0.04
	sun_light.light_energy = 1.45
	add_child(sun_light)

	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.56, 0.92)
	sky_mat.sky_horizon_color = Color(0.72, 0.90, 0.98)
	sky_mat.ground_bottom_color = Color(0.32, 0.54, 0.30)
	sky_mat.ground_horizon_color = Color(0.68, 0.86, 0.88)
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.72
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.45
	env.glow_intensity = 0.32
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.84, 0.96)
	env.fog_density = 0.0026

	world_env.environment = env
	add_child(world_env)

func _process(delta: float) -> void:
	_update_day_night_sky()
	if world_builder and player:
		world_builder.update_atmosphere(delta, player.global_position)

func _update_day_night_sky() -> void:
	var h := GameState.time_hours
	# Rotate sun cleanly across the Jiangnan valley sky
	var sun_angle_deg := ((h - 6.0) / 12.0) * 180.0
	var pitch := -clampf(sin(deg_to_rad(sun_angle_deg)) * 62.0, -25.0, 62.0)
	var yaw := -35.0 + ((h - 6.0) / 24.0) * 140.0
	sun_light.rotation_degrees = Vector3(pitch if h >= 5.5 and h <= 19.0 else -38.0, yaw, 0.0)

	var env := world_env.environment
	if GameState.is_night():
		sun_light.light_color = Color(0.55, 0.68, 0.95)
		sun_light.light_energy = 0.32
		sky_mat.sky_top_color = Color(0.04, 0.08, 0.22)
		sky_mat.sky_horizon_color = Color(0.11, 0.18, 0.34)
		env.ambient_light_energy = 0.22
		env.fog_light_color = Color(0.10, 0.16, 0.30)
	elif GameState.is_sunset():
		sun_light.light_color = Color(1.0, 0.62, 0.34)
		sun_light.light_energy = 0.82
		sky_mat.sky_top_color = Color(0.22, 0.34, 0.62)
		sky_mat.sky_horizon_color = Color(0.95, 0.56, 0.32)
		env.ambient_light_energy = 0.26
		env.fog_light_color = Color(0.90, 0.58, 0.40)
	elif h < 8.8:
		# Rosy golden dawn
		sun_light.light_color = Color(1.0, 0.86, 0.72)
		sun_light.light_energy = 0.82
		sky_mat.sky_top_color = Color(0.22, 0.56, 0.88)
		sky_mat.sky_horizon_color = Color(0.95, 0.78, 0.66)
		env.ambient_light_energy = 0.26
		env.fog_light_color = Color(0.86, 0.80, 0.76)
	else:
		# Iconic crisp sunlit Ghibli summer sky!
		sun_light.light_color = Color(1.0, 0.94, 0.82)
		sun_light.light_energy = 0.92 if GameState.weather != "rain" else 0.52
		sky_mat.sky_top_color = Color(0.10, 0.44, 0.86) if GameState.weather != "rain" else Color(0.36, 0.46, 0.56)
		sky_mat.sky_horizon_color = Color(0.60, 0.84, 0.98) if GameState.weather != "rain" else Color(0.58, 0.66, 0.72)
		env.ambient_light_energy = 0.25 if GameState.weather != "rain" else 0.22
		env.fog_light_color = Color(0.62, 0.84, 0.96)
