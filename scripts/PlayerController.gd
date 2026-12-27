class_name PlayerController
extends CharacterBody3D

signal prompt_updated(label_text: String, can_act: bool, mode_label: String)

enum RideMode { ON_FOOT, SCOOTER, BOAT }

var ride_mode: int = RideMode.ON_FOOT
var world_builder: CourtyardWorldBuilder
var vehicles: Vehicles3D
var living_cast: AnimalsAndNPCs

var cam_pivot: Node3D
var cam_arm: SpringArm3D
var camera: Camera3D

var visual_root: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var held_tool_root: Node3D

var cam_yaw: float = -0.26
var cam_pitch: float = -0.34
var cam_distance: float = 15.2

var joy_input: Vector2 = Vector2.ZERO
var _walk_phase: float = 0.0
var _action_swing: float = 0.0
var _current_target: Dictionary = {}
var _last_tool_drawn: int = -1

const WALK_SPEED := 5.6
const GRAVITY := 22.0
const JUMP_VEL := 7.4

func setup(wb: CourtyardWorldBuilder, veh: Vehicles3D, cast: AnimalsAndNPCs, toon_shader: Shader) -> void:
	world_builder = wb
	vehicles = veh
	living_cast = cast
	name = "PlayerCharacter"
	position = Vector3(-0.4, 0.2, 4.4)

	# Physics capsule collider
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.78, 0.0)
	add_child(col)

	_build_character_mesh(toon_shader)
	_build_orbit_camera()
	_rebuild_held_tool()

func _make_mat(shader: Shader, col: Color, rim: float = 0.24) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("rim_strength", rim)
	return m

func _build_character_mesh(shader: Shader) -> void:
	visual_root = Node3D.new()
	add_child(visual_root)

	var skin := _make_mat(shader, Color(0.99, 0.85, 0.74))
	var shirt := _make_mat(shader, Color(0.97, 0.95, 0.89))
	var shorts := _make_mat(shader, Color(0.24, 0.42, 0.62))
	var hat_straw := _make_mat(shader, Color(0.92, 0.78, 0.44))
	var ribbon := _make_mat(shader, Color(0.84, 0.24, 0.26))
	var hair := _make_mat(shader, Color(0.18, 0.14, 0.12))
	var shoes := _make_mat(shader, Color(0.45, 0.29, 0.18))

	# Torso
	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.23
	tm.height = 0.72
	torso.mesh = tm
	torso.material_override = shirt
	torso.position = Vector3(0.0, 0.92, 0.0)
	visual_root.add_child(torso)

	# Head + Hair
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.23
	hm.height = 0.46
	head.mesh = hm
	head.material_override = skin
	head.position = Vector3(0.0, 1.46, 0.0)
	visual_root.add_child(head)

	var hcap := MeshInstance3D.new()
	var hcm := SphereMesh.new()
	hcm.radius = 0.24
	hcm.height = 0.30
	hcap.mesh = hcm
	hcap.material_override = hair
	hcap.position = Vector3(0.0, 1.54, 0.04)
	visual_root.add_child(hcap)

	# Iconic countryside woven straw sunhat with red ribbon!
	var brim := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.48
	bm.bottom_radius = 0.50
	bm.height = 0.05
	brim.mesh = bm
	brim.material_override = hat_straw
	brim.position = Vector3(0.0, 1.66, 0.0)
	visual_root.add_child(brim)

	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.27
	cm.height = 0.17
	crown.mesh = cm
	crown.material_override = hat_straw
	crown.position = Vector3(0.0, 1.75, 0.0)
	visual_root.add_child(crown)

	var band := MeshInstance3D.new()
	var bdm := CylinderMesh.new()
	bdm.top_radius = 0.275
	bdm.bottom_radius = 0.28
	bdm.height = 0.05
	band.mesh = bdm
	band.material_override = ribbon
	band.position = Vector3(0.0, 1.70, 0.0)
	visual_root.add_child(band)

	# Legs
	left_leg = Node3D.new()
	left_leg.position = Vector3(-0.11, 0.56, 0.0)
	visual_root.add_child(left_leg)
	right_leg = Node3D.new()
	right_leg.position = Vector3(0.11, 0.56, 0.0)
	visual_root.add_child(right_leg)
	for leg in [left_leg, right_leg]:
		var thigh := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.075
		lm.bottom_radius = 0.065
		lm.height = 0.46
		thigh.mesh = lm
		thigh.material_override = shorts
		thigh.position = Vector3(0.0, -0.23, 0.0)
		leg.add_child(thigh)

		var foot := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.12, 0.10, 0.20)
		foot.mesh = fm
		foot.material_override = shoes
		foot.position = Vector3(0.0, -0.50, -0.04)
		leg.add_child(foot)

	# Arms + right hand tool socket
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.28, 1.18, 0.0)
	visual_root.add_child(left_arm)
	right_arm = Node3D.new()
	right_arm.position = Vector3(0.28, 1.18, 0.0)
	visual_root.add_child(right_arm)
	for arm in [left_arm, right_arm]:
		var am := MeshInstance3D.new()
		var ac := CylinderMesh.new()
		ac.top_radius = 0.055
		ac.bottom_radius = 0.05
		ac.height = 0.48
		am.mesh = ac
		am.material_override = skin
		am.position = Vector3(0.0, -0.22, 0.0)
		arm.add_child(am)

	held_tool_root = Node3D.new()
	held_tool_root.position = Vector3(0.0, -0.45, -0.10)
	right_arm.add_child(held_tool_root)

