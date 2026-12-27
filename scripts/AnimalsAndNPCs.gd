class_name AnimalsAndNPCs
extends Node3D

var cat_node: Node3D
var cat_tail: Node3D
var _cat_target: Vector3 = Vector3(1.8, 0.08, 3.6)
var _cat_pause: float = 3.0
var _cat_pet_timer: float = 0.0

var chickens: Array[Dictionary] = []
var waterfowl: Array[Dictionary] = []
var egg_mesh: MeshInstance3D
var duck_egg_mesh: MeshInstance3D
var chicken_eggs_ready: int = 1
var duck_eggs_ready: int = 1
var _egg_acc: float = 0.0
var _duck_egg_acc: float = 0.0

var npcs: Array[Dictionary] = []
var _anim_t: float = 0.0

const CAT_HOME := Vector3(1.8, 0.08, 3.6)

func build_living_cast(toon_shader: Shader) -> void:
	_build_white_cat(toon_shader)
	_build_poultry(toon_shader)
	_build_waterfowl(toon_shader)
	_build_npcs(toon_shader)

func _mat(shader: Shader, col: Color, rim: float = 0.22) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("rim_strength", rim)
	return m

func _build_white_cat(shader: Shader) -> void:
	cat_node = Node3D.new()
	cat_node.name = "WhiteCatXiaobai"
	cat_node.position = CAT_HOME
	add_child(cat_node)

	var white := _mat(shader, Color(0.98, 0.97, 0.94), 0.28)
	var pink := _mat(shader, Color(0.96, 0.68, 0.74), 0.15)
	var eye := _mat(shader, Color(0.18, 0.15, 0.12), 0.1)

	# Body
	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.22
	bm.height = 0.68
	body.mesh = bm
	body.material_override = white
	body.position = Vector3(0.0, 0.28, 0.0)
	body.rotation_degrees.x = 90.0
	cat_node.add_child(body)

	# Head
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.21
	hm.height = 0.40
	head.mesh = hm
	head.material_override = white
	head.position = Vector3(0.0, 0.44, -0.34)
	cat_node.add_child(head)

	# Pointed ears
	for sx in [-0.11, 0.11]:
		var ear := MeshInstance3D.new()
		var em := PrismMesh.new()
		em.size = Vector3(0.11, 0.14, 0.06)
		ear.mesh = em
		ear.material_override = white
		ear.position = Vector3(sx, 0.62, -0.34)
		ear.rotation_degrees.z = -12.0 if sx > 0.0 else 12.0
		cat_node.add_child(ear)

		var e_eye := MeshInstance3D.new()
		var eym := SphereMesh.new()
		eym.radius = 0.028
		eym.height = 0.056
		e_eye.mesh = eym
		e_eye.material_override = eye
		e_eye.position = Vector3(sx * 0.72, 0.46, -0.52)
		cat_node.add_child(e_eye)

	# Pink nose
	var nose := MeshInstance3D.new()
	var nm := SphereMesh.new()
	nm.radius = 0.024
	nm.height = 0.048
	nose.mesh = nm
	nose.material_override = pink
	nose.position = Vector3(0.0, 0.41, -0.54)
	cat_node.add_child(nose)

	# 4 paws
	for px in [-0.12, 0.12]:
		for pz in [-0.20, 0.20]:
			var paw := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.05
			pm.bottom_radius = 0.055
			pm.height = 0.22
			paw.mesh = pm
			paw.material_override = white
			paw.position = Vector3(px, 0.11, pz)
			cat_node.add_child(paw)

	# Animated upright curving tail
	cat_tail = Node3D.new()
	cat_tail.position = Vector3(0.0, 0.34, 0.30)
	cat_node.add_child(cat_tail)
	var tail_m := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.032
	tm.bottom_radius = 0.045
	tm.height = 0.46
	tail_m.mesh = tm
	tail_m.material_override = white
	tail_m.position = Vector3(0.0, 0.20, 0.08)
	tail_m.rotation_degrees.x = -24.0
	cat_tail.add_child(tail_m)

