class_name HD2DWorld
extends Node2D

signal prompt_updated(label_text: String, can_act: bool, mode_str: String)

enum RideMode { ON_FOOT, SCOOTER, BOAT }

const MAP_W := 2304.0
const MAP_H := 1728.0

# Exact pixel coordinates verified on hd2d_world_grid.jpg (2304x1728)
const PLOT_POSITIONS: Array[Vector2] = [
	Vector2(680.0, 1149.0),
	Vector2(788.0, 1230.0),
	Vector2(894.0, 1317.0),
	Vector2(1005.0, 1408.0),
	Vector2(449.0, 1241.0),
	Vector2(558.0, 1327.0),
	Vector2(668.0, 1420.0),
	Vector2(783.0, 1517.0)
]

const TRAY_POSITIONS: Array[Vector2] = [
	Vector2(855.0, 956.0),
	Vector2(940.0, 968.0),
	Vector2(1005.0, 937.0)
]

const DRYING_POS := Vector2(933.0, 959.0)
const STONE_TABLE_POS := Vector2(1115.0, 1130.0)
const STOVE_POS := Vector2(1435.0, 738.0)
const FARMHOUSE_DOOR_POS := Vector2(1322.0, 745.0)
const DOCK_POS := Vector2(1522.0, 908.0)
const SCOOTER_HOME := Vector2(1262.0, 872.0)
const BOAT_HOME := Vector2(1635.0, 946.0)
const CAT_HOME := Vector2(1176.0, 1262.0)

var tex: Dictionary = {}
var ui_font: Font
var ysort_root: Node2D
var fx_layer: Node2D
var night_glow_layer: Node2D
var atmosphere_rect: ColorRect
var atmosphere_mat: ShaderMaterial
var pond_shimmer_mat: ShaderMaterial

# Hero & Camera
var player_node: Node2D
var player_sprite: Sprite2D
var player_shadow: Sprite2D
var scooter_headlight_glow: Sprite2D
var camera: Camera2D
var ride_mode: int = RideMode.ON_FOOT
var joy_input: Vector2 = Vector2.ZERO
var facing_dir: Vector2 = Vector2(0.0, 1.0)
var walk_phase: float = 0.0
var action_timer: float = 0.0
var jump_offset: float = 0.0
var jump_vel: float = 0.0
var cam_zoom_target: float = 0.72

# Parked vehicles (hidden when mounted!)
var scooter_node: Node2D
var boat_node: Node2D
var table_feast_sprite: Sprite2D
var drying_sprites: Array[Sprite2D] = []
var plot_visuals: Array[Dictionary] = []
var plot_highlight: Polygon2D

# Living cast
var cat_node: Node2D
var cat_sprite: Sprite2D
var cat_target: Vector2 = CAT_HOME
var cat_pause: float = 3.0
var cat_happy_timer: float = 0.0

var chickens: Array[Dictionary] = []
var waterfowl: Array[Dictionary] = []
var npcs: Array[Dictionary] = []
var chicken_eggs_ready: int = 1
var duck_eggs_ready: int = 1
var chicken_egg_node: Node2D
var duck_egg_node: Node2D
var _egg_acc: float = 0.0
var _duck_acc: float = 0.0

# Ambient particles & dynamic ripples
var butterflies: Array[Dictionary] = []
var fireflies: Array[Dictionary] = []
var rain_drops: Array[Dictionary] = []
var seasonal_flakes: Array[Dictionary] = []
var wake_ripples: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var _wake_acc: float = 0.0
var _anim_t: float = 0.0
var _current_target: Dictionary = {}

func _ready() -> void:
	_load_textures()
	_build_map_and_water()
	_build_ysort_entities()
	_build_night_glow_and_atmosphere()
	_init_ambient_life()
	refresh_table_dishes()
	refresh_drying_trays()

func _load_textures() -> void:
	ui_font = load("res://assets/fonts/chinese_ui.ttc")
	var names: Array[String] = [
		"world_map.jpg", "shadow_oval.png", "light_glow.png",
		"hero_front.png", "hero_side.png", "hero_back.png", "hero_water.png",
		"hero_scooter.png", "hero_boat.png",
		"white_cat.png", "rooster.png", "hen.png", "goose.png", "duck.png",
		"scooter.png", "rowboat.png", "table_feast.png", "drying_fish_tray.png",
		"crop_bokchoy.png", "crop_scallion.png", "crop_eggplant.png",
		"crop_cabbage.png", "crop_tomato.png", "crop_watermelon.png",
		"npc_grandma.png", "npc_postman.png", "npc_painter.png"
	]
	for n in names:
		tex[n] = load("res://assets/hd2d/" + n)

func _build_map_and_water() -> void:
	var bg := Sprite2D.new()
	bg.texture = tex["world_map.jpg"]
	bg.centered = false
	bg.scale = Vector2(2.0, 2.0)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(bg)

	# Animated turquoise water shimmer overlay masked smoothly over the right-side lotus pond
	var pond_rect := ColorRect.new()
	pond_rect.position = Vector2(1310.0, 490.0)
	pond_rect.size = Vector2(1010.0, 1240.0)
	pond_shimmer_mat = ShaderMaterial.new()
	pond_shimmer_mat.shader = load("res://shaders/hd2d_pond_shimmer.gdshader")
	pond_rect.material = pond_shimmer_mat
	add_child(pond_rect)

	# Highlight polygon aligned to the painted isometric soil beds (bottom-left to top-right)
	plot_highlight = Polygon2D.new()
	plot_highlight.polygon = PackedVector2Array([
		Vector2(-84, 18), Vector2(24, -40), Vector2(84, -14), Vector2(-24, 44)
	])
	plot_highlight.color = Color(1.0, 0.96, 0.65, 0.30)
	plot_highlight.visible = false
	add_child(plot_highlight)

	# Custom FX draw node under Y-sort for water wakes, wet soil overlays, ripples
	fx_layer = Node2D.new()
	fx_layer.z_index = 2
	fx_layer.draw.connect(_draw_fx_underlay)
	add_child(fx_layer)

func _make_actor(sprite_key: String, target_h: float, shadow_scale: float = 0.65, foot_y_ratio: float = 0.90) -> Dictionary:
	var root := Node2D.new()
	var sh := Sprite2D.new()
	sh.texture = tex["shadow_oval.png"]
	sh.scale = Vector2(shadow_scale, shadow_scale * 0.72)
	sh.modulate = Color(1.0, 1.0, 1.0, 0.88)
	root.add_child(sh)

	var sp := Sprite2D.new()
	var t: Texture2D = tex[sprite_key]
	sp.texture = t
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var s := target_h / maxf(1.0, float(t.get_height()))
	sp.scale = Vector2(s, s)
	sp.offset = Vector2(0.0, -float(t.get_height()) * (foot_y_ratio - 0.5))
	root.add_child(sp)
	return {"root": root, "sprite": sp, "shadow": sh, "base_scale": s}

func _make_world_tag(txt: String, col: Color, y_off: float = -64.0, font_sz: int = 16) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-56.0, y_off)
	lbl.custom_minimum_size = Vector2(112.0, 24.0)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.22, 0.14, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	return lbl

