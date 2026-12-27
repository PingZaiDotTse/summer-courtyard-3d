class_name MobileHUD
extends CanvasLayer

var player: PlayerController
var world_builder: CourtyardWorldBuilder

var _status_label: Label
var _stamina_bar: ProgressBar
var _prompt_pill: Label
var _action_btn: Button
var _jump_btn: Button
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _tool_buttons: Array[Button] = []

var _orbit_touch_idx: int = -1
var _last_orbit_pos: Vector2 = Vector2.ZERO
var _minigames: ActionMinigames

# Story NPC Dialogue box
var _dialogue_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_lines: Array = []
var _dlg_idx: int = 0

# Woven Basket / Seed Pouch drawer
var _bag_panel: PanelContainer
var _bag_list: VBoxContainer

func setup(p: PlayerController, wb: CourtyardWorldBuilder) -> void:
	player = p
	world_builder = wb

	_build_touch_orbit_layer()
	_build_top_bar()
	_build_bottom_controls()
	_build_dialogue_box()
	_build_bag_drawer()

	_minigames = ActionMinigames.new()
	_minigames.minigame_closed.connect(func(refresh_tbl: bool):
		if refresh_tbl and world_builder:
			world_builder.refresh_table_dishes()
	)
	add_child(_minigames)

	player.prompt_updated.connect(_on_prompt_updated)
	GameState.state_changed.connect(_refresh_top_bar)
	GameState.toast_requested.connect(_show_toast)
	GameState.dialogue_requested.connect(_open_dialogue)
	GameState.minigame_requested.connect(_open_minigame)

	_refresh_top_bar()
	_refresh_tool_buttons()
	_show_toast("欢迎回到 3D 盛夏小院！左摇杆自由走动，右侧滑动旋转 360° 视角")

func _make_pill_style(bg: Color, border: Color, radius: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(8)
	return sb

func _build_touch_orbit_layer() -> void:
	var touch_pad := Control.new()
	touch_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	touch_pad.gui_input.connect(_on_orbit_input)
	add_child(touch_pad)

func _on_orbit_input(event: InputEvent) -> void:
	if _minigames.visible or _dialogue_panel.visible or _bag_panel.visible:
		return
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed and _orbit_touch_idx == -1:
			_orbit_touch_idx = ev.index
			_last_orbit_pos = ev.position
		elif not ev.pressed and ev.index == _orbit_touch_idx:
			_orbit_touch_idx = -1
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == _orbit_touch_idx:
			var delta := ev.position - _last_orbit_pos
			_last_orbit_pos = ev.position
			player.rotate_camera(delta.x, delta.y)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			player.zoom_camera(-1.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			player.zoom_camera(1.2)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_orbit_touch_idx = 88
				_last_orbit_pos = mb.position
			else:
				_orbit_touch_idx = -1
	elif event is InputEventMouseMotion and _orbit_touch_idx == 88:
		var mm := event as InputEventMouseMotion
		player.rotate_camera(mm.relative.x, mm.relative.y)

func _build_top_bar() -> void:
	var top_hbox := HBoxContainer.new()
	top_hbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_hbox.offset_left = 14.0
	top_hbox.offset_top = 12.0
	top_hbox.offset_right = -14.0
	top_hbox.offset_bottom = 64.0
	top_hbox.add_theme_constant_override("separation", 8)
	add_child(top_hbox)

	# Left status pill
	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override("panel", _make_pill_style(Color(0.99, 0.96, 0.89, 0.88), Color(0.55, 0.40, 0.25, 0.55), 20))
	top_hbox.add_child(status_panel)

	var st_v := VBoxContainer.new()
	st_v.add_theme_constant_override("separation", 3)
	status_panel.add_child(st_v)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color(0.26, 0.18, 0.11))
	st_v.add_child(_status_label)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(210.0, 9.0)
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	st_v.add_child(_stamina_bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(spacer)

	# Right quick atmospheric & backpack pills
	var btn_specs := [
		["🌤️ 时辰", Callable(GameState, "cycle_time_period")],
		["🍂 四季", Callable(GameState, "cycle_season")],
		["🌦️ 雨雪", Callable(GameState, "toggle_weather")],
		["🎒 菜篮", Callable(self, "_toggle_bag")],
		["💾 存档", Callable(self, "_on_save_clicked")]
	]
	for sp in btn_specs:
		var b := Button.new()
		b.text = String(sp[0])
		b.custom_minimum_size = Vector2(76.0, 40.0)
		b.add_theme_stylebox_override("normal", _make_pill_style(Color(0.99, 0.96, 0.89, 0.88), Color(0.55, 0.40, 0.25, 0.55), 18))
		b.add_theme_color_override("font_color", Color(0.25, 0.17, 0.10))
		b.pressed.connect(sp[1])
		top_hbox.add_child(b)

	# Centered toast notification
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_lbl.offset_top = 74.0
	_toast_lbl.offset_bottom = 112.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 16)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.20, 0.14, 0.08, 0.92))
	_toast_lbl.add_theme_constant_override("outline_size", 7)
	add_child(_toast_lbl)