func pet_cat() -> String:
	_cat_pet_timer = 2.6
	_cat_pause = 4.5
	SoundSynth.play_cat_meow()

	# Feed dried fish automatically if carrying one & affection boosts big!
	var msg := ""
	if GameState.get_item_count("dried_fish") > 0 and randf() < 0.45:
		GameState.consume_item("dried_fish", 1)
		GameState.cat_affection += 12
		GameState.add_coins(48)
		msg = "小白开心地吃掉了咸香腊鱼干！亲密度 +12，蹭蹭你并叼来 🪙 48！"
	else:
		GameState.cat_affection += 3
		var quotes := [
			"小白呼噜呼噜地蹭着你的手心：『喵~ 阳光晒得石板暖烘烘的！』",
			"小白翻出软乎乎的白肚皮让你挠下巴，尾巴开心地摇个不停~",
			"小白蹭了蹭你的裤脚，顺手给你叼来了一枚亮晶晶的铜钱！"
		]
		msg = quotes[randi() % quotes.size()]
		if randf() < 0.4:
			GameState.add_coins(15)
	_spawn_hearts(cat_node.global_position + Vector3(0.0, 0.85, 0.0))
	GameState.save_game()
	return msg

func _spawn_hearts(pos: Vector3) -> void:
	for i in range(5):
		var h := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		h.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.42, 0.58)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.42, 0.58)
		h.material_override = m
		h.position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.25), randf_range(-0.3, 0.3))
		add_child(h)
		var tw := create_tween()
		tw.tween_property(h, "position", h.position + Vector3(0.0, 1.15, 0.0), 0.9)
		tw.parallel().tween_property(h, "scale", Vector3.ZERO, 0.9)
		tw.tween_callback(h.queue_free)

func _build_poultry(shader: Shader) -> void:
	var specs := [
		{"pos": Vector3(-2.4, 0.0, -2.5), "col": Color(0.18, 0.20, 0.22), "rooster": true},
		{"pos": Vector3(-4.2, 0.0, -3.2), "col": Color(0.95, 0.92, 0.85), "rooster": false},
		{"pos": Vector3(-1.2, 0.0, -4.4), "col": Color(0.76, 0.52, 0.30), "rooster": false},
		{"pos": Vector3(-4.8, 0.0, 1.8), "col": Color(0.92, 0.84, 0.72), "rooster": false}
	]
	var red := _mat(shader, Color(0.88, 0.16, 0.16))
	var beak := _mat(shader, Color(0.95, 0.68, 0.14))

	for sp in specs:
		var root := Node3D.new()
		root.position = sp["pos"]
		add_child(root)
		var bm := _mat(shader, sp["col"])
		var body := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.24 if sp["rooster"] else 0.21
		sm.height = 0.42
		body.mesh = sm
		body.scale = Vector3(0.95, 0.85, 1.25)
		body.material_override = bm
		body.position = Vector3(0.0, 0.28, 0.0)
		root.add_child(body)

		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.12
		hm.height = 0.24
		head.mesh = hm
		head.material_override = _mat(shader, Color(0.68, 0.32, 0.12)) if sp["rooster"] else bm
		head.position = Vector3(0.0, 0.48, -0.22)
		root.add_child(head)

		var comb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.04, 0.10 if sp["rooster"] else 0.05, 0.11)
		comb.mesh = cm
		comb.material_override = red
		comb.position = Vector3(0.0, 0.60, -0.22)
		root.add_child(comb)

		var bk := MeshInstance3D.new()
		var bkm := PrismMesh.new()
		bkm.size = Vector3(0.06, 0.09, 0.06)
		bk.mesh = bkm
		bk.material_override = beak
		bk.position = Vector3(0.0, 0.47, -0.35)
		bk.rotation_degrees.x = -90.0
		root.add_child(bk)

		chickens.append({
			"node": root,
			"target": Vector3(randf_range(-6.0, 3.0), 0.0, randf_range(-5.5, 3.5)),
			"pause": randf_range(1.0, 3.5),
			"phase": randf() * TAU
		})

	# Visible farm egg cluster in the sandy yard
	egg_mesh = MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.14
	em.height = 0.32
	egg_mesh.mesh = em
	var egg_m := StandardMaterial3D.new()
	egg_m.albedo_color = Color(0.98, 0.92, 0.75)
	egg_m.emission_enabled = true
	egg_m.emission = Color(0.95, 0.84, 0.45)
	egg_m.emission_energy_multiplier = 0.35
	egg_mesh.material_override = egg_m
	egg_mesh.position = Vector3(-4.2, 0.16, -4.8)
	add_child(egg_mesh)

