class_name GardenPlot3D
extends Node3D

var plot_index: int = 0
var _soil_mesh: MeshInstance3D
var _soil_mat: ShaderMaterial
var _crop_root: Node3D
var _highlight_ring: MeshInstance3D
var _last_stage: int = -1
var _last_crop: String = ""
var _last_tilled: bool = false
var _last_watered: bool = false
var _sway_time: float = 0.0

func setup(index: int, toon_shader: Shader) -> void:
	plot_index = index
	name = "GardenPlot_%d" % index

	# Timber raised bed frame
	var border_mat := ShaderMaterial.new()
	border_mat.shader = toon_shader
	border_mat.set_shader_parameter("base_color", Color(0.55, 0.39, 0.23))
	border_mat.set_shader_parameter("shadow_tint", Color(0.32, 0.36, 0.48))

	var frame := MeshInstance3D.new()
	var frame_box := BoxMesh.new()
	frame_box.size = Vector3(2.85, 0.22, 1.95)
	frame.mesh = frame_box
	frame.material_override = border_mat
	frame.position = Vector3(0.0, 0.11, 0.0)
	add_child(frame)

	# Soil bed inside frame
	_soil_mat = ShaderMaterial.new()
	_soil_mat.shader = toon_shader
	_soil_mat.set_shader_parameter("base_color", Color(0.54, 0.38, 0.24))
	_soil_mat.set_shader_parameter("shadow_tint", Color(0.34, 0.36, 0.45))

	_soil_mesh = MeshInstance3D.new()
	var soil_box := BoxMesh.new()
	soil_box.size = Vector3(2.62, 0.20, 1.72)
	_soil_mesh.mesh = soil_box
	_soil_mesh.material_override = _soil_mat
	_soil_mesh.position = Vector3(0.0, 0.15, 0.0)
	add_child(_soil_mesh)

	# Soft highlight ring when player stands nearby
	_highlight_ring = MeshInstance3D.new()
	var ring := BoxMesh.new()
	ring.size = Vector3(2.96, 0.04, 2.06)
	_highlight_ring.mesh = ring
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.94, 0.56, 0.45)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.92, 0.45)
	ring_mat.emission_energy_multiplier = 0.8
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_ring.material_override = ring_mat
	_highlight_ring.position = Vector3(0.0, 0.25, 0.0)
	_highlight_ring.visible = false
	add_child(_highlight_ring)

	_crop_root = Node3D.new()
	_crop_root.position = Vector3(0.0, 0.25, 0.0)
	add_child(_crop_root)

	_refresh_visuals(true)

func set_highlighted(active: bool) -> void:
	if _highlight_ring:
		_highlight_ring.visible = active

func _process(delta: float) -> void:
	_sway_time += delta
	var st: Dictionary = GameState.plot_states[plot_index]

	# Grow planted crops smoothly
	if String(st["crop"]) != "":
		var is_wet: bool = bool(st["watered"]) or (GameState.weather == "rain" and GameState.season_idx != 3)
		if is_wet and not bool(st["watered"]):
			st["watered"] = true
		if float(st["progress"]) < 1.0:
			var crop_id := String(st["crop"])
			var grow_sec := float(GameState.CROPS.get(crop_id, {"grow_sec": 30.0})["grow_sec"])
			var speed_mult := 2.1 if is_wet else 1.0
			# Summer boosts watermelon/tomato/eggplant, Spring boosts greens!
			if GameState.season_idx == 1 and crop_id in ["watermelon", "tomato", "eggplant"]:
				speed_mult *= 1.25
			elif GameState.season_idx == 0 and crop_id in ["bokchoy", "scallion", "cabbage"]:
				speed_mult *= 1.25
			st["progress"] = min(1.0, float(st["progress"]) + (delta / grow_sec) * speed_mult)

	_refresh_visuals(false)

	# Gentle breeze sway on growing 3D crops
	if _crop_root.get_child_count() > 0:
		_crop_root.rotation.z = sin(_sway_time * 2.1 + float(plot_index) * 0.9) * 0.035

func get_prompt_text(tool: int) -> String:
	var st: Dictionary = GameState.plot_states[plot_index]
	var crop_id := String(st["crop"])
	if crop_id != "" and float(st["progress"]) >= 1.0:
		return "🧺 徒手采摘「%s」" % GameState.get_item_name(crop_id)
	if not bool(st["tilled"]):
		return "⛏️ 挥锄翻土（第 %d 块菜畦）" % (plot_index + 1)
	if crop_id == "":
		var seed_name := GameState.get_item_name(GameState.selected_seed)
		var cost := int(GameState.CROPS[GameState.selected_seed]["seed_cost"])
		return "🌱 播下「%s」种子（🪙%d）" % [seed_name, cost]
	if not bool(st["watered"]):
		return "💧 提蓝色水壶浇水（%d%%）" % int(float(st["progress"]) * 100.0)
	if tool == GameState.ToolType.HOE:
		return "🌱 「%s」生长中（%d%% · 已湿润）" % [GameState.get_item_name(crop_id), int(float(st["progress"]) * 100.0)]
	return "🌿 「%s」生长中（%d%%）" % [GameState.get_item_name(crop_id), int(float(st["progress"]) * 100.0)]

