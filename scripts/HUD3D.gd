class_name HUD3D
extends CanvasLayer

var world: CourtyardWorld3D

var _status_label: Label
var _stamina_bar: ProgressBar
var _prompt_pill: Label
var _action_btn: Button
var _jump_btn: Button
var _audio_btn: Button
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _tool_buttons: Array[Button] = []
var _minigames: ActionMinigames

# RPG Dialogue Box
var _dialogue_panel: PanelContainer
var _dlg_portrait: TextureRect
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_lines: Array = []
var _dlg_idx: int = 0

# Woven Basket & Seed Switcher Drawer
var _bag_panel: PanelContainer
var _bag_list: VBoxContainer

# 360° Touch Orbit & Pinch-to-Zoom tracking
var _orbit_touches: Dictionary = {}
var _last_pinch_dist: float = 0.0
var _mouse_dragging: bool = false

func setup(w: CourtyardWorld3D) -> void:
	world = w
	layer = 10

	_build_top_bar()
	_build_bottom_controls()
	_build_dialogue_box()
	_build_bag_drawer()

	_minigames = ActionMinigames.new()
	_minigames.minigame_closed.connect(func(refresh_tbl: bool):
		if refresh_tbl and world:
			world.refresh_table_dishes()
	)
	add_child(_minigames)

	world.prompt_updated.connect(_on_prompt_updated)
	GameState.state_changed.connect(_refresh_top_bar)
	GameState.toast_requested.connect(_show_toast)
	GameState.dialogue_requested.connect(_open_dialogue)
	GameState.minigame_requested.connect(_open_minigame)

	_refresh_top_bar()
	_refresh_tool_buttons()
	_show_toast("欢迎来到立体手绘 3D 盛夏小院！划屏 360° 环视，左摇杆漫步、骑电驴、划木船")

func _make_pill(bg: Color, border: Color, radius: int = 18, pad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

func _style_btn(b: Button, bg: Color, fg: Color, radius: int = 18) -> void:
	var normal := _make_pill(bg, Color(0.55, 0.39, 0.22, 0.62), radius, 6)
	var pressed := _make_pill(bg.darkened(0.10), Color(0.45, 0.30, 0.16, 0.8), radius, 6)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)

func _build_top_bar() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14.0
	top.offset_top = 12.0
	top.offset_right = -14.0
	top.offset_bottom = 66.0
	top.add_theme_constant_override("separation", 7)
	add_child(top)

	var status_card := PanelContainer.new()
	status_card.add_theme_stylebox_override("panel", _make_pill(Color(0.99, 0.96, 0.88, 0.90), Color(0.54, 0.38, 0.22, 0.65), 20, 8))
	top.add_child(status_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	status_card.add_child(sv)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color(0.26, 0.17, 0.10))
	sv.add_child(_status_label)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(215.0, 8.0)
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.48, 0.36, 0.22, 0.22)
	bar_bg.set_corner_radius_all(4)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.28, 0.68, 0.36)
	bar_fill.set_corner_radius_all(4)
	_stamina_bar.add_theme_stylebox_override("background", bar_bg)
	_stamina_bar.add_theme_stylebox_override("fill", bar_fill)
	sv.add_child(_stamina_bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	var specs := [
		["☀ 时辰", Callable(GameState, "cycle_time_period")],
		["✿ 四季", Callable(GameState, "cycle_season")],
		["☂ 雨雪", Callable(GameState, "toggle_weather")],
		["◎ 视角", Callable(world, "cycle_zoom")],
		["❖ 菜篮", Callable(self, "_toggle_bag")],
		["◆ 存档", Callable(self, "_on_save_clicked")]
	]
	for sp in specs:
		var b := Button.new()
		b.text = String(sp[0])
		b.custom_minimum_size = Vector2(68.0, 40.0)
		b.add_theme_font_size_override("font_size", 13)
		_style_btn(b, Color(0.99, 0.96, 0.89, 0.90), Color(0.26, 0.17, 0.10), 18)
		var cb: Callable = sp[1]
		b.pressed.connect(func():
			SoundSynth.play_ui_tap()
			cb.call()
		)
		top.add_child(b)

	_audio_btn = Button.new()
	_audio_btn.text = SoundSynth.get_mode_label()
	_audio_btn.custom_minimum_size = Vector2(68.0, 40.0)
	_audio_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(_audio_btn, Color(0.99, 0.96, 0.89, 0.90), Color(0.20, 0.48, 0.30), 18)
	_audio_btn.pressed.connect(_on_audio_clicked)
	top.add_child(_audio_btn)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_lbl.offset_top = 74.0
	_toast_lbl.offset_bottom = 112.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl.add_theme_font_size_override("font_size", 16)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.22, 0.14, 0.08, 0.95))
	_toast_lbl.add_theme_constant_override("outline_size", 7)
	add_child(_toast_lbl)