func _build_ysort_entities() -> void:
	ysort_root = Node2D.new()
	ysort_root.y_sort_enabled = true
	ysort_root.z_index = 5
	add_child(ysort_root)

	# 1. 8 Garden Plots with lush hand-painted crops nestled neatly along each isometric soil bed!
	var offsets: Array[Vector2] = [Vector2(-32, 12), Vector2(0, -3), Vector2(31, -17)]
	for i in range(8):
		var p_root := Node2D.new()
		p_root.position = PLOT_POSITIONS[i]
		ysort_root.add_child(p_root)

		var wet_poly := Polygon2D.new()
		wet_poly.polygon = PackedVector2Array([
			Vector2(-74, 16), Vector2(22, -34), Vector2(74, -12), Vector2(-22, 38)
		])
		wet_poly.color = Color(0.16, 0.09, 0.04, 0.22)
		wet_poly.z_index = -2
		p_root.add_child(wet_poly)

		var plant_sprites: Array[Sprite2D] = []
		for off in offsets:
			var sh := Sprite2D.new()
			sh.texture = tex["shadow_oval.png"]
			sh.position = off + Vector2(0, 12)
			sh.scale = Vector2(0.32, 0.20)
			sh.modulate = Color(0.22, 0.14, 0.06, 0.55)
			sh.visible = false
			p_root.add_child(sh)

			var sp := Sprite2D.new()
			sp.position = off
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.modulate = Color(0.95, 0.96, 0.90)
			sp.set_meta("shadow", sh)
			sp.visible = false
			p_root.add_child(sp)
			plant_sprites.append(sp)

		var ready_badge := _make_world_tag("★ 熟", Color(1.0, 0.95, 0.56), -58.0, 17)
		ready_badge.visible = false
		p_root.add_child(ready_badge)

		plot_visuals.append({
			"root": p_root,
			"wet": wet_poly,
			"sprites": plant_sprites,
			"badge": ready_badge
		})

	# 2. Bamboo Drying Pergola 3 Trays
	for i in range(3):
		var sp := Sprite2D.new()
		sp.texture = tex["drying_fish_tray.png"]
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.position = TRAY_POSITIONS[i]
		sp.scale = Vector2(0.24, 0.24)
		sp.visible = false
		ysort_root.add_child(sp)
		drying_sprites.append(sp)

	# 3. Stone Table Summer Watermelon & Tea Feast (Y-sorted cleanly!)
	var tbl_node := Node2D.new()
	tbl_node.position = STONE_TABLE_POS
	ysort_root.add_child(tbl_node)
	table_feast_sprite = Sprite2D.new()
	table_feast_sprite.texture = tex["table_feast.png"]
	table_feast_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	table_feast_sprite.scale = Vector2(0.32, 0.32)
	table_feast_sprite.position = Vector2(0.0, -34.0)
	tbl_node.add_child(table_feast_sprite)

	# 4. Parked Rideable Black Electric Scooter
	var sc := _make_actor("scooter.png", 96.0, 0.72, 0.88)
	scooter_node = sc["root"]
	scooter_node.position = SCOOTER_HOME
	ysort_root.add_child(scooter_node)

	# 5. Moored Rowable Wooden Rowboat (subtle turquoise water reflection shadow)
	var bt := _make_actor("rowboat.png", 104.0, 0.95, 0.65)
	boat_node = bt["root"]
	boat_node.position = BOAT_HOME
	var bt_sh: Sprite2D = bt["shadow"]
	bt_sh.modulate = Color(0.08, 0.36, 0.42, 0.56)
	bt_sh.position = Vector2(0.0, 12.0)
	ysort_root.add_child(boat_node)

	# 6. White Cat 小白
	var ct := _make_actor("white_cat.png", 58.0, 0.42, 0.90)
	cat_node = ct["root"]
	cat_sprite = ct["sprite"]
	cat_node.position = CAT_HOME
	ysort_root.add_child(cat_node)

	# 7. Courtyard Rooster & 3 Hens
	var ch_specs: Array[Dictionary] = [
		{"key": "rooster.png", "h": 54.0, "pos": Vector2(1065.0, 960.0)},
		{"key": "hen.png", "h": 46.0, "pos": Vector2(1180.0, 930.0)},
		{"key": "hen.png", "h": 46.0, "pos": Vector2(1010.0, 1045.0)},
		{"key": "hen.png", "h": 44.0, "pos": Vector2(1265.0, 1040.0)}
	]
	for sp_c in ch_specs:
		var actor := _make_actor(String(sp_c["key"]), float(sp_c["h"]), 0.34, 0.90)
		var n: Node2D = actor["root"]
		var start_p: Vector2 = sp_c["pos"]
		n.position = start_p
		ysort_root.add_child(n)
		chickens.append({
			"node": n,
			"sprite": actor["sprite"],
			"base_scale": float(actor["base_scale"]),
			"target": start_p + Vector2(randf_range(-80, 80), randf_range(-40, 40)),
			"pause": randf_range(1.2, 3.0),
			"phase": randf() * TAU
		})

	# Egg nest indicator
	chicken_egg_node = Node2D.new()
	chicken_egg_node.position = Vector2(1148.0, 895.0)
	chicken_egg_node.add_child(_make_world_tag("● 鸡蛋", Color(1.0, 0.95, 0.72), -24.0, 15))
	ysort_root.add_child(chicken_egg_node)

	# 8. Swimming White Geese & Mallard Ducks in the Turquoise Lotus Pond
	var wf_specs: Array[Dictionary] = [
		{"key": "goose.png", "h": 62.0, "pos": Vector2(1745.0, 1085.0), "spd": 32.0},
		{"key": "goose.png", "h": 58.0, "pos": Vector2(1890.0, 920.0), "spd": 28.0},
		{"key": "duck.png", "h": 48.0, "pos": Vector2(1660.0, 1215.0), "spd": 36.0},
		{"key": "duck.png", "h": 46.0, "pos": Vector2(1820.0, 1180.0), "spd": 30.0},
		{"key": "duck.png", "h": 46.0, "pos": Vector2(1790.0, 745.0), "spd": 26.0}
	]
	for wf in wf_specs:
		var actor := _make_actor(String(wf["key"]), float(wf["h"]), 0.42, 0.74)
		var w_sh: Sprite2D = actor["shadow"]
		w_sh.modulate = Color(0.08, 0.36, 0.42, 0.50)
		w_sh.position = Vector2(0.0, 6.0)
		var n: Node2D = actor["root"]
		n.position = wf["pos"]
		ysort_root.add_child(n)
		waterfowl.append({
			"node": n,
			"sprite": actor["sprite"],
			"base_scale": float(actor["base_scale"]),
			"target": Vector2(randf_range(1580.0, 2060.0), randf_range(760.0, 1340.0)),
			"speed": float(wf["spd"]),
			"phase": randf() * TAU
		})

	duck_egg_node = Node2D.new()
	duck_egg_node.position = Vector2(1465.0, 1175.0)
	duck_egg_node.add_child(_make_world_tag("● 鸭蛋", Color(0.76, 0.96, 1.0), -24.0, 15))
	ysort_root.add_child(duck_egg_node)

	# 9. 3 Hand-Painted Visiting Village NPCs
	var npc_defs: Array[Dictionary] = [
		{
			"id": "grandma_wang", "name": "隔壁王奶奶", "role": "热心肠老邻", "tex_key": "npc_grandma.png",
			"pos": Vector2(1098.0, 1468.0), "quest_id": "q_grandma_veggies",
			"need_item": "bokchoy", "need_count": 2, "reward": 120,
			"intro": [
				"囡囡呀，回到外婆这间白墙黛瓦的老院子住得可还舒心？",
				"菜畦里的嫩青菜长得真水灵，帮奶奶采 2 份【嫩青菜】来，奶奶给你 120 铜钱！"
			],
			"done": [
				"哎哟，这青菜还沾着晨露呢！拿好 120 铜钱，中午来奶奶家尝鲜汤！",
				"门前那辆小电驴刚充满电，骑着它沿着左边的稻田乡道兜风最惬意啦。"
			]
		},
		{
			"id": "postman_ming", "name": "邮递员阿明", "role": "乡道信使", "tex_key": "npc_postman.png",
			"pos": Vector2(538.0, 772.0), "quest_id": "q_ming_watermelon",
			"need_item": "chilled_watermelon", "need_count": 1, "reward": 240,
			"intro": [
				"嘿！给你送来这封盛夏手账信！一路骑车穿过绿油油的稻田太热啦！",
				"要是能在屋檐灶台做 1 份【冰镇西瓜凉茶】给我解暑，我付你 240 铜钱！"
			],
			"done": [
				"哇——冰凉甘甜！这才是江南盛夏的味道！收好 240 铜钱，下回送信还来串门！",
				"木栈道那艘小木船修好了，有空一定要划去荷塘深处赏荷垂钓呀！"
			]
		},
		{
			"id": "painter_lin", "name": "写生画家林川", "role": "寻夏游人", "tex_key": "npc_painter.png",
			"pos": Vector2(1372.0, 1085.0), "quest_id": "q_lin_carp",
			"need_item": "carp", "need_count": 1, "reward": 180,
			"intro": [
				"你好！你这座水墨画一样的农家小院配碧绿荷塘，简直像宫崎骏动画里的场景。",
				"我想画一幅《荷风跃鱼图》，能去木栈道甩竿帮我钓 1 条【活鲫鱼】吗？酬劳 180 铜钱！"
			],
			"done": [
				"太生动了！鱼鳞在日光下闪着银光，这幅夏景写生终于圆满了，180 铜钱请收下！",
				"试着切换右上角的时辰和四季，傍晚的晚霞、夏夜萤火虫和秋日金黄稻浪都美极了。"
			]
		}
	]

	for nd in npc_defs:
		var actor := _make_actor(String(nd["tex_key"]), 112.0, 0.56, 0.92)
		var n: Node2D = actor["root"]
		n.position = nd["pos"]
		ysort_root.add_child(n)

		n.add_child(_make_world_tag(String(nd["name"]), Color(1.0, 0.98, 0.90), -130.0, 15))

		nd["node"] = n
		nd["sprite"] = actor["sprite"]
		nd["base_scale"] = float(actor["base_scale"])
		npcs.append(nd)

	# 10. Hand-Painted Protagonist + Smooth Follow Camera2D
	var hero := _make_actor("hero_front.png", 106.0, 0.54, 0.92)
	player_node = hero["root"]
	player_sprite = hero["sprite"]
	player_shadow = hero["shadow"]
	player_node.position = Vector2(1120.0, 1015.0)
	ysort_root.add_child(player_node)

	# Soft headlight cone on scooter at night
	scooter_headlight_glow = Sprite2D.new()
	scooter_headlight_glow.texture = tex["light_glow.png"]
	scooter_headlight_glow.scale = Vector2(1.4, 0.85)
	scooter_headlight_glow.position = Vector2(75.0, -28.0)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	scooter_headlight_glow.material = add_mat
	scooter_headlight_glow.visible = false
	player_node.add_child(scooter_headlight_glow)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.5
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP_W)
	camera.limit_bottom = int(MAP_H)
	camera.zoom = Vector2(cam_zoom_target, cam_zoom_target)
	player_node.add_child(camera)
	camera.make_current()