func _build_orbit_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0.0, 1.5, 0.0)
	add_child(cam_pivot)

	cam_arm = SpringArm3D.new()
	cam_arm.spring_length = cam_distance
	cam_arm.collision_mask = 0 # Keep smooth uninterrupted Ghibli camera framing
	cam_pivot.add_child(cam_arm)

	camera = Camera3D.new()
	camera.fov = 52.0
	camera.near = 0.2
	camera.far = 220.0
	camera.current = true
	cam_arm.add_child(camera)

func _rebuild_held_tool() -> void:
	_last_tool_drawn = GameState.active_tool
	for c in held_tool_root.get_children():
		c.queue_free()
	if ride_mode != RideMode.ON_FOOT:
		return

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.38, 0.20)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.32, 0.36, 0.40)

	if GameState.active_tool == GameState.ToolType.HOE:
		var handle := MeshInstance3D.new()
		var hc := CylinderMesh.new()
		hc.top_radius = 0.025
		hc.bottom_radius = 0.025
		hc.height = 0.95
		handle.mesh = hc
		handle.material_override = wood
		handle.position = Vector3(0.0, 0.0, -0.35)
		handle.rotation_degrees.x = 75.0
		held_tool_root.add_child(handle)

		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.04, 0.18)
		blade.mesh = bm
		blade.material_override = iron
		blade.position = Vector3(0.0, -0.08, -0.78)
		held_tool_root.add_child(blade)
	elif GameState.active_tool == GameState.ToolType.WATERING_CAN:
		var can_mat := StandardMaterial3D.new()
		can_mat.albedo_color = Color(0.14, 0.58, 0.88)
		var body := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.14
		bc.bottom_radius = 0.16
		bc.height = 0.28
		body.mesh = bc
		body.material_override = can_mat
		body.position = Vector3(0.0, -0.06, -0.18)
		held_tool_root.add_child(body)
	elif GameState.active_tool == GameState.ToolType.FISHING_ROD:
		var rod := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = 0.014
		rc.bottom_radius = 0.028
		rc.height = 1.85
		rod.mesh = rc
		rod.material_override = wood
		rod.position = Vector3(0.0, 0.22, -0.82)
		rod.rotation_degrees.x = 68.0
		held_tool_root.add_child(rod)
	elif GameState.active_tool == GameState.ToolType.SEEDS:
		var bag_mat := StandardMaterial3D.new()
		bag_mat.albedo_color = Color(0.84, 0.72, 0.46)
		var bag := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.24
		bag.mesh = sm
		bag.material_override = bag_mat
		bag.position = Vector3(0.0, -0.02, -0.14)
		held_tool_root.add_child(bag)

func rotate_camera(dx: float, dy: float) -> void:
	cam_yaw -= dx * 0.0065
	cam_pitch = clampf(cam_pitch - dy * 0.0055, -1.18, -0.18)

func zoom_camera(delta_dist: float) -> void:
	cam_distance = clampf(cam_distance + delta_dist, 6.2, 22.0)