func _on_audio_clicked() -> void:
	var msg := SoundSynth.cycle_audio_mode()
	if _audio_btn:
		_audio_btn.text = SoundSynth.get_mode_label()
	_show_toast(msg)

func _on_save_clicked() -> void:
	GameState.save_game()
	SoundSynth.play_harvest()
	_show_toast("已将 3D 小院进度保存至本地存档！")

func _build_bottom_controls() -> void:
	var joy := TouchThumbstick.new()
	joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 20.0
	joy.offset_top = -224.0
	joy.offset_right = 230.0
	joy.offset_bottom = -14.0
	joy.joystick_changed.connect(func(v: Vector2): world.joy_input = v)
	add_child(joy)

	var tool_box := HBoxContainer.new()
	tool_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tool_box.offset_left = -225.0
	tool_box.offset_right = 225.0
	tool_box.offset_top = -64.0
	tool_box.offset_bottom = -14.0
	tool_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tool_box.add_theme_constant_override("separation", 6)
	add_child(tool_box)

	var tools := [
		[GameState.ToolType.HAND, "徒手"],
		[GameState.ToolType.HOE, "锄头"],
		[GameState.ToolType.SEEDS, "菜种"],
		[GameState.ToolType.WATERING_CAN, "水壶"],
		[GameState.ToolType.FISHING_ROD, "钓竿"]
	]
	for td in tools:
		var tb := Button.new()
		tb.text = String(td[1])
		tb.custom_minimum_size = Vector2(78.0, 44.0)
		tb.add_theme_font_size_override("font_size", 15)
		var tid := int(td[0])
		tb.pressed.connect(func():
			SoundSynth.play_ui_tap()
			GameState.active_tool = tid
			_refresh_tool_buttons()
			world._refresh_held_tool_mesh()
			if tid == GameState.ToolType.SEEDS:
				var keys := GameState.CROPS.keys()
				var idx := keys.find(GameState.selected_seed)
				GameState.selected_seed = String(keys[(idx + 1) % keys.size()])
				_show_toast("切换菜种：「%s」（%d 铜钱）" % [GameState.get_item_name(GameState.selected_seed), int(GameState.CROPS[GameState.selected_seed]["seed_cost"])])
		)
		tool_box.add_child(tb)
		_tool_buttons.append(tb)

	_prompt_pill = Label.new()
	_prompt_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_prompt_pill.offset_left = -490.0
	_prompt_pill.offset_right = -24.0
	_prompt_pill.offset_top = -170.0
	_prompt_pill.offset_bottom = -132.0
	_prompt_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.add_theme_font_size_override("font_size", 16)
	_prompt_pill.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	_prompt_pill.add_theme_color_override("font_outline_color", Color(0.20, 0.13, 0.07, 0.95))
	_prompt_pill.add_theme_constant_override("outline_size", 6)
	add_child(_prompt_pill)

	var right_btns := HBoxContainer.new()
	right_btns.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_btns.offset_left = -224.0
	right_btns.offset_right = -20.0
	right_btns.offset_top = -126.0
	right_btns.offset_bottom = -20.0
	right_btns.alignment = BoxContainer.ALIGNMENT_END
	right_btns.add_theme_constant_override("separation", 12)
	add_child(right_btns)

	_jump_btn = Button.new()
	_jump_btn.text = "跳"
	_jump_btn.custom_minimum_size = Vector2(68.0, 68.0)
	_jump_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_jump_btn.add_theme_font_size_override("font_size", 18)
	_style_btn(_jump_btn, Color(0.99, 0.96, 0.89, 0.90), Color(0.26, 0.17, 0.10), 34)
	_jump_btn.pressed.connect(func(): world.trigger_jump_or_horn())
	right_btns.add_child(_jump_btn)

	_action_btn = Button.new()
	_action_btn.text = "互动"
	_action_btn.custom_minimum_size = Vector2(96.0, 96.0)
	_action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_action_btn.add_theme_font_size_override("font_size", 20)
	_style_btn(_action_btn, Color(0.22, 0.56, 0.34, 0.95), Color(1.0, 0.98, 0.92), 48)
	_action_btn.pressed.connect(func(): world.perform_primary_action())
	right_btns.add_child(_action_btn)

func _refresh_tool_buttons() -> void:
	for i in range(_tool_buttons.size()):
		var active := (i == GameState.active_tool)
		_style_btn(
			_tool_buttons[i],
			Color(0.23, 0.57, 0.35, 0.95) if active else Color(0.99, 0.96, 0.89, 0.90),
			Color(1.0, 0.98, 0.92) if active else Color(0.26, 0.17, 0.10),
			14
		)