func _build_night_glow_and_atmosphere() -> void:
	# 1. Full-screen HD-2D atmosphere & 4-season grading layer (grades the painted world & actors!)
	var atmo_layer := CanvasLayer.new()
	atmo_layer.layer = 2
	add_child(atmo_layer)

	atmosphere_rect = ColorRect.new()
	atmosphere_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmosphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosphere_mat = ShaderMaterial.new()
	atmosphere_mat.shader = load("res://shaders/hd2d_atmosphere.gdshader")
	atmosphere_rect.material = atmosphere_mat
	atmo_layer.add_child(atmosphere_rect)

	# 2. World-tracked post-atmosphere lighting & particle CanvasLayer (glows warmly ABOVE night grading!)
	var post_world_layer := CanvasLayer.new()
	post_world_layer.layer = 3
	post_world_layer.follow_viewport_enabled = true
	add_child(post_world_layer)

	night_glow_layer = Node2D.new()
	night_glow_layer.z_index = 25
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var glow_spots := [
		[Vector2(1228.0, 560.0), 0.72], # Upstairs left window
		[Vector2(1364.0, 526.0), 0.88], # Upstairs balcony window
		[Vector2(1338.0, 700.0), 1.35], # Porch doorway warm interior
		[Vector2(1480.0, 646.0), 0.76], # Side room window
		[Vector2(1082.0, 695.0), 0.72], # Shade-tree side window
		[Vector2(1210.0, 795.0), 1.15], # Porch hanging lantern
		[Vector2(1250.0, 1068.0), 1.10] # Stone bench courtyard lantern
	]
	for gs in glow_spots:
		var sp := Sprite2D.new()
		sp.texture = tex["light_glow.png"]
		sp.material = add_mat
		sp.position = gs[0]
		var sc := float(gs[1])
		sp.scale = Vector2(sc, sc)
		night_glow_layer.add_child(sp)
	night_glow_layer.modulate = Color(1.0, 1.0, 1.0, 0.0)
	post_world_layer.add_child(night_glow_layer)

	# Top particle canvas (butterflies, fireflies, rain, seasonal petals/leaves/snow, popups)
	var top_fx := Node2D.new()
	top_fx.z_index = 35
	top_fx.draw.connect(_draw_top_atmosphere_fx)
	post_world_layer.add_child(top_fx)
	set_meta("top_fx", top_fx)

func _init_ambient_life() -> void:
	for i in range(6):
		butterflies.append({
			"pos": Vector2(randf_range(420, 1720), randf_range(800, 1520)),
			"vel": Vector2(randf_range(-28, 28), randf_range(-20, 20)),
			"phase": randf() * TAU,
			"dragonfly": i >= 4,
			"col": Color(0.45, 0.86, 0.98, 0.85) if i >= 4 else (Color(1.0, 0.96, 0.80, 0.90) if i % 2 == 0 else Color(1.0, 0.84, 0.38, 0.90))
		})
	for i in range(38):
		fireflies.append({
			"pos": Vector2(randf_range(380, 2150), randf_range(620, 1640)),
			"vel": Vector2(randf_range(-18, 18), randf_range(-14, 14)),
			"phase": randf() * TAU
		})
	for i in range(110):
		rain_drops.append({
			"pos": Vector2(randf_range(0, MAP_W), randf_range(0, MAP_H)),
			"spd": randf_range(560.0, 820.0),
			"len": randf_range(18.0, 32.0)
		})
	for i in range(42):
		seasonal_flakes.append({
			"pos": Vector2(randf_range(0, MAP_W), randf_range(0, MAP_H)),
			"spd": randf_range(28.0, 58.0),
			"phase": randf() * TAU,
			"size": randf_range(4.0, 7.5)
		})