func interact(tool: int) -> String:
	var st: Dictionary = GameState.plot_states[plot_index]
	var crop_id := String(st["crop"])

	# 1. Harvest ripe crops directly!
	if crop_id != "" and float(st["progress"]) >= 1.0:
		st["crop"] = ""
		st["progress"] = 0.0
		st["watered"] = false
		GameState.add_item(crop_id, 2)
		SoundSynth.play_chime()
		_spawn_burst(Color(1.0, 0.92, 0.42))
		_refresh_visuals(true)
		GameState.save_game()
		return "收获了 2 份新鲜「%s」！" % GameState.get_item_name(crop_id)

	# 2. Till soil with hoe
	if not bool(st["tilled"]):
		if not GameState.spend_stamina(3.0):
			return ""
		st["tilled"] = true
		SoundSynth.play_hoe()
		_spawn_burst(Color(0.48, 0.30, 0.16))
		_refresh_visuals(true)
		return "翻松了第 %d 块菜畦的肥土！" % (plot_index + 1)

	# 3. Plant selected seed
	if crop_id == "":
		var sid := GameState.selected_seed
		var cost := int(GameState.CROPS[sid]["seed_cost"])
		if not GameState.spend_coins(cost):
			return ""
		st["crop"] = sid
		st["progress"] = 0.06
		st["watered"] = (GameState.weather == "rain")
		SoundSynth.play_hoe()
		_spawn_burst(Color(0.55, 0.85, 0.38))
		_refresh_visuals(true)
		return "播下了「%s」种子，记得用水壶浇水哦！" % GameState.get_item_name(sid)

	# 4. Water planted crop
	if not bool(st["watered"]):
		if not GameState.spend_stamina(2.0):
			return ""
		st["watered"] = true
		st["progress"] = min(1.0, float(st["progress"]) + 0.15)
		SoundSynth.play_water()
		_spawn_burst(Color(0.32, 0.78, 0.98))
		_refresh_visuals(true)
		return "用蓝色水壶浇透了水，生长速度翻倍！"

	if tool == GameState.ToolType.WATERING_CAN:
		SoundSynth.play_water()
		_spawn_burst(Color(0.32, 0.78, 0.98))
		return "菜畦土壤已经很湿润啦！"
	return "「%s」正沐浴阳光成长中（%d%%）" % [GameState.get_item_name(crop_id), int(float(st["progress"]) * 100.0)]

func _refresh_visuals(force: bool) -> void:
	var st: Dictionary = GameState.plot_states[plot_index]
	var tilled := bool(st["tilled"])
	var watered := bool(st["watered"])
	var crop_id := String(st["crop"])
	var prog := float(st["progress"])
	var stage := 0
	if crop_id != "":
		if prog >= 1.0:
			stage = 3
		elif prog >= 0.55:
			stage = 2
		else:
			stage = 1

	if force or tilled != _last_tilled or watered != _last_watered:
		_last_tilled = tilled
		_last_watered = watered
		if not tilled:
			_soil_mat.set_shader_parameter("base_color", Color(0.52, 0.44, 0.28))
		elif watered:
			_soil_mat.set_shader_parameter("base_color", Color(0.28, 0.18, 0.10))
		else:
			_soil_mat.set_shader_parameter("base_color", Color(0.45, 0.29, 0.16))

	if force or stage != _last_stage or crop_id != _last_crop:
		_last_stage = stage
		_last_crop = crop_id
		for c in _crop_root.get_children():
			c.queue_free()
		if crop_id != "":
			_build_3d_crops(crop_id, stage)