func _build_dialogue_box() -> void:
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.visible = false
	_dialogue_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue_panel.offset_left = 36.0
	_dialogue_panel.offset_right = -36.0
	_dialogue_panel.offset_top = -205.0
	_dialogue_panel.offset_bottom = -20.0
	_dialogue_panel.add_theme_stylebox_override("panel", _make_pill(Color(0.99, 0.97, 0.91, 0.97), Color(0.50, 0.35, 0.20, 0.90), 22, 14))
	add_child(_dialogue_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_dialogue_panel.add_child(hb)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.custom_minimum_size = Vector2(106.0, 140.0)
	_dlg_portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(_dlg_portrait)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	hb.add_child(vb)

	_dlg_speaker = Label.new()
	_dlg_speaker.add_theme_font_size_override("font_size", 20)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.18, 0.46, 0.28))
	vb.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_text.add_theme_font_size_override("font_size", 17)
	_dlg_text.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	vb.add_child(_dlg_text)

	var next_btn := Button.new()
	next_btn.text = "继续对话 ▶"
	next_btn.custom_minimum_size = Vector2(138.0, 40.0)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_style_btn(next_btn, Color(0.24, 0.58, 0.36), Color(1.0, 0.98, 0.92), 14)
	next_btn.pressed.connect(_advance_dialogue)
	vb.add_child(next_btn)

func _open_dialogue(npc_name: String, npc_role: String, lines: Array, reward_coins: int, _quest_id: String) -> void:
	var parts := npc_name.split("|")
	var display_name := parts[0]
	if parts.size() > 1 and world.portrait_tex.has(parts[1]):
		_dlg_portrait.texture = world.portrait_tex[parts[1]]
		_dlg_portrait.visible = true
	else:
		_dlg_portrait.visible = false
	_dlg_lines = lines
	_dlg_idx = 0
	var extra := ("  ★ 委托达成 +%d 铜钱" % reward_coins) if reward_coins > 0 else ""
	_dlg_speaker.text = "%s · %s%s" % [display_name, npc_role, extra]
	_dlg_text.text = String(_dlg_lines[0]) if _dlg_lines.size() > 0 else ""
	_dialogue_panel.visible = true

func _advance_dialogue() -> void:
	SoundSynth.play_ui_tap()
	_dlg_idx += 1
	if _dlg_idx >= _dlg_lines.size():
		_dialogue_panel.visible = false
	else:
		_dlg_text.text = String(_dlg_lines[_dlg_idx])

func _build_bag_drawer() -> void:
	_bag_panel = PanelContainer.new()
	_bag_panel.visible = false
	_bag_panel.set_anchors_preset(Control.PRESET_CENTER)
	_bag_panel.offset_left = -255.0
	_bag_panel.offset_right = 255.0
	_bag_panel.offset_top = -225.0
	_bag_panel.offset_bottom = 225.0
	_bag_panel.add_theme_stylebox_override("panel", _make_pill(Color(0.99, 0.97, 0.91, 0.98), Color(0.50, 0.35, 0.20, 0.90), 22, 14))
	add_child(_bag_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_bag_panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	var ttl := Label.new()
	ttl.text = "❖ 农家竹篮 · 菜种切换与乡市售卖"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 18)
	ttl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	head.add_child(ttl)

	var close_b := Button.new()
	close_b.text = "关闭"
	_style_btn(close_b, Color(0.92, 0.87, 0.76), Color(0.26, 0.17, 0.10), 12)
	close_b.pressed.connect(func():
		SoundSynth.play_ui_tap()
		_bag_panel.visible = false
	)
	head.add_child(close_b)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)

	_bag_list = VBoxContainer.new()
	_bag_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_list.add_theme_constant_override("separation", 6)
	sc.add_child(_bag_list)

func _toggle_bag() -> void:
	_bag_panel.visible = not _bag_panel.visible
	if _bag_panel.visible:
		_rebuild_bag()