func refresh_table_dishes() -> void:
	if table_feast_sprite:
		table_feast_sprite.visible = GameState.table_dishes.size() > 0

func refresh_drying_trays() -> void:
	for i in range(mini(3, drying_sprites.size())):
		var sl: Dictionary = GameState.drying_slots[i]
		var active := String(sl["item"]) != ""
		drying_sprites[i].visible = active
		if active:
			var done := float(sl["progress"]) >= 1.0
			drying_sprites[i].modulate = Color(1.05, 1.02, 0.92) if done else Color(0.84, 0.90, 0.94)

func cycle_zoom() -> void:
	if cam_zoom_target < 0.66:
		cam_zoom_target = 0.72
		GameState.toast_requested.emit("标准庭院视角 · 尽览农舍、菜畦与荷塘")
	elif cam_zoom_target < 0.88:
		cam_zoom_target = 0.98
		GameState.toast_requested.emit("镜头拉近 · 细赏小院风物")
	elif cam_zoom_target < 1.15:
		cam_zoom_target = 1.24
		GameState.toast_requested.emit("特写视角 · 贴近角色互动")
	else:
		cam_zoom_target = 0.58
		GameState.toast_requested.emit("全景视角 · 饱览江南田园风光")

func adjust_zoom(delta_z: float) -> void:
	cam_zoom_target = clampf(cam_zoom_target + delta_z, 0.56, 1.48)

func trigger_jump_or_horn() -> void:
	if ride_mode == RideMode.SCOOTER:
		SoundSynth.play_scooter_horn()
		_spawn_floating_text(player_node.position + Vector2(0, -105), "滴滴~ ♪", Color(1.0, 0.96, 0.72))
	elif ride_mode == RideMode.BOAT:
		SoundSynth.play_splash()
		wake_ripples.append({"pos": player_node.position, "r": 12.0, "max_r": 76.0})
	elif jump_offset <= 0.5:
		jump_vel = -260.0

func _is_in_pond(pos: Vector2) -> bool:
	# Smooth shoreline curve matching the painted turquoise lotus pond on the right side
	if pos.y < 510.0 or pos.y > 1705.0 or pos.x > 2265.0:
		return false
	var shore_x := 1525.0
	if pos.y < 780.0:
		shore_x = lerpf(1560.0, 1595.0, (pos.y - 510.0) / 270.0)
	elif pos.y < 1020.0:
		shore_x = lerpf(1595.0, 1455.0, (pos.y - 780.0) / 240.0)
	elif pos.y < 1350.0:
		shore_x = lerpf(1455.0, 1545.0, (pos.y - 1020.0) / 330.0)
	else:
		shore_x = lerpf(1545.0, 1650.0, (pos.y - 1350.0) / 360.0)
	return pos.x > shore_x

func _is_blocked_on_land(pos: Vector2) -> bool:
	# Prevent walking onto the distant sky horizon, solid farmhouse footprint, or underwater pond
	if pos.y < 230.0 or pos.y > 1675.0 or pos.x < 55.0 or pos.x > 2240.0:
		return true
	# Keep upper area walkable only on the scenic dirt road on the left (x < 460) and courtyard/garden (y > 680)
	if pos.y < 680.0 and pos.x > 520.0:
		return true
	# Farmhouse main walls footprint (leave porch steps y > 725 walkable!)
	if pos.x > 980.0 and pos.x < 1525.0 and pos.y > 460.0 and pos.y < 718.0:
		return true
	# Allow walking out onto the wooden dock (x: 1440..1585, y: 870..945)
	var on_dock := pos.x >= 1430.0 and pos.x <= 1590.0 and pos.y >= 865.0 and pos.y <= 948.0
	if not on_dock and _is_in_pond(pos):
		return true
	return false

func perform_primary_action() -> void:
	action_timer = 0.55

	if ride_mode == RideMode.SCOOTER:
		ride_mode = RideMode.ON_FOOT
		scooter_node.position = player_node.position
		scooter_node.visible = true
		scooter_headlight_glow.visible = false
		player_node.position += Vector2(-42.0, 26.0)
		GameState.toast_requested.emit("停好小电驴，步行漫游小院~")
		return

	if ride_mode == RideMode.BOAT:
		if player_node.position.distance_to(DOCK_POS) < 165.0:
			ride_mode = RideMode.ON_FOOT
			boat_node.position = Vector2(maxf(1615.0, player_node.position.x), clampf(player_node.position.y, 880.0, 1020.0))
			boat_node.visible = true
			player_node.position = DOCK_POS + Vector2(-28.0, 0.0)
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
		scooter_node.visible = false
		player_node.position = scooter_node.position
		SoundSynth.play_scooter_horn()
		GameState.toast_requested.emit("骑上小电驴！沿左边稻田乡道兜风，点右下按钮随时停靠")
	elif kind == "boat":
		ride_mode = RideMode.BOAT
		boat_node.visible = false
		player_node.position = boat_node.position
		SoundSynth.play_splash()
		GameState.toast_requested.emit("解缆泛舟！自由划向碧绿荷塘深处，远离栈道还可船上垂钓")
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
		SoundSynth.play_chime()
		_spawn_floating_text(chicken_egg_node.position + Vector2(0, -30), "+%d 土鸡蛋" % qty, Color(1.0, 0.94, 0.60))
		GameState.toast_requested.emit("拾起了 %d 枚热乎乎的【土鸡蛋】！" % qty)
	elif kind == "duck_egg":
		var qty := duck_eggs_ready
		duck_eggs_ready = 0
		GameState.add_item("duck_egg", qty)
		SoundSynth.play_splash()
		_spawn_floating_text(duck_egg_node.position + Vector2(0, -30), "+%d 青壳鸭蛋" % qty, Color(0.68, 0.96, 1.0))
		GameState.toast_requested.emit("在柳岸草窝捡到了 %d 枚【青壳鸭蛋】！" % qty)
	elif kind == "npc":
		_interact_npc(_current_target["data"])
	elif kind == "farmhouse":
		GameState.advance_day()
		GameState.time_hours = 7.0
		GameState.toast_requested.emit("在白墙黛瓦老屋美美睡了一觉，晨雾初散、体力全满！")