func trigger_jump() -> void:
	if ride_mode == RideMode.ON_FOOT and is_on_floor():
		velocity.y = JUMP_VEL
	elif ride_mode == RideMode.SCOOTER:
		SoundSynth.play_scooter_horn()
		GameState.toast_requested.emit("滴滴~ 小电驴欢快地按了两声喇叭！")

func dismount_if_riding() -> bool:
	if ride_mode == RideMode.SCOOTER:
		ride_mode = RideMode.ON_FOOT
		vehicles.scooter_speed = 0.0
		global_position = vehicles.scooter_root.global_position + Vector3(-1.3, 0.2, 0.0)
		_rebuild_held_tool()
		GameState.toast_requested.emit("停好小电驴，漫步田园~")
		return true
	elif ride_mode == RideMode.BOAT:
		ride_mode = RideMode.ON_FOOT
		vehicles.boat_speed = 0.0
		global_position = Vector3(8.4, 0.55, -1.6)
		_rebuild_held_tool()
		SoundSynth.play_splash()
		GameState.toast_requested.emit("将小木船系好缆绳，走上了木栈道")
		return true
	return false

func perform_primary_action() -> void:
	_action_swing = 1.0

	if ride_mode == RideMode.BOAT:
		# Allow fishing directly from the boat OR disembarking at the dock!
		var dock_dist := global_position.distance_to(CourtyardWorldBuilder.DOCK_FISHING_POS)
		if dock_dist < 4.5:
			dismount_if_riding()
		else:
			SoundSynth.play_splash()
			GameState.minigame_requested.emit("fishing", {"from_boat": true})
		return

	if ride_mode == RideMode.SCOOTER:
		dismount_if_riding()
		return

	if _current_target.is_empty():
		# Even with no target right next to you, swing your tool!
		if GameState.active_tool == GameState.ToolType.HOE:
			SoundSynth.play_hoe()
		elif GameState.active_tool == GameState.ToolType.WATERING_CAN:
			SoundSynth.play_water()
		return

	var kind := String(_current_target["kind"])
	if kind == "plot":
		var plot: GardenPlot3D = _current_target["node"]
		var msg := plot.interact(GameState.active_tool)
		if msg != "":
			GameState.toast_requested.emit(msg)
	elif kind == "cat":
		var msg := living_cast.pet_cat()
		GameState.toast_requested.emit(msg)
	elif kind == "scooter":
		ride_mode = RideMode.SCOOTER
		_rebuild_held_tool()
		SoundSynth.play_scooter_horn()
		GameState.toast_requested.emit("骑上小电驴！用摇杆沿乡道兜风，点右下按钮随时下车")
	elif kind == "boat":
		ride_mode = RideMode.BOAT
		_rebuild_held_tool()
		SoundSynth.play_splash()
		GameState.toast_requested.emit("解缆摇橹！在荷塘自由泛舟，远离栈道时还可船上垂钓")
	elif kind == "dock_fish":
		SoundSynth.play_splash()
		GameState.minigame_requested.emit("fishing", {"from_boat": false})
	elif kind == "stove":
		GameState.minigame_requested.emit("cooking", {})
	elif kind == "table":
		_interact_stone_table()
	elif kind == "drying":
		_interact_drying_rack()
	elif kind == "chicken_egg":
		GameState.toast_requested.emit(living_cast.collect_chicken_eggs())
	elif kind == "duck_egg":
		GameState.toast_requested.emit(living_cast.collect_duck_eggs())
	elif kind == "npc":
		living_cast.interact_npc(_current_target["data"])
	elif kind == "farmhouse":
		GameState.advance_day()
		GameState.time_hours = 7.0
		GameState.toast_requested.emit("在白墙黛瓦的老屋美美睡了一觉，体力全满！")

func _interact_stone_table() -> void:
	# Eat a dish or chilled watermelon from inventory to recover full stamina!
	for dish in GameState.DISH_RECIPES:
		var did := String(dish["id"])
		if GameState.get_item_count(did) > 0:
			GameState.consume_item(did, 1)
			GameState.restore_stamina(float(dish["energy"]))
			SoundSynth.play_chime()
			GameState.toast_requested.emit("在石桌享用了「%s」，恢复了 %d 点体力！" % [String(dish["name"]), int(dish["energy"])])
			return
	GameState.restore_stamina(18.0)
	SoundSynth.play_water()
	GameState.toast_requested.emit("在石桌喝了一杯凉井水冰茶，清爽提神（体力 +18）")