func _on_save_clicked() -> void:
	GameState.save_game()
	SoundSynth.play_chime()
	_show_toast("已保存单机小院存档！")

func _build_bottom_controls() -> void:
	# Bottom-left Virtual Thumb Joystick
	var joy := TouchThumbstick.new()
	joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 20.0
	joy.offset_top = -226.0
	joy.offset_right = 230.0
	joy.offset_bottom = -16.0
	joy.joystick_changed.connect(func(v: Vector2): player.joy_input = v)
	add_child(joy)

	# Bottom-center Hand Tool Strip
	var tool_box := HBoxContainer.new()
	tool_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tool_box.offset_left = -220.0
	tool_box.offset_right = 220.0
	tool_box.offset_top = -66.0
	tool_box.offset_bottom = -14.0
	tool_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tool_box.add_theme_constant_override("separation", 6)
	add_child(tool_box)

	var tools := [
		[GameState.ToolType.HAND, "✋ 徒手"],
		[GameState.ToolType.HOE, "⛏️ 锄头"],
		[GameState.ToolType.SEEDS, "🌱 菜种"],
		[GameState.ToolType.WATERING_CAN, "💧 水壶"],
		[GameState.ToolType.FISHING_ROD, "🎣 钓竿"]
	]
	for td in tools:
		var tb := Button.new()
		tb.text = String(td[1])
		tb.custom_minimum_size = Vector2(78.0, 44.0)
		var t_id := int(td[0])
		tb.pressed.connect(func():
			GameState.active_tool = t_id
			_refresh_tool_buttons()
			if t_id == GameState.ToolType.SEEDS:
				_cycle_seed_quick()
		)
		tool_box.add_child(tb)
		_tool_buttons.append(tb)

	# Bottom-right Context Prompt + Action Button + Jump/Horn Button
	_prompt_pill = Label.new()
	_prompt_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_prompt_pill.offset_left = -390.0
	_prompt_pill.offset_right = -24.0
	_prompt_pill.offset_top = -172.0
	_prompt_pill.offset_bottom = -134.0
	_prompt_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt_pill.add_theme_font_size_override("font_size", 16)
	_prompt_pill.add_theme_color_override("font_color", Color(1.0, 0.98, 0.88))
	_prompt_pill.add_theme_color_override("font_outline_color", Color(0.18, 0.12, 0.06, 0.92))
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
	_jump_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.99, 0.96, 0.89, 0.86), Color(0.55, 0.40, 0.25, 0.7), 34))
	_jump_btn.add_theme_color_override("font_color", Color(0.25, 0.17, 0.10))
	_jump_btn.add_theme_font_size_override("font_size", 18)
	_jump_btn.pressed.connect(func(): player.trigger_jump())
	right_btns.add_child(_jump_btn)

	_action_btn = Button.new()
	_action_btn.text = "互动"
	_action_btn.custom_minimum_size = Vector2(96.0, 96.0)
	_action_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.22, 0.56, 0.34, 0.94), Color(1.0, 0.96, 0.82, 0.9), 48))
	_action_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	_action_btn.add_theme_font_size_override("font_size", 20)
	_action_btn.pressed.connect(func(): player.perform_primary_action())
	right_btns.add_child(_action_btn)

func _cycle_seed_quick() -> void:
	var keys := GameState.CROPS.keys()
	var idx := keys.find(GameState.selected_seed)
	GameState.selected_seed = String(keys[(idx + 1) % keys.size()])
	_show_toast("当前菜种切换为「%s」（🪙%d）" % [
		GameState.get_item_name(GameState.selected_seed),
		int(GameState.CROPS[GameState.selected_seed]["seed_cost"])
	])

func _refresh_tool_buttons() -> void:
	for i in range(_tool_buttons.size()):
		var b := _tool_buttons[i]
		var active := (i == GameState.active_tool)
		var bg := Color(0.24, 0.58, 0.36, 0.95) if active else Color(0.99, 0.96, 0.89, 0.86)
		var fg := Color(1.0, 0.98, 0.90) if active else Color(0.25, 0.17, 0.10)
		b.add_theme_stylebox_override("normal", _make_pill_style(bg, Color(0.55, 0.40, 0.25, 0.65), 14))
		b.add_theme_color_override("font_color", fg)

func _build_dialogue_box() -> void:
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.visible = false
	_dialogue_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue_panel.offset_left = 36.0
	_dialogue_panel.offset_right = -36.0
	_dialogue_panel.offset_top = -188.0
	_dialogue_panel.offset_bottom = -22.0
	_dialogue_panel.add_theme_stylebox_override("panel", _make_pill_style(Color(0.99, 0.97, 0.91, 0.97), Color(0.52, 0.36, 0.20, 0.9), 20))
	add_child(_dialogue_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_dialogue_panel.add_child(vb)

	_dlg_speaker = Label.new()
	_dlg_speaker.add_theme_font_size_override("font_size", 20)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.18, 0.46, 0.28))
	vb.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.add_theme_font_size_override("font_size", 17)
	_dlg_text.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	vb.add_child(_dlg_text)

	var next_btn := Button.new()
	next_btn.text = "继续对话 ▶"
	next_btn.custom_minimum_size = Vector2(140.0, 40.0)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	next_btn.pressed.connect(_advance_dialogue)
	vb.add_child(next_btn)