func _interact_plot(idx: int) -> void:
	var st: Dictionary = GameState.plot_states[idx]
	var crop_id := String(st["crop"])
	var ppos := PLOT_POSITIONS[idx]

	if crop_id != "" and float(st["progress"]) >= 1.0:
		st["crop"] = ""
		st["progress"] = 0.0
		st["watered"] = false
		GameState.add_item(crop_id, 2)
		SoundSynth.play_chime()
		_spawn_floating_text(ppos + Vector2(0, -48), "+2 %s" % GameState.get_item_name(crop_id), Color(1.0, 0.95, 0.55))
		GameState.toast_requested.emit("收获了 2 份新鲜「%s」！" % GameState.get_item_name(crop_id))
		GameState.save_game()
		return

	if not bool(st["tilled"]):
		if not GameState.spend_stamina(3.0):
			return
		st["tilled"] = true
		SoundSynth.play_hoe()
		_spawn_floating_text(ppos + Vector2(0, -40), "翻松肥土", Color(0.95, 0.85, 0.65))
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
		_spawn_floating_text(ppos + Vector2(0, -40), "播下 %s" % GameState.get_item_name(sid), Color(0.75, 0.98, 0.65))
		return

	if not bool(st["watered"]):
		if not GameState.spend_stamina(2.0):
			return
		st["watered"] = true
		st["progress"] = minf(1.0, float(st["progress"]) + 0.16)
		SoundSynth.play_water()
		_spawn_floating_text(ppos + Vector2(0, -44), "浇水加速", Color(0.64, 0.92, 1.0))
		return

	GameState.toast_requested.emit("「%s」正沐浴阳光成长中（%d%%）" % [GameState.get_item_name(crop_id), int(float(st["progress"]) * 100.0)])

func _interact_cat() -> void:
	cat_happy_timer = 2.5
	cat_pause = 4.5
	SoundSynth.play_cat_meow()
	if GameState.get_item_count("dried_fish") > 0 and randf() < 0.45:
		GameState.consume_item("dried_fish", 1)
		GameState.cat_affection += 12
		GameState.add_coins(48)
		_spawn_floating_text(cat_node.position + Vector2(0, -72), "♥ +12  铜钱 +48", Color(1.0, 0.68, 0.78))
		GameState.toast_requested.emit("小白美滋滋吃掉了咸香腊鱼干！亲密度 +12，蹭蹭你并叼来 48 铜钱！")
	else:
		GameState.cat_affection += 3
		_spawn_floating_text(cat_node.position + Vector2(0, -68), "喵~ ♥", Color(1.0, 0.72, 0.80))
		var quotes := [
			"小白眯起眼睛呼噜呼噜：『喵~ 今天的石板晒得暖洋洋的！』",
			"小白翻出软乎乎的小肚子蹭着你的手心~",
			"小白摇摇尾巴，从草丛里给你叼来了一枚亮晶晶的铜钱！"
		]
		GameState.toast_requested.emit(quotes[randi() % quotes.size()])
		if randf() < 0.4:
			GameState.add_coins(15)
	GameState.save_game()

func _interact_table() -> void:
	for dish in GameState.DISH_RECIPES:
		var did := String(dish["id"])
		if GameState.get_item_count(did) > 0:
			GameState.consume_item(did, 1)
			GameState.restore_stamina(float(dish["energy"]))
			SoundSynth.play_chime()
			_spawn_floating_text(STONE_TABLE_POS + Vector2(0, -65), "体力 +%d" % int(dish["energy"]), Color(0.68, 1.0, 0.72))
			GameState.toast_requested.emit("坐在石凳上享用了「%s」，精神满满！" % String(dish["name"]))
			return
	GameState.restore_stamina(20.0)
	SoundSynth.play_water()
	_spawn_floating_text(STONE_TABLE_POS + Vector2(0, -65), "冰茶提神 +20", Color(0.68, 0.96, 1.0))
	GameState.toast_requested.emit("在石桌倒了一杯凉井水西瓜冰茶，清甜解暑！")

func _interact_drying() -> void:
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) != "" and float(sl["progress"]) >= 1.0:
			var out_id := String(sl["output"])
			sl["item"] = ""
			sl["output"] = ""
			sl["progress"] = 0.0
			GameState.add_item(out_id, 1)
			refresh_drying_trays()
			SoundSynth.play_chime()
			_spawn_floating_text(DRYING_POS + Vector2(0, -52), "+1 %s" % GameState.get_item_name(out_id), Color(1.0, 0.92, 0.55))
			GameState.toast_requested.emit("收下了晒得金黄喷香的「%s」！" % GameState.get_item_name(out_id))
			GameState.save_game()
			return
	for i in range(GameState.drying_slots.size()):
		var sl: Dictionary = GameState.drying_slots[i]
		if String(sl["item"]) == "":
			if GameState.consume_item("carp", 1):
				sl["item"] = "carp"
				sl["output"] = "dried_fish"
				sl["progress"] = 0.06
				refresh_drying_trays()
				SoundSynth.play_chime()
				GameState.toast_requested.emit("把活鲫鱼摊上了竹匾，晒成小白最爱的咸香腊鱼干！")
				return
			elif GameState.consume_item("cabbage", 1):
				sl["item"] = "cabbage"
				sl["output"] = "preserved_greens"
				sl["progress"] = 0.06
				refresh_drying_trays()
				SoundSynth.play_chime()
				GameState.toast_requested.emit("把大白菜摊上竹架日晒，准备晒成江南梅干菜！")
				return
			else:
				GameState.toast_requested.emit("竹匾空着呢，钓到【活鲫鱼】或种出【大白菜】就能拿来晒货！")
				return
	GameState.toast_requested.emit("3 个竹匾正在盛夏阳光下慢慢晒透…")

func _interact_npc(nd: Dictionary) -> void:
	var qid := String(nd["quest_id"])
	var need_item := String(nd["need_item"])
	var need_count := int(nd["need_count"])
	var reward := int(nd["reward"])
	var completed := GameState.completed_quests.has(qid)
	var npc_tag := String(nd["name"]) + "|" + String(nd["tex_key"])

	if not completed and GameState.get_item_count(need_item) >= need_count:
		GameState.consume_item(need_item, need_count)
		GameState.complete_quest(qid, reward)
		SoundSynth.play_chime()
		GameState.dialogue_requested.emit(npc_tag, String(nd["role"]), nd["done"], reward, qid)
	elif completed:
		GameState.dialogue_requested.emit(npc_tag, String(nd["role"]), nd["done"], 0, "")
	else:
		GameState.dialogue_requested.emit(npc_tag, String(nd["role"]), nd["intro"], 0, "")

func _spawn_floating_text(pos: Vector2, text: String, col: Color) -> void:
	floating_texts.append({"pos": pos, "text": text, "col": col, "age": 0.0, "max_age": 1.6})

func _process(delta: float) -> void:
	_anim_t += delta
	if action_timer > 0.0:
		action_timer = maxf(0.0, action_timer - delta)

	_update_player_movement(delta)
	_update_plots(delta)
	_update_animals(delta)
	_update_atmosphere_and_particles(delta)
	_update_proximity_prompt()

	camera.zoom = camera.zoom.lerp(Vector2(cam_zoom_target, cam_zoom_target), delta * 7.5)
	fx_layer.queue_redraw()
	var top_fx: Node2D = get_meta("top_fx")
	top_fx.queue_redraw()