func _interact_drying_rack() -> void:
	# First collect any finished dried goods
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) != "" and float(sl["progress"]) >= 1.0:
			var out_id := String(sl["output"])
			sl["item"] = ""
			sl["output"] = ""
			sl["progress"] = 0.0
			GameState.add_item(out_id, 1)
			world_builder.refresh_drying_trays()
			SoundSynth.play_chime()
			GameState.toast_requested.emit("从竹匾收下了晒得金黄的「%s」！" % GameState.get_item_name(out_id))
			GameState.save_game()
			return
	# Otherwise place fresh carp or cabbage on an empty tray
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) == "":
			if GameState.consume_item("carp", 1):
				sl["item"] = "carp"
				sl["output"] = "dried_fish"
				sl["progress"] = 0.05
				world_builder.refresh_drying_trays()
				SoundSynth.play_chime()
				GameState.toast_requested.emit("把一条活鲫鱼摊上了竹匾，晒成小白最爱的腊鱼干！")
				return
			elif GameState.consume_item("cabbage", 1):
				sl["item"] = "cabbage"
				sl["output"] = "preserved_greens"
				sl["progress"] = 0.05
				world_builder.refresh_drying_trays()
				SoundSynth.play_chime()
				GameState.toast_requested.emit("把大白菜摊上竹架日晒，准备制作江南梅干菜！")
				return
			else:
				GameState.toast_requested.emit("竹匾空着呢，钓到【活鲫鱼】或种出【大白菜】就能拿来晒干货！")
				return
	GameState.toast_requested.emit("3 个竹匾都在日光下慢慢晾晒中…")

func _physics_process(delta: float) -> void:
	if _last_tool_drawn != GameState.active_tool:
		_rebuild_held_tool()

	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_2d := joy_input if joy_input.length() > 0.08 else kb
	if move_2d.length() > 1.0:
		move_2d = move_2d.normalized()

	var cam_basis := Basis(Vector3.UP, cam_yaw)
	var move_dir := (cam_basis * Vector3(move_2d.x, 0.0, move_2d.y))
	move_dir.y = 0.0

	if ride_mode == RideMode.ON_FOOT:
		_process_on_foot(delta, move_dir)
	elif ride_mode == RideMode.SCOOTER:
		_process_scooter(delta, move_dir)
	elif ride_mode == RideMode.BOAT:
		_process_boat(delta, move_dir)

	# Smooth orbit camera update
	cam_pivot.rotation.y = cam_yaw
	cam_pivot.rotation.x = cam_pitch
	cam_arm.spring_length = lerpf(cam_arm.spring_length, cam_distance, delta * 9.0)

	# Action arm swing animation
	if _action_swing > 0.0:
		_action_swing = maxf(0.0, _action_swing - delta * 3.8)
		right_arm.rotation.x = -sin(_action_swing * PI) * 1.45

	_update_proximity_prompt()

func _process_on_foot(delta: float, move_dir: Vector3) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	if move_dir.length() > 0.05:
		var spd := WALK_SPEED
		velocity.x = lerpf(velocity.x, move_dir.x * spd, delta * 11.0)
		velocity.z = lerpf(velocity.z, move_dir.z * spd, delta * 11.0)
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, delta * 12.0)

		_walk_phase += delta * 10.5
		left_leg.rotation.x = sin(_walk_phase) * 0.58
		right_leg.rotation.x = -sin(_walk_phase) * 0.58
		left_arm.rotation.x = -sin(_walk_phase) * 0.45
		if _action_swing <= 0.0:
			right_arm.rotation.x = sin(_walk_phase) * 0.45
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 12.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, delta * 10.0)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, delta * 10.0)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.0, delta * 10.0)
		if _action_swing <= 0.0:
			right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.0, delta * 10.0)

	move_and_slide()

	# Keep protagonist safely on shore/dock (prevent walking underwater into pond)
	var on_dock := global_position.x >= 6.4 and global_position.x <= 10.7 and global_position.z >= -2.7 and global_position.z <= -0.4
	if not on_dock and global_position.x > 6.8 and global_position.z > -14.5 and global_position.z < 18.0:
		global_position.x = 6.8
	global_position.x = clampf(global_position.x, -42.0, 42.0)
	global_position.z = clampf(global_position.z, -40.0, 40.0)