func _build_waterfowl(shader: Shader) -> void:
	var white := _mat(shader, Color(0.98, 0.98, 0.96), 0.25)
	var duck_col := _mat(shader, Color(0.56, 0.40, 0.25), 0.20)
	var duck_head := _mat(shader, Color(0.18, 0.46, 0.30), 0.24)
	var orange := _mat(shader, Color(0.96, 0.58, 0.12))

	var specs := [
		{"pos": Vector3(13.0, 0.14, 3.2), "goose": true},
		{"pos": Vector3(16.2, 0.14, 5.8), "goose": true},
		{"pos": Vector3(14.5, 0.14, 7.6), "goose": false},
		{"pos": Vector3(18.0, 0.14, -4.2), "goose": false},
		{"pos": Vector3(12.8, 0.14, -6.5), "goose": false}
	]
	for sp in specs:
		var root := Node3D.new()
		root.position = sp["pos"]
		add_child(root)
		var is_g := bool(sp["goose"])
		var body := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.30 if is_g else 0.22
		sm.height = 0.42
		body.mesh = sm
		body.scale = Vector3(0.9, 0.72, 1.35)
		body.material_override = white if is_g else duck_col
		body.position = Vector3(0.0, 0.14, 0.0)
		root.add_child(body)

		var neck := MeshInstance3D.new()
		var nm := CylinderMesh.new()
		nm.top_radius = 0.075 if is_g else 0.065
		nm.bottom_radius = 0.095 if is_g else 0.08
		nm.height = 0.45 if is_g else 0.24
		neck.mesh = nm
		neck.material_override = white if is_g else duck_head
		neck.position = Vector3(0.0, 0.36 if is_g else 0.26, -0.26)
		root.add_child(neck)

		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.12 if is_g else 0.10
		hm.height = 0.22
		head.mesh = hm
		head.material_override = white if is_g else duck_head
		head.position = Vector3(0.0, 0.58 if is_g else 0.38, -0.30)
		root.add_child(head)

		var bk := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.06, 0.18)
		bk.mesh = bm
		bk.material_override = orange
		bk.position = Vector3(0.0, 0.55 if is_g else 0.36, -0.44)
		root.add_child(bk)

		waterfowl.append({
			"node": root,
			"target": Vector3(randf_range(10.5, 23.0), 0.14, randf_range(-8.0, 12.0)),
			"phase": randf() * TAU,
			"speed": 1.3 if is_g else 1.6
		})

	duck_egg_mesh = MeshInstance3D.new()
	var dem := SphereMesh.new()
	dem.radius = 0.15
	dem.height = 0.34
	duck_egg_mesh.mesh = dem
	var de_mat := StandardMaterial3D.new()
	de_mat.albedo_color = Color(0.68, 0.90, 0.88)
	de_mat.emission_enabled = true
	de_mat.emission = Color(0.45, 0.88, 0.85)
	de_mat.emission_energy_multiplier = 0.35
	duck_egg_mesh.material_override = de_mat
	duck_egg_mesh.position = Vector3(6.8, 0.18, 7.2)
	add_child(duck_egg_mesh)