func _update_player_movement(delta: float) -> void:
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move := joy_input if joy_input.length() > 0.08 else kb
	if move.length() > 1.0:
		move = move.normalized()

	# Vertical jump arc on foot
	if jump_offset < 0.0 or jump_vel < 0.0:
		jump_vel += 880.0 * delta
		jump_offset += jump_vel * delta
		if jump_offset >= 0.0:
			jump_offset = 0.0
			jump_vel = 0.0

	var speed := 215.0 if ride_mode == RideMode.ON_FOOT else (395.0 if ride_mode == RideMode.SCOOTER else 195.0)
	if move.length() > 0.05:
		facing_dir = move.normalized()
		var cand := player_node.position + move * speed * delta
		if ride_mode == RideMode.BOAT:
			if _is_in_pond(cand):
				player_node.position = cand
			else:
				var cx := Vector2(cand.x, player_node.position.y)
				var cy := Vector2(player_node.position.x, cand.y)
				if _is_in_pond(cx):
					player_node.position = cx
				elif _is_in_pond(cy):
					player_node.position = cy
			_wake_acc += delta
			if _wake_acc > 0.24:
				_wake_acc = 0.0
				wake_ripples.append({"pos": player_node.position + Vector2(0, 8), "r": 12.0, "max_r": 62.0})
		else:
			if not _is_blocked_on_land(cand):
				player_node.position = cand
			else:
				var cx := Vector2(cand.x, player_node.position.y)
				var cy := Vector2(player_node.position.x, cand.y)
				if not _is_blocked_on_land(cx):
					player_node.position = cx
				elif not _is_blocked_on_land(cy):
					player_node.position = cy
		walk_phase += delta * (12.0 if ride_mode == RideMode.ON_FOOT else 7.5)
	else:
		walk_phase = lerpf(walk_phase, 0.0, delta * 8.0)

	# Dynamic hand-painted sprite & walk/ride/row squash-and-stretch animation!
	var moving := move.length() > 0.08
	if ride_mode == RideMode.SCOOTER:
		_set_hero_sprite("hero_scooter.png", 124.0, 0.90)
		player_sprite.flip_h = facing_dir.x < -0.1
		player_sprite.position.y = sin(_anim_t * 18.0) * (2.5 if moving else 0.8)
		player_sprite.rotation = clampf(move.x * 0.08, -0.09, 0.09)
		player_shadow.visible = true
		player_shadow.modulate = Color(1.0, 1.0, 1.0, 0.88)
		player_shadow.scale = Vector2(0.86, 0.54)
		scooter_headlight_glow.visible = GameState.is_night() or GameState.is_sunset()
		scooter_headlight_glow.position.x = -78.0 if player_sprite.flip_h else 78.0
	elif ride_mode == RideMode.BOAT:
		_set_hero_sprite("hero_boat.png", 126.0, 0.72)
		player_sprite.flip_h = facing_dir.x < -0.1
		player_sprite.position.y = sin(_anim_t * 2.8) * 4.2
		player_sprite.rotation = sin(_anim_t * (5.2 if moving else 2.2)) * 0.045
		player_shadow.visible = true
		player_shadow.modulate = Color(0.08, 0.36, 0.42, 0.56)
		player_shadow.scale = Vector2(0.95, 0.62)
		scooter_headlight_glow.visible = false
	else:
		scooter_headlight_glow.visible = false
		player_shadow.visible = true
		player_shadow.modulate = Color(1.0, 1.0, 1.0, 0.88)
		player_shadow.scale = Vector2(0.54, 0.38)
		if action_timer > 0.0 and (GameState.active_tool == GameState.ToolType.WATERING_CAN or (_current_target.get("kind", "") == "plot")):
			_set_hero_sprite("hero_water.png", 106.0, 0.92)
			player_sprite.flip_h = facing_dir.x < -0.1
		elif absf(facing_dir.x) > absf(facing_dir.y) * 1.15:
			_set_hero_sprite("hero_side.png", 106.0, 0.92)
			player_sprite.flip_h = facing_dir.x < 0.0
		elif facing_dir.y < -0.25:
			_set_hero_sprite("hero_back.png", 106.0, 0.92)
			player_sprite.flip_h = false
		else:
			_set_hero_sprite("hero_front.png", 106.0, 0.92)
			player_sprite.flip_h = false

		var bob := -absf(sin(walk_phase)) * (6.5 if moving else 0.0)
		player_sprite.position.y = bob + jump_offset
		player_sprite.rotation = sin(walk_phase) * (0.045 if moving else 0.0)

func _set_hero_sprite(key: String, target_h: float, foot_y_ratio: float) -> void:
	var t: Texture2D = tex[key]
	if player_sprite.texture != t:
		player_sprite.texture = t
	var s := target_h / maxf(1.0, float(t.get_height()))
	player_sprite.scale = Vector2(s, s)
	player_sprite.offset = Vector2(0.0, -float(t.get_height()) * (foot_y_ratio - 0.5))

func _update_plots(delta: float) -> void:
	for i in range(8):
		var st: Dictionary = GameState.plot_states[i]
		var vis: Dictionary = plot_visuals[i]
		var crop_id := String(st["crop"])

		if crop_id != "":
			var is_wet := bool(st["watered"]) or (GameState.weather == "rain" and GameState.season_idx != 3)
			if is_wet and not bool(st["watered"]):
				st["watered"] = true
			if float(st["progress"]) < 1.0:
				var gsec := float(GameState.CROPS.get(crop_id, {"grow_sec": 28.0})["grow_sec"])
				var spd := 2.1 if is_wet else 1.0
				st["progress"] = minf(1.0, float(st["progress"]) + (delta / gsec) * spd)

		var wet_poly: Polygon2D = vis["wet"]
		wet_poly.visible = bool(st["watered"]) or (GameState.weather == "rain" and GameState.season_idx != 3)

		var sprites: Array = vis["sprites"]
		var badge: Label = vis["badge"]
		if crop_id == "":
			for sp in sprites:
				var s2 := sp as Sprite2D
				s2.visible = false
				(s2.get_meta("shadow") as Sprite2D).visible = false
			badge.visible = false
		else:
			var prog := float(st["progress"])
			var t_key := "crop_" + crop_id + ".png"
			var t: Texture2D = tex.get(t_key, tex["crop_bokchoy.png"])
			var max_sc := 0.19 if (crop_id == "cabbage" or crop_id == "bokchoy") else 0.22
			var growth_scale := lerpf(0.09, max_sc, prog)
			var sway := sin(_anim_t * 2.4 + float(i)) * 0.035
			for sp in sprites:
				var s2 := sp as Sprite2D
				s2.texture = t
				s2.visible = true
				s2.scale = Vector2(growth_scale, growth_scale)
				s2.rotation = sway
				var sh := s2.get_meta("shadow") as Sprite2D
				sh.visible = true
				sh.scale = Vector2(0.22 + prog * 0.14, 0.14 + prog * 0.08)
			badge.visible = prog >= 1.0
			badge.position.y = -58.0 + sin(_anim_t * 4.5 + float(i)) * 4.0