func _process_scooter(delta: float, move_dir: Vector3) -> void:
	var sr := vehicles.scooter_root
	if move_dir.length() > 0.06:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		var yaw_diff := wrapf(target_yaw - sr.rotation.y, -PI, PI)
		sr.rotation.y = lerp_angle(sr.rotation.y, target_yaw, delta * 5.8)
		sr.rotation.z = lerpf(sr.rotation.z, clampf(yaw_diff * 0.35, -0.25, 0.25), delta * 7.0)
		vehicles.scooter_speed = lerpf(vehicles.scooter_speed, 12.5 * move_dir.length(), delta * 4.5)
	else:
		vehicles.scooter_speed = lerpf(vehicles.scooter_speed, 0.0, delta * 6.0)
		sr.rotation.z = lerpf(sr.rotation.z, 0.0, delta * 6.0)

	var fwd := -sr.global_transform.basis.z
	var next_pos := sr.global_position + fwd * vehicles.scooter_speed * delta
	# Keep scooter out of the lotus pond & farmhouse block
	var in_pond := next_pos.x > 6.4 and next_pos.z > -14.5 and next_pos.z < 18.5
	var in_house := next_pos.x > -5.5 and next_pos.x < 9.2 and next_pos.z > -14.8 and next_pos.z < -6.2
	if not in_pond and not in_house:
		sr.global_position.x = clampf(next_pos.x, -41.0, 41.0)
		sr.global_position.z = clampf(next_pos.z, -39.0, 39.0)
	else:
		vehicles.scooter_speed = 0.0

	global_position = sr.global_position + Vector3(0.0, 0.42, 0.0)
	visual_root.rotation.y = sr.rotation.y
	left_leg.rotation.x = -0.75
	right_leg.rotation.x = -0.75
	left_arm.rotation.x = -0.95
	right_arm.rotation.x = -0.95

func _process_boat(delta: float, move_dir: Vector3) -> void:
	var br := vehicles.boat_root
	if move_dir.length() > 0.06:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		br.rotation.y = lerp_angle(br.rotation.y, target_yaw, delta * 3.2)
		vehicles.boat_speed = lerpf(vehicles.boat_speed, 5.2 * move_dir.length(), delta * 3.0)
	else:
		vehicles.boat_speed = lerpf(vehicles.boat_speed, 0.0, delta * 2.4)

	var fwd := -br.global_transform.basis.z
	var next_pos := br.global_position + fwd * vehicles.boat_speed * delta
	# Stay smoothly within the turquoise lotus pond & willow channel
	br.global_position.x = clampf(next_pos.x, 10.6, 29.5)
	br.global_position.z = clampf(next_pos.z, -12.8, 16.2)

	global_position = br.global_position + Vector3(0.0, 0.35, 0.0)
	visual_root.rotation.y = br.rotation.y
	left_leg.rotation.x = -0.85
	right_leg.rotation.x = -0.85
	left_arm.rotation.x = -0.65 + sin(Time.get_ticks_msec() * 0.006) * (0.25 if absf(vehicles.boat_speed) > 0.3 else 0.0)
	right_arm.rotation.x = -0.65 + sin(Time.get_ticks_msec() * 0.006) * (0.25 if absf(vehicles.boat_speed) > 0.3 else 0.0)