func _build_3d_crops(crop_id: String, stage: int) -> void:
	var scale_f := 0.42 if stage == 1 else (0.78 if stage == 2 else 1.08)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.26, 0.66, 0.28) if crop_id != "cabbage" else Color(0.48, 0.76, 0.34)
	leaf_mat.roughness = 0.8

	var fruit_mat := StandardMaterial3D.new()
	if crop_id == "eggplant":
		fruit_mat.albedo_color = Color(0.38, 0.12, 0.56)
	elif crop_id == "tomato":
		fruit_mat.albedo_color = Color(0.88, 0.18, 0.16)
	elif crop_id == "watermelon":
		fruit_mat.albedo_color = Color(0.16, 0.48, 0.20)
	else:
		fruit_mat.albedo_color = Color(0.75, 0.90, 0.55)
	if stage == 3:
		fruit_mat.emission_enabled = true
		fruit_mat.emission = fruit_mat.albedo_color * 0.28

	# Populate neat 3x2 rows of real 3D vegetables across the raised bed
	for row in range(2):
		for col in range(3):
			var px := -0.82 + float(col) * 0.82
			var pz := -0.42 + float(row) * 0.84
			var plant := Node3D.new()
			plant.position = Vector3(px, 0.0, pz)
			plant.scale = Vector3.ONE * scale_f
			_crop_root.add_child(plant)

			if crop_id == "scallion":
				for s in range(4):
					var stalk := MeshInstance3D.new()
					var cyl := CylinderMesh.new()
					cyl.top_radius = 0.02
					cyl.bottom_radius = 0.032
					cyl.height = 0.65
					stalk.mesh = cyl
					stalk.material_override = leaf_mat
					stalk.position = Vector3((s - 1.5) * 0.06, 0.30, (s % 2) * 0.05)
					stalk.rotation.z = (s - 1.5) * 0.09
					plant.add_child(stalk)
			elif crop_id == "watermelon":
				var vine := MeshInstance3D.new()
				var vmesh := SphereMesh.new()
				vmesh.radius = 0.22
				vmesh.height = 0.12
				vine.mesh = vmesh
				vine.material_override = leaf_mat
				vine.position = Vector3(0.0, 0.06, 0.0)
				plant.add_child(vine)
				if stage >= 2:
					var melon := MeshInstance3D.new()
					var mmesh := SphereMesh.new()
					mmesh.radius = 0.24
					mmesh.height = 0.42
					melon.mesh = mmesh
					melon.material_override = fruit_mat
					melon.position = Vector3(0.06, 0.19, 0.04)
					plant.add_child(melon)
			elif crop_id == "tomato" or crop_id == "eggplant":
				var bush := MeshInstance3D.new()
				var bmesh := SphereMesh.new()
				bmesh.radius = 0.25
				bmesh.height = 0.48
				bush.mesh = bmesh
				bush.material_override = leaf_mat
				bush.position = Vector3(0.0, 0.26, 0.0)
				plant.add_child(bush)
				if crop_id == "tomato":
					var stake := MeshInstance3D.new()
					var st_cyl := CylinderMesh.new()
					st_cyl.top_radius = 0.018
					st_cyl.bottom_radius = 0.022
					st_cyl.height = 0.72
					stake.mesh = st_cyl
					var wood := StandardMaterial3D.new()
					wood.albedo_color = Color(0.62, 0.47, 0.28)
					stake.material_override = wood
					stake.position = Vector3(0.0, 0.36, 0.0)
					plant.add_child(stake)
				if stage >= 2:
					for f in range(3):
						var fruit := MeshInstance3D.new()
						var fm := SphereMesh.new()
						fm.radius = 0.085 if crop_id == "tomato" else 0.075
						fm.height = 0.17 if crop_id == "tomato" else 0.24
						fruit.mesh = fm
						fruit.material_override = fruit_mat
						var ang := float(f) * 2.1
						fruit.position = Vector3(cos(ang) * 0.18, 0.20, sin(ang) * 0.18)
						plant.add_child(fruit)
			else:
				# Lush bokchoy or napa cabbage rosette
				for k in range(5):
					var leaf := MeshInstance3D.new()
					var lm := SphereMesh.new()
					lm.radius = 0.16
					lm.height = 0.28
					leaf.mesh = lm
					leaf.material_override = leaf_mat
					var ang := float(k) * (TAU / 5.0)
					leaf.position = Vector3(cos(ang) * 0.12, 0.14, sin(ang) * 0.12)
					leaf.rotation.z = cos(ang) * 0.35
					plant.add_child(leaf)
				var heart := MeshInstance3D.new()
				var hm := SphereMesh.new()
				hm.radius = 0.14
				hm.height = 0.24
				heart.mesh = hm
				heart.material_override = fruit_mat
				heart.position = Vector3(0.0, 0.15, 0.0)
				plant.add_child(heart)

func _spawn_burst(col: Color) -> void:
	for i in range(8):
		var drop := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		drop.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col
		drop.material_override = m
		drop.position = Vector3(randf_range(-0.6, 0.6), 0.45, randf_range(-0.4, 0.4))
		add_child(drop)
		var tw := create_tween()
		var target := drop.position + Vector3(randf_range(-0.7, 0.7), randf_range(0.6, 1.25), randf_range(-0.7, 0.7))
		tw.tween_property(drop, "position", target, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(drop, "scale", Vector3.ZERO, 0.42)
		tw.tween_callback(drop.queue_free)