func _update_animals(delta: float) -> void:
	# Egg production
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
	if cat_happy_timer > 0.0:
		cat_happy_timer = maxf(0.0, cat_happy_timer - delta)
		cat_sprite.position.y = -absf(sin(_anim_t * 11.0)) * 12.0
	else:
		cat_sprite.position.y = sin(_anim_t * 2.5) * 1.2
		if cat_pause > 0.0:
			cat_pause -= delta
		else:
			var diff := cat_target - cat_node.position
			if diff.length() < 8.0:
				cat_pause = randf_range(4.0, 7.5)
				cat_target = Vector2(randf_range(1010.0, 1280.0), randf_range(1170.0, 1320.0))
			else:
				cat_node.position += diff.normalized() * 48.0 * delta
				cat_sprite.flip_h = diff.x < 0.0

	# Chickens & Rooster
	for ch in chickens:
		var n: Node2D = ch["node"]
		var sp: Sprite2D = ch["sprite"]
		var p: float = ch["pause"]
		if p > 0.0:
			ch["pause"] = p - delta
			sp.rotation = maxf(0.0, sin(_anim_t * 8.0 + float(ch["phase"]))) * 0.14
		else:
			sp.rotation = 0.0
			var diff: Vector2 = ch["target"] - n.position
			if diff.length() < 10.0:
				ch["pause"] = randf_range(1.6, 4.0)
				ch["target"] = Vector2(randf_range(950.0, 1340.0), randf_range(860.0, 1080.0))
			else:
				n.position += diff.normalized() * 58.0 * delta
				sp.position.y = -absf(sin(_anim_t * 10.0 + float(ch["phase"]))) * 4.5
				sp.flip_h = diff.x < 0.0

	# Pond Geese & Ducks
	for wf in waterfowl:
		var n: Node2D = wf["node"]
		var sp: Sprite2D = wf["sprite"]
		var diff: Vector2 = wf["target"] - n.position
		if diff.length() < 16.0:
			wf["target"] = Vector2(randf_range(1580.0, 2120.0), randf_range(700.0, 1380.0))
		else:
			n.position += diff.normalized() * float(wf["speed"]) * delta
			sp.position.y = sin(_anim_t * 3.0 + float(wf["phase"])) * 3.2
			sp.flip_h = diff.x < 0.0

	# Gentle bobbing on moored boat & NPC breathing
	if boat_node.visible:
		boat_node.position.y = BOAT_HOME.y + sin(_anim_t * 2.2) * 3.5
	for nd in npcs:
		var n_node: Node2D = nd["node"]
		var sp: Sprite2D = nd["sprite"]
		var bs: float = nd["base_scale"]
		sp.scale = Vector2(bs, bs * (1.0 + sin(_anim_t * 2.1 + n_node.position.x) * 0.015))

func _update_atmosphere_and_particles(delta: float) -> void:
	atmosphere_mat.set_shader_parameter("time_hour", GameState.time_hours)
	atmosphere_mat.set_shader_parameter("season_idx", GameState.season_idx)
	var rain_f := 1.0 if GameState.weather == "rain" else 0.0
	atmosphere_mat.set_shader_parameter("rain_amount", rain_f)
	pond_shimmer_mat.set_shader_parameter("intensity", 0.18 if GameState.is_night() else (0.35 if rain_f > 0.5 else 0.62))

	# Warm golden window & lantern halos ramp smoothly at sunset/night
	var night_alpha := 0.0
	if GameState.is_night():
		night_alpha = 0.92
	elif GameState.is_sunset():
		night_alpha = clampf((GameState.time_hours - 16.8) / 2.0, 0.0, 0.92)
	night_glow_layer.modulate = Color(1.0, 0.95, 0.86, night_alpha)

	# Butterflies & Dragonflies
	for b in butterflies:
		b["phase"] = float(b["phase"]) + delta * 9.0
		var v: Vector2 = b["vel"]
		var p: Vector2 = b["pos"] + v * delta + Vector2(sin(float(b["phase"]) * 0.3) * 18.0 * delta, cos(float(b["phase"]) * 0.25) * 14.0 * delta)
		if p.x < 300.0 or p.x > 2150.0:
			v.x = -v.x
		if p.y < 600.0 or p.y > 1650.0:
			v.y = -v.y
		b["pos"] = p
		b["vel"] = v

	# Fireflies
	for f in fireflies:
		f["phase"] = float(f["phase"]) + delta * 3.0
		var v: Vector2 = f["vel"]
		var p: Vector2 = f["pos"] + v * delta
		if p.x < 340.0 or p.x > 2200.0:
			v.x = -v.x
		if p.y < 540.0 or p.y > 1660.0:
			v.y = -v.y
		f["pos"] = p
		f["vel"] = v

	# Raindrops
	if GameState.weather == "rain":
		for r in rain_drops:
			var p: Vector2 = r["pos"] + Vector2(-float(r["spd"]) * 0.16, float(r["spd"])) * delta
			if p.y > MAP_H:
				p = Vector2(randf_range(0.0, MAP_W + 200.0), -20.0)
			r["pos"] = p

	# Seasonal petals (Spring), maple leaves (Autumn), snowflakes (Winter)
	if GameState.season_idx != 1:
		for fl in seasonal_flakes:
			fl["phase"] = float(fl["phase"]) + delta * 2.2
			var p: Vector2 = fl["pos"] + Vector2(sin(float(fl["phase"])) * 24.0 - 16.0, float(fl["spd"])) * delta
			if p.y > MAP_H:
				p = Vector2(randf_range(0.0, MAP_W), -16.0)
			if p.x < -20.0:
				p.x = MAP_W + 10.0
			fl["pos"] = p

	# Wake ripples
	for i in range(wake_ripples.size() - 1, -1, -1):
		wake_ripples[i]["r"] = float(wake_ripples[i]["r"]) + delta * 46.0
		if float(wake_ripples[i]["r"]) >= float(wake_ripples[i]["max_r"]):
			wake_ripples.remove_at(i)

	# Floating feedback texts
	for i in range(floating_texts.size() - 1, -1, -1):
		floating_texts[i]["age"] = float(floating_texts[i]["age"]) + delta
		var fp: Vector2 = floating_texts[i]["pos"]
		floating_texts[i]["pos"] = fp + Vector2(0.0, -34.0 * delta)
		if float(floating_texts[i]["age"]) >= float(floating_texts[i]["max_age"]):
			floating_texts.remove_at(i)

func _draw_fx_underlay() -> void:
	for wk in wake_ripples:
		var r: float = wk["r"]
		var max_r: float = wk["max_r"]
		var a := (1.0 - r / max_r) * 0.65
		fx_layer.draw_arc(wk["pos"], r, 0.0, TAU, 28, Color(0.95, 1.0, 1.0, a), 2.2, true)