func _update_proximity_prompt() -> void:
	for p in world_builder.garden_plots:
		p.set_highlighted(false)

	if ride_mode == RideMode.SCOOTER:
		_current_target = {}
		prompt_updated.emit("🛵 停放小电驴下车（空格/跳键按喇叭）", true, "骑电驴兜风中")
		return
	if ride_mode == RideMode.BOAT:
		_current_target = {}
		var dock_d := global_position.distance_to(CourtyardWorldBuilder.DOCK_FISHING_POS)
		if dock_d < 4.5:
			prompt_updated.emit("⚓ 靠岸上木栈道", true, "荷塘泛舟中")
		else:
			prompt_updated.emit("🎣 在船上甩竿垂钓", true, "荷塘泛舟中")
		return

	var best_dist := 3.2
	var best: Dictionary = {}

	# Check 6 3D garden plots
	for plot in world_builder.garden_plots:
		var d := global_position.distance_to(plot.global_position)
		if d < 2.45 and d < best_dist:
			best_dist = d
			best = {"kind": "plot", "node": plot, "label": plot.get_prompt_text(GameState.active_tool)}

	# Check White Cat 小白
	if living_cast.cat_node:
		var dc := global_position.distance_to(living_cast.cat_node.global_position)
		if dc < 2.3 and dc < best_dist:
			best_dist = dc
			var has_fish := GameState.get_item_count("dried_fish") > 0
			best = {"kind": "cat", "label": "🐱 蹲下撸小白猫" + ("（喂腊鱼干）" if has_fish else "")}

	# Check Rideable Electric Scooter
	var ds := global_position.distance_to(vehicles.scooter_root.global_position)
	if ds < 2.5 and ds < best_dist:
		best_dist = ds
		best = {"kind": "scooter", "label": "🛵 骑上小电驴兜风"}

	# Check Rowable Wooden Boat
	var db := global_position.distance_to(vehicles.boat_root.global_position)
	if db < 3.6 and db < best_dist:
		best_dist = db
		best = {"kind": "boat", "label": "🚣 登船划向荷塘深处"}

	# Check Wooden Dock Fishing Spot
	var df := global_position.distance_to(CourtyardWorldBuilder.DOCK_FISHING_POS)
	if df < 2.6 and df < best_dist:
		best_dist = df
		best = {"kind": "dock_fish", "label": "🎣 在木栈道甩竿钓鱼"}

	# Check Porch Wood-Fired Country Stove (Cooking Minigame)
	var dst := global_position.distance_to(CourtyardWorldBuilder.STOVE_POS)
	if dst < 2.7 and dst < best_dist:
		best_dist = dst
		best = {"kind": "stove", "label": "🔥 农家土灶生火炒菜"}

	# Check Stone Table
	var dt := global_position.distance_to(CourtyardWorldBuilder.STONE_TABLE_POS)
	if dt < 2.7 and dt < best_dist:
		best_dist = dt
		best = {"kind": "table", "label": "🍉 在石桌品茶吃瓜恢复体力"}

	# Check Bamboo Drying Rack
	var dr := global_position.distance_to(CourtyardWorldBuilder.DRYING_RACK_POS)
	if dr < 3.3 and dr < best_dist:
		best_dist = dr
		best = {"kind": "drying", "label": "🧺 竹架晒网（晾晒/收干货）"}

	# Check Farm Eggs & Duck Eggs
	if living_cast.chicken_eggs_ready > 0 and living_cast.egg_mesh:
		var de := global_position.distance_to(living_cast.egg_mesh.global_position)
		if de < 2.4 and de < best_dist:
			best_dist = de
			best = {"kind": "chicken_egg", "label": "🥚 拾取新鲜土鸡蛋（%d枚）" % living_cast.chicken_eggs_ready}

	if living_cast.duck_eggs_ready > 0 and living_cast.duck_egg_mesh:
		var dde := global_position.distance_to(living_cast.duck_egg_mesh.global_position)
		if dde < 2.6 and dde < best_dist:
			best_dist = dde
			best = {"kind": "duck_egg", "label": "🪺 拾取柳岸青壳鸭蛋（%d枚）" % living_cast.duck_eggs_ready}

	# Check Visiting 3D Story NPCs
	for nd in living_cast.npcs:
		var n: Node3D = nd["node"]
		var dn := global_position.distance_to(n.global_position)
		if dn < 2.9 and dn < best_dist:
			best_dist = dn
			best = {"kind": "npc", "data": nd, "label": "💬 与「%s」交谈" % String(nd["name"])}

	# Check Farmhouse front door (sleep to next day)
	var dh := global_position.distance_to(CourtyardWorldBuilder.FARMHOUSE_DOOR_POS)
	if dh < 2.4 and dh < best_dist:
		best_dist = dh
		best = {"kind": "farmhouse", "label": "🏡 回屋歇息到明天清晨"}

	_current_target = best
	if best.is_empty():
		prompt_updated.emit("漫步小院 · 靠近菜地、池塘、小猫、电驴或乡邻互动", false, "徒步漫游")
	else:
		if String(best["kind"]) == "plot":
			(best["node"] as GardenPlot3D).set_highlighted(true)
		prompt_updated.emit(String(best["label"]), true, "徒步漫游")