func _open_dialogue(npc_name: String, npc_role: String, lines: Array, reward_coins: int, _quest_id: String) -> void:
	_dlg_lines = lines
	_dlg_idx = 0
	var extra := ("  ✨ 委托达成 +🪙%d" % reward_coins) if reward_coins > 0 else ""
	_dlg_speaker.text = "%s · %s%s" % [npc_name, npc_role, extra]
	_dlg_text.text = String(_dlg_lines[0]) if _dlg_lines.size() > 0 else ""
	_dialogue_panel.visible = true

func _advance_dialogue() -> void:
	_dlg_idx += 1
	if _dlg_idx >= _dlg_lines.size():
		_dialogue_panel.visible = false
	else:
		_dlg_text.text = String(_dlg_lines[_dlg_idx])

func _build_bag_drawer() -> void:
	_bag_panel = PanelContainer.new()
	_bag_panel.visible = false
	_bag_panel.set_anchors_preset(Control.PRESET_CENTER)
	_bag_panel.offset_left = -240.0
	_bag_panel.offset_right = 240.0
	_bag_panel.offset_top = -220.0
	_bag_panel.offset_bottom = 220.0
	_bag_panel.add_theme_stylebox_override("panel", _make_pill_style(Color(0.99, 0.97, 0.91, 0.98), Color(0.52, 0.36, 0.20, 0.9), 22))
	add_child(_bag_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_bag_panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	var ttl := Label.new()
	ttl.text = "🎒 农家竹篮 · 菜种切换与乡市售卖"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 18)
	ttl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	head.add_child(ttl)

	var close_b := Button.new()
	close_b.text = "关闭"
	close_b.pressed.connect(func(): _bag_panel.visible = false)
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
		_rebuild_bag_contents()

func _rebuild_bag_contents() -> void:
	for c in _bag_list.get_children():
		c.queue_free()

	var seed_hdr := Label.new()
	seed_hdr.text = "🌱 点击选择随身菜种（当前：%s）：" % GameState.get_item_name(GameState.selected_seed)
	seed_hdr.add_theme_color_override("font_color", Color(0.18, 0.48, 0.28))
	_bag_list.add_child(seed_hdr)

	var seed_row := HFlowContainer.new()
	_bag_list.add_child(seed_row)
	for cid in GameState.CROPS.keys():
		var sid := String(cid)
		var b := Button.new()
		b.text = "%s (🪙%d)" % [GameState.get_item_name(sid), int(GameState.CROPS[sid]["seed_cost"])]
		b.pressed.connect(func():
			GameState.selected_seed = sid
			GameState.active_tool = GameState.ToolType.SEEDS
			_refresh_tool_buttons()
			_rebuild_bag_contents()
		)
		seed_row.add_child(b)

	var inv_hdr := Label.new()
	inv_hdr.text = "🧺 竹篮收获（可卖出换铜钱，或直接拿去灶台炒菜/送乡邻）："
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
		lbl.text = "%s ×%d  （单价 🪙%d）" % [GameState.get_item_name(item_id), count, price]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
		row.add_child(lbl)

		var sell_b := Button.new()
		sell_b.text = "卖1份"
		sell_b.pressed.connect(func():
			if GameState.consume_item(item_id, 1):
				GameState.add_coins(price)
				SoundSynth.play_chime()
				_rebuild_bag_contents()
		)
		row.add_child(sell_b)

func _open_minigame(kind: String, ctx: Dictionary) -> void:
	if kind == "fishing":
		_minigames.open_fishing(bool(ctx.get("from_boat", false)))
	elif kind == "cooking":
		_minigames.open_cooking()

func _on_prompt_updated(label_text: String, can_act: bool, _mode_label: String) -> void:
	_prompt_pill.text = label_text
	if player.ride_mode == PlayerController.RideMode.SCOOTER:
		_action_btn.text = "下车"
		_jump_btn.text = "喇叭"
	elif player.ride_mode == PlayerController.RideMode.BOAT:
		_action_btn.text = "靠岸" if label_text.begins_with("⚓") else "垂钓"
		_jump_btn.text = "划桨"
	else:
		_action_btn.text = "互动" if can_act else "挥动"
		_jump_btn.text = "跳"

func _refresh_top_bar() -> void:
	if _status_label:
		_status_label.text = "第 %d 天 · %s · %s  |  🪙 %d  |  🐱 %d  |  第 %d 章" % [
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
		_toast_timer = 3.8

func _process(delta: float) -> void:
	_refresh_top_bar()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_lbl:
			_toast_lbl.visible = false
	if Input.is_action_just_pressed("interact") and not _minigames.visible and not _dialogue_panel.visible:
		player.perform_primary_action()
	if Input.is_action_just_pressed("jump") and not _minigames.visible and not _dialogue_panel.visible:
		player.trigger_jump()