func _draw_top_atmosphere_fx() -> void:
	var top_fx: Node2D = get_meta("top_fx")

	# Daytime butterflies & dragonflies (delicate painted silhouettes!)
	if not GameState.is_night() and GameState.weather != "rain" and GameState.season_idx <= 1:
		for b in butterflies:
			var wing := absf(sin(float(b["phase"]))) * 6.5 + 1.8
			var col: Color = b["col"]
			var p: Vector2 = b["pos"]
			if bool(b["dragonfly"]):
				top_fx.draw_line(p + Vector2(-7, 2), p + Vector2(7, -2), Color(0.18, 0.42, 0.56, 0.85), 1.8)
				top_fx.draw_line(p + Vector2(-3, -wing), p + Vector2(3, wing), col, 2.2)
				top_fx.draw_line(p + Vector2(3, -wing * 0.7), p + Vector2(-3, wing * 0.7), col, 1.8)
			else:
				var left_w := PackedVector2Array([p, p + Vector2(-wing, -5.0), p + Vector2(-wing * 0.85, 3.5)])
				var right_w := PackedVector2Array([p, p + Vector2(wing, -5.0), p + Vector2(wing * 0.85, 3.5)])
				top_fx.draw_colored_polygon(left_w, col)
				top_fx.draw_colored_polygon(right_w, col)
				top_fx.draw_line(p + Vector2(0, -3.5), p + Vector2(0, 3.5), Color(0.26, 0.18, 0.10, 0.80), 1.4)

	# Glowing Night Fireflies (soft 3-ring luminous bokeh!)
	if (GameState.is_night() or GameState.is_sunset()) and GameState.season_idx <= 1 and GameState.weather != "rain":
		for f in fireflies:
			var pulse := sin(float(f["phase"])) * 0.5 + 0.5
			var p: Vector2 = f["pos"]
			top_fx.draw_circle(p, 16.0 + pulse * 8.0, Color(0.84, 1.0, 0.42, 0.08 * pulse))
			top_fx.draw_circle(p, 8.5 + pulse * 4.0, Color(0.92, 1.0, 0.56, 0.22 * pulse))
			top_fx.draw_circle(p, 3.0, Color(1.0, 1.0, 0.84, 0.96 * pulse))

	# Seasonal Cherry Petals / Autumn Leaves / Winter Snow
	if GameState.season_idx != 1:
		var col := Color(1.0, 0.78, 0.86, 0.85) if GameState.season_idx == 0 else (Color(0.94, 0.48, 0.16, 0.88) if GameState.season_idx == 2 else Color(0.96, 0.98, 1.0, 0.88))
		for fl in seasonal_flakes:
			top_fx.draw_circle(fl["pos"], float(fl["size"]), col)

	# Summer Rain streaks
	if GameState.weather == "rain" and GameState.season_idx != 3:
		for r in rain_drops:
			var p: Vector2 = r["pos"]
			var l: float = r["len"]
			top_fx.draw_line(p, p + Vector2(-l * 0.16, l), Color(0.84, 0.94, 1.0, 0.45), 1.8)

	# Floating world harvest/reward text rendered with crisp Chinese UI font + warm outline
	var fnt: Font = ui_font if ui_font != null else ThemeDB.fallback_font
	for ft in floating_texts:
		var alpha := clampf(1.0 - (float(ft["age"]) / float(ft["max_age"])), 0.0, 1.0)
		var col: Color = ft["col"]
		col.a = alpha
		var out_col := Color(0.20, 0.12, 0.06, alpha * 0.92)
		var txt := String(ft["text"])
		var fp: Vector2 = ft["pos"]
		top_fx.draw_string_outline(fnt, fp, txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, 6, out_col)
		top_fx.draw_string(fnt, fp, txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, col)

func _update_proximity_prompt() -> void:
	plot_highlight.visible = false

	if ride_mode == RideMode.SCOOTER:
		_current_target = {}
		prompt_updated.emit("骑小电驴兜风中（点右侧「下车」停靠 · 「喇叭」滴滴）", true, "scooter")
		return
	if ride_mode == RideMode.BOAT:
		_current_target = {}
		if player_node.position.distance_to(DOCK_POS) < 165.0:
			prompt_updated.emit("已靠近木栈道 · 点击「靠岸」下船", true, "boat_dock")
		else:
			prompt_updated.emit("荷塘泛舟中 · 点击「垂钓」可在小船上甩竿", true, "boat_fish")
		return

	var pos := player_node.position
	var best_d := 125.0
	var best: Dictionary = {}

	# Check 8 Garden Beds
	for i in range(8):
		var d := pos.distance_to(PLOT_POSITIONS[i])
		if d < 110.0 and d < best_d:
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

	# White Cat 小白
	var dc := pos.distance_to(cat_node.position)
	if dc < 95.0 and dc < best_d:
		best_d = dc
		best = {"kind": "cat", "label": "♥ 蹲下轻抚小白猫" + ("（喂腊鱼干）" if GameState.get_item_count("dried_fish") > 0 else "")}

	# Parked Scooter
	if scooter_node.visible:
		var ds := pos.distance_to(scooter_node.position)
		if ds < 105.0 and ds < best_d:
			best_d = ds
			best = {"kind": "scooter", "label": "▶ 骑上小电驴沿稻田乡道兜风"}

	# Moored Wooden Boat
	if boat_node.visible:
		var db := pos.distance_to(boat_node.position)
		if db < 155.0 and db < best_d:
			best_d = db
			best = {"kind": "boat", "label": "▶ 登船摇橹泛舟荷塘"}

	# Wooden Dock Fishing Spot
	var df := pos.distance_to(DOCK_POS)
	if df < 110.0 and df < best_d:
		best_d = df
		best = {"kind": "dock_fish", "label": "◆ 在荷塘木栈道甩竿钓鱼"}

	# Farmhouse Porch Stove
	var dst := pos.distance_to(STOVE_POS)
	if dst < 105.0 and dst < best_d:
		best_d = dst
		best = {"kind": "stove", "label": "☀ 农家土灶生火炒菜"}

	# Stone Table
	var dt := pos.distance_to(STONE_TABLE_POS)
	if dt < 110.0 and dt < best_d:
		best_d = dt
		best = {"kind": "table", "label": "✿ 石桌吃西瓜喝凉茶恢复体力"}

	# Bamboo Drying Rack
	var dr := pos.distance_to(DRYING_POS)
	if dr < 120.0 and dr < best_d:
		best_d = dr
		best = {"kind": "drying", "label": "❖ 竹架晒网（摊鱼晾晒 / 收干货）"}

	# Farm & Duck Eggs
	if chicken_eggs_ready > 0:
		var de := pos.distance_to(chicken_egg_node.position)
		if de < 95.0 and de < best_d:
			best_d = de
			best = {"kind": "chicken_egg", "label": "● 拾取新鲜土鸡蛋（%d 枚）" % chicken_eggs_ready}

	if duck_eggs_ready > 0:
		var dde := pos.distance_to(duck_egg_node.position)
		if dde < 105.0 and dde < best_d:
			best_d = dde
			best = {"kind": "duck_egg", "label": "● 拾取柳岸青壳鸭蛋（%d 枚）" % duck_eggs_ready}

	# Visiting Story NPCs
	for nd in npcs:
		var n_node: Node2D = nd["node"]
		var dn := pos.distance_to(n_node.position)
		if dn < 115.0 and dn < best_d:
			best_d = dn
			best = {"kind": "npc", "data": nd, "label": "♪ 与「%s」聊天" % String(nd["name"])}

	# Farmhouse Doorway
	var dh := pos.distance_to(FARMHOUSE_DOOR_POS)
	if dh < 95.0 and dh < best_d:
		best_d = dh
		best = {"kind": "farmhouse", "label": "☀ 回老屋歇息到次日清晨"}

	_current_target = best
	if best.is_empty():
		prompt_updated.emit("摇杆自由漫步 · 靠近菜畦、小白猫、电驴、木栈道或乡邻互动", false, "foot")
	else:
		if String(best["kind"]) == "plot":
			plot_highlight.position = PLOT_POSITIONS[int(best["idx"])]
			plot_highlight.visible = true
		prompt_updated.emit(String(best["label"]), true, "foot")