func _build_npcs(shader: Shader) -> void:
	var npc_defs := [
		{
			"id": "grandma_wang",
			"name": "隔壁王奶奶",
			"role": "热心肠老邻",
			"pos": Vector3(-5.8, 0.0, -14.2),
			"rot_y": 15.0,
			"shirt": Color(0.48, 0.34, 0.56),
			"hair": Color(0.84, 0.84, 0.86),
			"quest_id": "q_grandma_veggies",
			"need_item": "bokchoy",
			"need_count": 2,
			"reward": 120,
			"intro": [
				"囡囡呀，回到外婆这间老院子住得还习惯吗？看这阳光照在稻田上真亮堂！",
				"菜园里那几畦土肥得很，帮奶奶摘 2 份新鲜【嫩青菜】来，奶奶给你 120 铜钱！"
			],
			"done": [
				"哎哟，这嫩青菜水灵灵的还挂着露珠呢！拿好铜钱，中午奶奶请你喝汤呀！",
				"对了，闲了可以骑门口那辆小电驴去稻田乡道兜兜风，傍晚看夕阳最美啦。"
			]
		},
		{
			"id": "postman_ming",
			"name": "邮递员阿明",
			"role": "乡道信使",
			"pos": Vector3(-13.8, 0.0, -16.8),
			"rot_y": -45.0,
			"shirt": Color(0.18, 0.54, 0.34),
			"hair": Color(0.16, 0.14, 0.12),
			"quest_id": "q_ming_watermelon",
			"need_item": "chilled_watermelon",
			"need_count": 1,
			"reward": 240,
			"intro": [
				"嘿！你就是新搬回盛夏小院的主人吧？这封村委会寄来的夏日手账请收好！",
				"太阳真晒呀，如果你能在农舍灶台做 1 份【冰镇西瓜凉茶】给我解暑，我付你 240 铜钱！"
			],
			"done": [
				"哇——冰凉清甜，一口下去整个人都透心凉了！这是 240 铜钱，下回送信我还来串门！",
				"木栈道那艘小木船修得可结实了，有空划去荷塘深处逛逛吧！"
			]
		},
		{
			"id": "painter_lin",
			"name": "写生画家林川",
			"role": "寻夏游人",
			"pos": Vector3(6.2, 0.0, 5.4),
			"rot_y": -75.0,
			"shirt": Color(0.88, 0.82, 0.68),
			"hair": Color(0.24, 0.18, 0.14),
			"quest_id": "q_lin_carp",
			"need_item": "carp",
			"need_count": 1,
			"reward": 180,
			"intro": [
				"你好！你家这座白墙黛瓦的小院配荷塘垂柳，简直像从动画电影里走出来的一样。",
				"我想画一幅《荷塘跃鱼图》，能去木栈道甩竿帮我钓 1 条【活鲫鱼】作写生参考吗？酬劳 180 铜钱！"
			],
			"done": [
				"太棒了！这鳞片在阳光下闪闪发光，画完我把春夏秋冬四季的小院都收录进画册里！",
				"你可以随时切换四季，看看秋日金黄稻浪和冬日飘雪的小院有多迷人。"
			]
		}
	]

	var skin := _mat(shader, Color(0.98, 0.84, 0.72))
	var pants := _mat(shader, Color(0.24, 0.30, 0.38))

	for nd in npc_defs:
		var root := Node3D.new()
		root.name = "NPC_" + String(nd["id"])
		root.position = nd["pos"]
		root.rotation_degrees.y = float(nd["rot_y"])
		add_child(root)

		var shirt_m := _mat(shader, nd["shirt"])
		var hair_m := _mat(shader, nd["hair"])

		# Stylized 3D character mesh
		var torso := MeshInstance3D.new()
		var tm := CapsuleMesh.new()
		tm.radius = 0.26
		tm.height = 0.85
		torso.mesh = tm
		torso.material_override = shirt_m
		torso.position = Vector3(0.0, 0.98, 0.0)
		root.add_child(torso)

		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.25
		hm.height = 0.50
		head.mesh = hm
		head.material_override = skin
		head.position = Vector3(0.0, 1.56, 0.0)
		root.add_child(head)

		var hair := MeshInstance3D.new()
		var hrm := SphereMesh.new()
		hrm.radius = 0.27
		hrm.height = 0.34
		hair.mesh = hrm
		hair.material_override = hair_m
		hair.position = Vector3(0.0, 1.66, 0.03)
		root.add_child(hair)

		for lx in [-0.11, 0.11]:
			var leg := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.08
			lm.bottom_radius = 0.07
			lm.height = 0.58
			leg.mesh = lm
			leg.material_override = pants
			leg.position = Vector3(lx, 0.30, 0.0)
			root.add_child(leg)

		# Floating overhead name / quest indicator
		var lbl := Label3D.new()
		lbl.text = String(nd["name"])
		lbl.font_size = 36
		lbl.pixel_size = 0.0085
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(1.0, 0.98, 0.88)
		lbl.outline_modulate = Color(0.24, 0.16, 0.10)
		lbl.outline_size = 10
		lbl.position = Vector3(0.0, 2.22, 0.0)
		root.add_child(lbl)

		nd["node"] = root
		npcs.append(nd)

func interact_npc(npc_data: Dictionary) -> void:
	var qid := String(npc_data["quest_id"])
	var need_item := String(npc_data["need_item"])
	var need_count := int(npc_data["need_count"])
	var reward := int(npc_data["reward"])
	var completed := GameState.completed_quests.has(qid)

	if not completed and GameState.get_item_count(need_item) >= need_count:
		GameState.consume_item(need_item, need_count)
		GameState.complete_quest(qid, reward)
		SoundSynth.play_chime()
		GameState.dialogue_requested.emit(
			String(npc_data["name"]),
			String(npc_data["role"]),
			npc_data["done"],
			reward,
			qid
		)
	elif completed:
		GameState.dialogue_requested.emit(
			String(npc_data["name"]),
			String(npc_data["role"]),
			npc_data["done"],
			0,
			""
		)
	else:
		GameState.dialogue_requested.emit(
			String(npc_data["name"]),
			String(npc_data["role"]),
			npc_data["intro"],
			0,
			""
		)