func _rebuild_bag() -> void:
	for c in _bag_list.get_children():
		c.queue_free()

	var seed_hdr := Label.new()
	seed_hdr.text = "✿ 点击切换随身菜种（当前：%s）：" % GameState.get_item_name(GameState.selected_seed)
	seed_hdr.add_theme_color_override("font_color", Color(0.18, 0.48, 0.28))
	_bag_list.add_child(seed_hdr)

	var seed_row := HFlowContainer.new()
	seed_row.add_theme_constant_override("h_separation", 6)
	seed_row.add_theme_constant_override("v_separation", 6)
	_bag_list.add_child(seed_row)
	for cid in GameState.CROPS.keys():
		var sid := String(cid)
		var b := Button.new()
		b.text = "%s (%d钱)" % [GameState.get_item_name(sid), int(GameState.CROPS[sid]["seed_cost"])]
		var picked := sid == GameState.selected_seed
		_style_btn(b, Color(0.24, 0.58, 0.36) if picked else Color(0.96, 0.93, 0.85), Color(1.0, 0.98, 0.92) if picked else Color(0.26, 0.17, 0.10), 12)
		b.pressed.connect(func():
			SoundSynth.play_ui_tap()
			GameState.selected_seed = sid
			GameState.active_tool = GameState.ToolType.SEEDS
			_refresh_tool_buttons()
			world._refresh_held_tool_mesh()
			_rebuild_bag()
		)
		seed_row.add_child(b)

	var inv_hdr := Label.new()
	inv_hdr.text = "◆ 竹篮鲜货（可卖出换铜钱，或拿去土灶炒菜/送乡邻）："
	inv_hdr.add_theme_color_override("font_color", Color(0.42, 0.26, 0.12))
	_bag_list.add_child(inv_hdr)

	for iid in GameState.inventory.keys():
		var count := int(GameState.inventory[iid])
		if count <= 0:
			continue
		var item_id := String(iid)
		var price := int(GameState.ITEMS.get(item_id, {"sell": 20})["sell"])
		var row := HBoxContainer.new()
		_bag_list.add_child(row)

		var lbl := Label.new()
		lbl.text = "%s ×%d  （单价 %d 铜钱）" % [GameState.get_item_name(item_id), count, price]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
		row.add_child(lbl)

		var sell_b := Button.new()
		sell_b.text = "卖1份"
		_style_btn(sell_b, Color(0.95, 0.85, 0.56), Color(0.35, 0.20, 0.06), 10)
		sell_b.pressed.connect(func():
			if GameState.consume_item(item_id, 1):
				GameState.add_coins(price)
				SoundSynth.play_coin()
				_rebuild_bag()
		)
		row.add_child(sell_b)

func _open_minigame(kind: String, ctx: Dictionary) -> void:
	if kind == "fishing":
		_minigames.open_fishing(bool(ctx.get("from_boat", false)))
	elif kind == "cooking":
		_minigames.open_cooking()

func _on_prompt_updated(label_text: String, can_act: bool, mode_str: String) -> void:
	_prompt_pill.text = label_text
	if mode_str == "scooter":
		_action_btn.text = "下车"
		_jump_btn.text = "喇叭"
	elif mode_str == "boat_dock":
		_action_btn.text = "靠岸"
		_jump_btn.text = "划桨"
	elif mode_str == "boat_fish":
		_action_btn.text = "垂钓"
		_jump_btn.text = "划桨"
	else:
		_action_btn.text = "互动" if can_act else "挥动"
		_jump_btn.text = "跳"

func _refresh_top_bar() -> void:
	if _status_label:
		_status_label.text = "第 %d 天 · %s · %s  |  铜钱 %d  |  小白 ♥%d  |  第 %d 章" % [
			GameState.day_count,
			GameState.get_season_name(),
			GameState.get_time_string(),
			GameState.coins,
			GameState.cat_affection,
			GameState.story_chapter
		]
	if _stamina_bar:
		_stamina_bar.value = GameState.stamina

func _show_toast(msg: String) -> void:
	if _toast_lbl:
		_toast_lbl.text = msg
		_toast_lbl.visible = true
		_toast_timer = 4.2

func _unhandled_input(event: InputEvent) -> void:
	if _minigames.visible or _dialogue_panel.visible or _bag_panel.visible:
		return

	# Mobile 360° Free Orbit Touch Drag + Two-Finger Pinch Zoom!
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_orbit_touches[st.index] = st.position
		else:
			_orbit_touches.erase(st.index)
			_last_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _orbit_touches.has(sd.index):
			_orbit_touches[sd.index] = sd.position
		if _orbit_touches.size() == 2:
			var pts := _orbit_touches.values()
			var d := (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if _last_pinch_dist > 10.0:
				world.adjust_zoom((_last_pinch_dist - d) * 0.025)
			_last_pinch_dist = d
		elif _orbit_touches.size() == 1:
			world.orbit_camera(sd.relative.x * 0.0055, sd.relative.y * 0.0042)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			world.adjust_zoom(-1.1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			world.adjust_zoom(1.1)
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_dragging = mb.pressed
	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm := event as InputEventMouseMotion
		world.orbit_camera(mm.relative.x * 0.0055, mm.relative.y * 0.0042)

func _process(delta: float) -> void:
	_refresh_top_bar()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_lbl:
			_toast_lbl.visible = false
	if Input.is_action_just_pressed("interact") and not _minigames.visible and not _dialogue_panel.visible:
		world.perform_primary_action()
	if Input.is_action_just_pressed("jump") and not _minigames.visible and not _dialogue_panel.visible:
		world.trigger_jump_or_horn()