func collect_chicken_eggs() -> String:
	if chicken_eggs_ready <= 0:
		return "鸡群正在晒太阳啄米，稍后再来收土鸡蛋吧！"
	var qty := chicken_eggs_ready
	chicken_eggs_ready = 0
	GameState.add_item("egg", qty)
	SoundSynth.play_chime()
	return "收起了 %d 枚热乎乎的【土鸡蛋】！" % qty

func collect_duck_eggs() -> String:
	if duck_eggs_ready <= 0:
		return "大白鹅和花鸭正在荷塘戏水，稍后再来柳岸收鸭蛋吧！"
	var qty := duck_eggs_ready
	duck_eggs_ready = 0
	GameState.add_item("duck_egg", qty)
	SoundSynth.play_splash()
	return "在柳岸草窝捡到了 %d 枚【青壳鸭蛋】！" % qty

func _process(delta: float) -> void:
	_anim_t += delta

	# Egg timers
	_egg_acc += delta
	if _egg_acc >= 28.0:
		_egg_acc = 0.0
		chicken_eggs_ready = mini(5, chicken_eggs_ready + 1)
	if egg_mesh:
		egg_mesh.visible = chicken_eggs_ready > 0
		egg_mesh.position.y = 0.16 + sin(_anim_t * 3.5) * 0.03

	_duck_egg_acc += delta
	if _duck_egg_acc >= 32.0:
		_duck_egg_acc = 0.0
		duck_eggs_ready = mini(5, duck_eggs_ready + 1)
	if duck_egg_mesh:
		duck_egg_mesh.visible = duck_eggs_ready > 0
		duck_egg_mesh.position.y = 0.18 + sin(_anim_t * 3.2 + 1.0) * 0.03

	# Animate White Cat 小白
	if cat_node:
		if _cat_pet_timer > 0.0:
			_cat_pet_timer = maxf(0.0, _cat_pet_timer - delta)
			cat_node.position.y = 0.08 + absf(sin(_anim_t * 10.0)) * 0.16
			cat_tail.rotation.z = sin(_anim_t * 12.0) * 0.45
		else:
			cat_node.position.y = 0.08
			cat_tail.rotation.z = sin(_anim_t * 2.4) * 0.25
			if _cat_pause > 0.0:
				_cat_pause -= delta
			else:
				var diff := _cat_target - cat_node.position
				diff.y = 0.0
				if diff.length() < 0.25:
					_cat_pause = randf_range(3.5, 7.0)
					_cat_target = Vector3(randf_range(-2.2, 4.2), 0.08, randf_range(-0.5, 4.8))
				else:
					var dir := diff.normalized()
					cat_node.position += dir * 1.15 * delta
					cat_node.rotation.y = lerp_angle(cat_node.rotation.y, atan2(-dir.x, -dir.z), delta * 6.0)

	# Animate Chickens
	for ch in chickens:
		var node: Node3D = ch["node"]
		var p: float = ch["pause"]
		if p > 0.0:
			ch["pause"] = p - delta
			# Pecking head bob
			node.rotation.x = maxf(0.0, sin(_anim_t * 8.0 + float(ch["phase"]))) * 0.22
		else:
			node.rotation.x = 0.0
			var diff: Vector3 = ch["target"] - node.position
			diff.y = 0.0
			if diff.length() < 0.35:
				ch["pause"] = randf_range(1.6, 3.8)
				ch["target"] = Vector3(randf_range(-6.2, 3.6), 0.0, randf_range(-5.5, 3.2))
			else:
				var dir := diff.normalized()
				node.position += dir * 1.35 * delta
				node.position.y = absf(sin(_anim_t * 9.0 + float(ch["phase"]))) * 0.07
				node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.z), delta * 7.0)

	# Animate Pond Geese & Ducks
	for wf in waterfowl:
		var node: Node3D = wf["node"]
		var diff: Vector3 = wf["target"] - node.position
		diff.y = 0.0
		if diff.length() < 0.55:
			wf["target"] = Vector3(randf_range(10.5, 24.0), 0.14, randf_range(-9.5, 13.0))
		else:
			var dir := diff.normalized()
			node.position += dir * float(wf["speed"]) * delta
			node.position.y = 0.14 + sin(_anim_t * 3.0 + float(wf["phase"])) * 0.035
			node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.z), delta * 3.5)

	# Subtle idle breathing on NPCs
	for nd in npcs:
		var n: Node3D = nd["node"]
		n.scale.y = 1.0 + sin(_anim_t * 2.1 + n.position.x) * 0.015
