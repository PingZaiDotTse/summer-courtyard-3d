class_name HUD3D
extends CanvasLayer

var world: CourtyardWorld3D

var _root_margin: MarginContainer
var _top_bar: HBoxContainer
var _status_label: Label
var _stamina_bar: ProgressBar
var _prompt_pill: Label
var _action_btn: Button
var _jump_btn: Button
var _seed_btn: Button
var _audio_btn: Button
var _hub_btn: Button
var _more_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _joy: TouchThumbstick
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

# v6.2 Unified 4-Tab Courtyard Hub (Daily Orders / 3D Decor Shop / Outfits / Illustrated Journal!)
var _hub_panel: PanelContainer
var _hub_tab_btns: Array[Button] = []
var _hub_content: VBoxContainer
var _hub_coins_lbl: Label
var _hub_tab: int = 0

# v6.3 Cozy Dusk-to-Dawn Sleep Curtain Overlay
var _sleep_overlay: ColorRect
var _sleep_lbl: Label
var _sleep_phase: int = 0 # 0=idle, 1=fade_in, 2=dawn_hold, 3=fade_out
var _sleep_t: float = 0.0

# Unified Multi-Touch & Mouse Router (100% eliminates iOS touch/mouse double-fire bugs!)
var _seen_real_touch: bool = false
var _touches: Dictionary = {} # index -> {start, pos, t_ms, role}
var _joy_touch_id: int = -1
var _last_pinch_dist: float = 0.0
var _mouse_down: bool = false
var _mouse_start: Vector2 = Vector2.ZERO
var _mouse_t_ms: int = 0
var _mouse_dragging: bool = false
var _last_vp_size: Vector2 = Vector2.ZERO

func setup(w: CourtyardWorld3D) -> void:
	world = w
	layer = 10

	# Floating thumbstick visual overlay sits behind UI buttons so buttons always take priority!
	_joy = TouchThumbstick.new()
	add_child(_joy)

	_build_top_bar()
	_build_more_popover()
	_build_bottom_controls()
	_build_dialogue_box()
	_build_bag_drawer()
	_build_hub_drawer()

	_minigames = ActionMinigames.new()
	_minigames.minigame_closed.connect(func(refresh_tbl: bool):
		if refresh_tbl and world:
			world.refresh_table_dishes()
	)
	_minigames.fishing_live_update.connect(func(ph: String, rl: bool, fid: String):
		if world:
			world.on_fishing_live_update(ph, rl, fid)
	)
	_minigames.cooking_live_update.connect(func(ek: String, did: String):
		if world:
			world.on_cooking_live_update(ek, did)
	)
	add_child(_minigames)
	_build_sleep_overlay()

	world.prompt_updated.connect(_on_prompt_updated)
	world.hub_requested.connect(_open_hub)
	world.sleep_requested.connect(_begin_sleep_curtain)
	GameState.state_changed.connect(_refresh_top_bar)
	GameState.orders_changed.connect(_refresh_hub_if_open)
	GameState.journal_updated.connect(_refresh_hub_if_open)
	GameState.toast_requested.connect(_show_toast)
	GameState.dialogue_requested.connect(_open_dialogue)
	GameState.minigame_requested.connect(_open_minigame)

	_apply_safe_area()
	_refresh_top_bar()
	_refresh_seed_chip()
	var phub := OS.get_environment("PREVIEW_HUB")
	var pmg := OS.get_environment("PREVIEW_MINIGAME")
	if phub != "":
		_open_hub(int(phub))
	elif pmg == "fishing":
		_minigames.open_fishing(false)
		_minigames._fish_phase = "reel"
		_minigames._fish_status_lbl.text = "★ 鱼咬钩了！长按按钮让绿条框住小鱼！"
	else:
		_show_toast("轻点小院物件即可坐秋千、长凳品茶、石桌吃瓜、喂鸡喂鱼、摇风铃或甩竿垂钓~")

func _make_pill(bg: Color, border: Color, radius: int = 18, pad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

func _style_btn(b: Button, bg: Color, fg: Color, radius: int = 18) -> void:
	var normal := _make_pill(bg, Color(0.50, 0.38, 0.24, 0.55), radius, 7)
	var pressed := _make_pill(bg.darkened(0.10), Color(0.38, 0.28, 0.16, 0.80), radius, 7)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)

func _build_top_bar() -> void:
	_top_bar = HBoxContainer.new()
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_left = 18.0
	_top_bar.offset_top = 14.0
	_top_bar.offset_right = -18.0
	_top_bar.offset_bottom = 66.0
	_top_bar.add_theme_constant_override("separation", 6)
	add_child(_top_bar)

	var status_card := PanelContainer.new()
	status_card.add_theme_stylebox_override("panel", _make_pill(Color(0.99, 0.97, 0.90, 0.88), Color(0.50, 0.38, 0.22, 0.52), 18, 7))
	_top_bar.add_child(status_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	status_card.add_child(sv)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	sv.add_child(_status_label)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(180.0, 6.0)
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.46, 0.35, 0.22, 0.20)
	bar_bg.set_corner_radius_all(3)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.26, 0.68, 0.38)
	bar_fill.set_corner_radius_all(3)
	_stamina_bar.add_theme_stylebox_override("background", bar_bg)
	_stamina_bar.add_theme_stylebox_override("fill", bar_fill)
	sv.add_child(_stamina_bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(spacer)

	# Streamlined airy top-right buttons (clean in BOTH Portrait & Landscape on iPhone!)
	_audio_btn = Button.new()
	_audio_btn.text = SoundSynth.get_mode_label()
	_audio_btn.custom_minimum_size = Vector2(64.0, 40.0)
	_audio_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(_audio_btn, Color(0.99, 0.97, 0.90, 0.88), Color(0.18, 0.48, 0.30), 18)
	_audio_btn.pressed.connect(_on_audio_clicked)
	_top_bar.add_child(_audio_btn)

	_hub_btn = Button.new()
	_hub_btn.text = "★ 手账"
	_hub_btn.custom_minimum_size = Vector2(72.0, 40.0)
	_hub_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(_hub_btn, Color(0.99, 0.97, 0.90, 0.90), Color(0.42, 0.24, 0.08), 18)
	_hub_btn.pressed.connect(func():
		SoundSynth.play_ui_tap()
		_toggle_hub()
	)
	_top_bar.add_child(_hub_btn)

	var quick_specs := [
		["❖ 菜篮", Callable(self, "_toggle_bag")],
		["◎ 视角", Callable(world, "cycle_zoom")],
		["◆ 更多", Callable(self, "_toggle_more")]
	]
	for sp in quick_specs:
		var b := Button.new()
		b.text = String(sp[0])
		b.custom_minimum_size = Vector2(64.0, 40.0)
		b.add_theme_font_size_override("font_size", 13)
		_style_btn(b, Color(0.99, 0.97, 0.90, 0.88), Color(0.24, 0.16, 0.10), 18)
		var cb: Callable = sp[1]
		b.pressed.connect(func():
			SoundSynth.play_ui_tap()
			cb.call()
		)
		_top_bar.add_child(b)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_lbl.offset_top = 74.0
	_toast_lbl.offset_bottom = 112.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl.add_theme_font_size_override("font_size", 15)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.99, 0.92))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.12, 0.06, 0.92))
	_toast_lbl.add_theme_constant_override("outline_size", 6)
	add_child(_toast_lbl)

func _build_more_popover() -> void:
	_more_panel = PanelContainer.new()
	_more_panel.visible = false
	_more_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_more_panel.offset_left = -168.0
	_more_panel.offset_right = -18.0
	_more_panel.offset_top = 68.0
	_more_panel.offset_bottom = 264.0
	_more_panel.add_theme_stylebox_override("panel", _make_pill(Color(0.99, 0.97, 0.91, 0.95), Color(0.50, 0.36, 0.22, 0.72), 18, 10))
	add_child(_more_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_more_panel.add_child(vb)

	var items := [
		["☀ 切换时辰", Callable(GameState, "cycle_time_period")],
		["✿ 切换四季", Callable(GameState, "cycle_season")],
		["☂ 切换雨雪", Callable(GameState, "toggle_weather")],
		["◆ 保存存档", Callable(self, "_on_save_clicked")]
	]
	for it in items:
		var b := Button.new()
		b.text = String(it[0])
		b.custom_minimum_size = Vector2(126.0, 38.0)
		b.add_theme_font_size_override("font_size", 14)
		_style_btn(b, Color(0.97, 0.94, 0.86, 0.95), Color(0.24, 0.16, 0.10), 14)
		var cb: Callable = it[1]
		b.pressed.connect(func():
			SoundSynth.play_ui_tap()
			cb.call()
		)
		vb.add_child(b)

func _toggle_more() -> void:
	_more_panel.visible = not _more_panel.visible

func _on_audio_clicked() -> void:
	var msg := SoundSynth.cycle_audio_mode()
	if _audio_btn:
		_audio_btn.text = SoundSynth.get_mode_label()
	_show_toast(msg)

func _on_save_clicked() -> void:
	GameState.save_game()
	SoundSynth.play_harvest()
	_more_panel.visible = false
	_show_toast("已将小院进度保存至本地存档！")

func _build_bottom_controls() -> void:
	# Clean compact context prompt pill right above bottom-right buttons
	_prompt_pill = Label.new()
	_prompt_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_prompt_pill.offset_left = -420.0
	_prompt_pill.offset_right = -24.0
	_prompt_pill.offset_top = -176.0
	_prompt_pill.offset_bottom = -142.0
	_prompt_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.add_theme_font_size_override("font_size", 15)
	_prompt_pill.add_theme_color_override("font_color", Color(1.0, 0.99, 0.92))
	_prompt_pill.add_theme_color_override("font_outline_color", Color(0.18, 0.12, 0.06, 0.92))
	_prompt_pill.add_theme_constant_override("outline_size", 6)
	add_child(_prompt_pill)

	# Compact right-side controls (Seed switcher chip + Jump/Horn + Smart Context Action Button)
	var right_col := VBoxContainer.new()
	right_col.name = "RightControls"
	right_col.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_col.offset_left = -214.0
	right_col.offset_right = -20.0
	right_col.offset_top = -148.0
	right_col.offset_bottom = -22.0
	right_col.alignment = BoxContainer.ALIGNMENT_END
	right_col.add_theme_constant_override("separation", 8)
	add_child(right_col)

	_seed_btn = Button.new()
	_seed_btn.custom_minimum_size = Vector2(126.0, 32.0)
	_seed_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_seed_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(_seed_btn, Color(0.99, 0.97, 0.90, 0.88), Color(0.22, 0.46, 0.28), 14)
	_seed_btn.pressed.connect(func():
		SoundSynth.play_ui_tap()
		var keys := GameState.CROPS.keys()
		var idx := keys.find(GameState.selected_seed)
		GameState.selected_seed = String(keys[(idx + 1) % keys.size()])
		_refresh_seed_chip()
		_show_toast("已切换随身菜种：「%s」（%d 铜钱）" % [GameState.get_item_name(GameState.selected_seed), int(GameState.CROPS[GameState.selected_seed]["seed_cost"])])
	)
	right_col.add_child(_seed_btn)

	var right_btns := HBoxContainer.new()
	right_btns.alignment = BoxContainer.ALIGNMENT_END
	right_btns.add_theme_constant_override("separation", 12)
	right_col.add_child(right_btns)

	_jump_btn = Button.new()
	_jump_btn.text = "跳"
	_jump_btn.custom_minimum_size = Vector2(62.0, 62.0)
	_jump_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_jump_btn.add_theme_font_size_override("font_size", 17)
	_style_btn(_jump_btn, Color(0.99, 0.97, 0.90, 0.88), Color(0.24, 0.16, 0.10), 31)
	_jump_btn.pressed.connect(func(): world.trigger_jump_or_horn())
	right_btns.add_child(_jump_btn)

	_action_btn = Button.new()
	_action_btn.text = "互动"
	_action_btn.custom_minimum_size = Vector2(88.0, 88.0)
	_action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_action_btn.add_theme_font_size_override("font_size", 19)
	_style_btn(_action_btn, Color(0.22, 0.58, 0.36, 0.94), Color(1.0, 0.99, 0.92), 44)
	_action_btn.pressed.connect(func(): world.perform_primary_action())
	right_btns.add_child(_action_btn)

func _refresh_seed_chip() -> void:
	if _seed_btn:
		_seed_btn.text = "✿ 菜种·%s" % GameState.get_item_name(GameState.selected_seed)

func _apply_safe_area() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		return
	_last_vp_size = vp
	# Convert OS safe area (iPhone Dynamic Island / Notch / Home Indicator) into UI coordinates
	var win_sz := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var pad_l := 16.0
	var pad_r := 16.0
	var pad_t := 14.0
	var pad_b := 18.0
	if win_sz.x > 0.0 and win_sz.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
		var sx := vp.x / win_sz.x
		var sy := vp.y / win_sz.y
		pad_l = maxf(pad_l, float(safe.position.x) * sx + 8.0)
		pad_t = maxf(pad_t, float(safe.position.y) * sy + 8.0)
		pad_r = maxf(pad_r, (win_sz.x - float(safe.position.x + safe.size.x)) * sx + 8.0)
		pad_b = maxf(pad_b, (win_sz.y - float(safe.position.y + safe.size.y)) * sy + 12.0)

	if _top_bar:
		_top_bar.offset_left = pad_l
		_top_bar.offset_top = pad_t
		_top_bar.offset_right = -pad_r
		_top_bar.offset_bottom = pad_t + 54.0
	if _more_panel:
		_more_panel.offset_right = -pad_r
		_more_panel.offset_left = -pad_r - 150.0
		_more_panel.offset_top = pad_t + 58.0
		_more_panel.offset_bottom = pad_t + 252.0
	if _toast_lbl:
		_toast_lbl.offset_top = pad_t + 62.0
		_toast_lbl.offset_bottom = pad_t + 100.0
	var rc := get_node_or_null("RightControls") as Control
	if rc:
		rc.offset_right = -pad_r - 4.0
		rc.offset_left = -pad_r - 200.0
		rc.offset_bottom = -pad_b - 6.0
		rc.offset_top = -pad_b - 142.0
	if _prompt_pill:
		_prompt_pill.offset_right = -pad_r - 8.0
		_prompt_pill.offset_left = -pad_r - 560.0
		_prompt_pill.offset_bottom = -pad_b - 146.0
		_prompt_pill.offset_top = -pad_b - 180.0
	if _joy:
		_joy.set_idle_anchor(Vector2(pad_l + 96.0, vp.y - pad_b - 94.0))
	if _hub_panel:
		var hw := minf(295.0, (vp.x - pad_l - pad_r) * 0.48)
		var hh := minf(240.0, (vp.y - pad_t - pad_b) * 0.43)
		_hub_panel.offset_left = -hw
		_hub_panel.offset_right = hw
		_hub_panel.offset_top = -hh
		_hub_panel.offset_bottom = hh
	if _bag_panel:
		var bw := minf(260.0, (vp.x - pad_l - pad_r) * 0.48)
		var bh := minf(225.0, (vp.y - pad_t - pad_b) * 0.42)
		_bag_panel.offset_left = -bw
		_bag_panel.offset_right = bw
		_bag_panel.offset_top = -bh
		_bag_panel.offset_bottom = bh

func _build_dialogue_box() -> void:
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.visible = false
	_dialogue_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue_panel.offset_left = 36.0
	_dialogue_panel.offset_right = -36.0
	_dialogue_panel.offset_top = -205.0
	_dialogue_panel.offset_bottom = -24.0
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
	_more_panel.visible = false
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
		if world:
			world.set_talking_npc("")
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
	_more_panel.visible = false
	if _hub_panel:
		_hub_panel.visible = false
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
			_refresh_seed_chip()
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

# ==========================================================
# v6.2 UNIFIED 4-TAB COURTYARD HUB (每日点单 · 小院小铺 · 夏日换装 · 盛夏图鉴)
# ==========================================================
func _build_hub_drawer() -> void:
	_hub_panel = PanelContainer.new()
	_hub_panel.visible = false
	_hub_panel.set_anchors_preset(Control.PRESET_CENTER)
	_hub_panel.offset_left = -285.0
	_hub_panel.offset_right = 285.0
	_hub_panel.offset_top = -232.0
	_hub_panel.offset_bottom = 232.0
	_hub_panel.add_theme_stylebox_override("panel", _make_pill(Color(0.99, 0.97, 0.91, 0.98), Color(0.50, 0.35, 0.20, 0.92), 22, 14))
	add_child(_hub_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	_hub_panel.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vb.add_child(head)

	var ttl := Label.new()
	ttl.text = "★ 盛夏手账与乡市小铺"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 18)
	ttl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	head.add_child(ttl)

	_hub_coins_lbl = Label.new()
	_hub_coins_lbl.add_theme_font_size_override("font_size", 15)
	_hub_coins_lbl.add_theme_color_override("font_color", Color(0.68, 0.38, 0.08))
	head.add_child(_hub_coins_lbl)

	var close_b := Button.new()
	close_b.text = "关闭"
	_style_btn(close_b, Color(0.92, 0.87, 0.76), Color(0.26, 0.17, 0.10), 12)
	close_b.pressed.connect(func():
		SoundSynth.play_ui_tap()
		_hub_panel.visible = false
	)
	head.add_child(close_b)

	# 4 Sleek Navigation Tabs
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	vb.add_child(tab_bar)
	var tab_titles: Array[String] = ["★ 今日点单", "✿ 小院小铺", "♦ 夏日换装", "❖ 盛夏图鉴"]
	_hub_tab_btns.clear()
	for ti in range(tab_titles.size()):
		var tb := Button.new()
		tb.text = tab_titles[ti]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0.0, 36.0)
		tb.add_theme_font_size_override("font_size", 14)
		var idx := ti
		tb.pressed.connect(func():
			SoundSynth.play_ui_tap()
			_hub_tab = idx
			_rebuild_hub()
		)
		tab_bar.add_child(tb)
		_hub_tab_btns.append(tb)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)

	_hub_content = VBoxContainer.new()
	_hub_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_content.add_theme_constant_override("separation", 8)
	sc.add_child(_hub_content)

func _open_hub(tab_idx: int = 0) -> void:
	_more_panel.visible = false
	_bag_panel.visible = false
	_hub_tab = clampi(tab_idx, 0, 3)
	_hub_panel.visible = true
	_rebuild_hub()

func _toggle_hub() -> void:
	if _hub_panel.visible:
		_hub_panel.visible = false
	else:
		var def_tab := 0
		if not GameState.has_ready_order() and GameState.get_claimable_milestone() > 0:
			def_tab = 3
		_open_hub(def_tab)

func _refresh_hub_if_open() -> void:
	if _hub_panel and _hub_panel.visible:
		_rebuild_hub()

func _make_hub_card(bg: Color = Color(0.97, 0.94, 0.86, 0.96)) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_pill(bg, Color(0.54, 0.40, 0.24, 0.42), 14, 10))
	return card

func _rebuild_hub() -> void:
	if not _hub_content:
		return
	for c in _hub_content.get_children():
		c.queue_free()
	if _hub_coins_lbl:
		_hub_coins_lbl.text = "● %d 铜钱" % GameState.coins

	for i in range(_hub_tab_btns.size()):
		var active := (i == _hub_tab)
		_style_btn(
			_hub_tab_btns[i],
			Color(0.22, 0.56, 0.35) if active else Color(0.95, 0.91, 0.82),
			Color(1.0, 0.99, 0.92) if active else Color(0.28, 0.19, 0.12),
			12
		)

	if _hub_tab == 0:
		_build_orders_tab()
	elif _hub_tab == 1:
		_build_shop_tab()
	elif _hub_tab == 2:
		_build_outfits_tab()
	else:
		_build_journal_tab()

func _build_orders_tab() -> void:
	var done_cnt := GameState.get_completed_daily_orders_count()
	var hdr := Label.new()
	hdr.text = "第 %d 天乡邻点单（已完成 %d/3 · 满 3 单额外嘉奖 +100 铜钱！累计 %d 单）" % [
		GameState.day_count, done_cnt, GameState.orders_completed_total
	]
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.20, 0.48, 0.28))
	_hub_content.add_child(hdr)

	for i in range(GameState.daily_orders.size()):
		var ord: Dictionary = GameState.daily_orders[i]
		var iid := String(ord["item"])
		var need := int(ord["count"])
		var have := GameState.get_item_count(iid)
		var is_done := bool(ord.get("done", false))
		var can_fill := (not is_done) and have >= need

		var card := _make_hub_card(Color(0.91, 0.96, 0.89, 0.96) if can_fill else Color(0.97, 0.94, 0.86, 0.96))
		_hub_content.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_theme_constant_override("separation", 3)
		hb.add_child(lv)

		var t_lbl := Label.new()
		t_lbl.text = "%s  ·  需要「%s」×%d（已有 %d）" % [String(ord["npc"]), GameState.get_item_name(iid), need, have]
		t_lbl.add_theme_font_size_override("font_size", 15)
		t_lbl.add_theme_color_override("font_color", Color(0.22, 0.14, 0.08))
		lv.add_child(t_lbl)

		var q_lbl := Label.new()
		q_lbl.text = "“%s”" % String(ord["quote"])
		q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_lbl.add_theme_font_size_override("font_size", 13)
		q_lbl.add_theme_color_override("font_color", Color(0.42, 0.30, 0.20))
		lv.add_child(q_lbl)

		var r_lbl := Label.new()
		r_lbl.text = "报酬：+%d 铜钱  |  小白亲密度 +%d" % [int(ord["coins"]), int(ord["aff"])]
		r_lbl.add_theme_font_size_override("font_size", 12)
		r_lbl.add_theme_color_override("font_color", Color(0.68, 0.38, 0.08))
		lv.add_child(r_lbl)

		var act_b := Button.new()
		act_b.custom_minimum_size = Vector2(92.0, 42.0)
		act_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_b.add_theme_font_size_override("font_size", 14)
		if is_done:
			act_b.text = "已交付 ✓"
			act_b.disabled = true
			_style_btn(act_b, Color(0.84, 0.82, 0.76), Color(0.44, 0.40, 0.34), 12)
		elif can_fill:
			act_b.text = "立即交付"
			_style_btn(act_b, Color(0.22, 0.58, 0.36), Color(1.0, 0.99, 0.92), 12)
			var oidx := i
			act_b.pressed.connect(func():
				if GameState.fulfill_order(oidx):
					SoundSynth.play_quest_done()
					if world:
						world.trigger_order_celebration()
					_rebuild_hub()
			)
		else:
			act_b.text = "还差 %d 份" % (need - have)
			_style_btn(act_b, Color(0.92, 0.88, 0.78), Color(0.50, 0.38, 0.26), 12)
			act_b.pressed.connect(func():
				SoundSynth.play_ui_tap()
				GameState.toast_requested.emit("去菜畦、荷塘或土灶备齐「%s」就能来交付啦！" % GameState.get_item_name(iid))
			)
		hb.add_child(act_b)

func _build_shop_tab() -> void:
	var hdr := Label.new()
	hdr.text = "用铜钱添置真实 3D 庭院风物与农具升级（添置后立即出现在小院中！已拥有 %d/%d）" % [
		GameState.owned_decor.size(), GameState.DECOR_CATALOG.size()
	]
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.20, 0.48, 0.28))
	_hub_content.add_child(hdr)

	for d in GameState.DECOR_CATALOG:
		var did := String(d["id"])
		var cost := int(d["cost"])
		var owned := GameState.has_decor(did)
		var card := _make_hub_card(Color(0.92, 0.96, 0.90, 0.96) if owned else Color(0.97, 0.94, 0.86, 0.96))
		_hub_content.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_theme_constant_override("separation", 2)
		hb.add_child(lv)

		var nm := Label.new()
		nm.text = "✿ %s" % String(d["name"])
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_color_override("font_color", Color(0.22, 0.14, 0.08))
		lv.add_child(nm)

		var ds := Label.new()
		ds.text = String(d["desc"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
		ds.add_theme_color_override("font_color", Color(0.42, 0.30, 0.20))
		lv.add_child(ds)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96.0, 40.0)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", 13)
		if owned:
			btn.text = "已布置 ✓"
			btn.disabled = true
			_style_btn(btn, Color(0.84, 0.88, 0.80), Color(0.24, 0.46, 0.28), 12)
		else:
			btn.text = "%d 铜钱" % cost
			var afford := GameState.coins >= cost
			_style_btn(btn, Color(0.88, 0.64, 0.24) if afford else Color(0.90, 0.86, 0.78), Color(1.0, 0.99, 0.92) if afford else Color(0.50, 0.40, 0.30), 12)
			btn.pressed.connect(func():
				if GameState.buy_decor(did):
					_rebuild_hub()
			)
		hb.add_child(btn)

func _build_outfits_tab() -> void:
	var hdr := Label.new()
	hdr.text = "为小院主角换上不同配色夏日穿搭（即时切换 3D 人物装扮！已解锁 %d/%d）" % [
		GameState.owned_outfits.size(), GameState.OUTFIT_CATALOG.size()
	]
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.20, 0.48, 0.28))
	_hub_content.add_child(hdr)

	for o in GameState.OUTFIT_CATALOG:
		var oid := String(o["id"])
		var cost := int(o["cost"])
		var owned := GameState.owned_outfits.has(oid)
		var worn := GameState.active_outfit == oid

		var card := _make_hub_card(Color(0.91, 0.96, 0.90, 0.96) if worn else Color(0.97, 0.94, 0.86, 0.96))
		_hub_content.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		# Live color swatch chips showing pants + hat ribbon palette!
		var sw_box := VBoxContainer.new()
		sw_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sw_box.add_theme_constant_override("separation", 3)
		hb.add_child(sw_box)
		for ck in ["pants", "ribbon"]:
			var cr := ColorRect.new()
			cr.custom_minimum_size = Vector2(28.0, 14.0)
			cr.color = o[ck]
			sw_box.add_child(cr)

		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_theme_constant_override("separation", 2)
		hb.add_child(lv)

		var nm := Label.new()
		nm.text = String(o["name"])
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_color_override("font_color", Color(0.22, 0.14, 0.08))
		lv.add_child(nm)

		var ds := Label.new()
		ds.text = String(o["desc"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
		ds.add_theme_color_override("font_color", Color(0.42, 0.30, 0.20))
		lv.add_child(ds)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96.0, 40.0)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", 13)
		if worn:
			btn.text = "穿着中 ✓"
			btn.disabled = true
			_style_btn(btn, Color(0.84, 0.88, 0.80), Color(0.24, 0.46, 0.28), 12)
		elif owned:
			btn.text = "换上"
			_style_btn(btn, Color(0.22, 0.58, 0.36), Color(1.0, 0.99, 0.92), 12)
			btn.pressed.connect(func():
				SoundSynth.play_harvest()
				GameState.buy_or_equip_outfit(oid)
				_rebuild_hub()
			)
		else:
			btn.text = "%d 铜钱" % cost
			var afford := GameState.coins >= cost
			_style_btn(btn, Color(0.88, 0.64, 0.24) if afford else Color(0.90, 0.86, 0.78), Color(1.0, 0.99, 0.92) if afford else Color(0.50, 0.40, 0.30), 12)
			btn.pressed.connect(func():
				if GameState.buy_or_equip_outfit(oid):
					SoundSynth.play_quest_done()
					_rebuild_hub()
			)
		hb.add_child(btn)

func _build_journal_tab() -> void:
	var disc_cnt := GameState.get_discovered_count()
	var total_cnt := GameState.JOURNAL_CATALOG.size()
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	_hub_content.add_child(top_hb)

	var hdr := Label.new()
	hdr.text = "盛夏手账收录进度：%d / %d（每收集 5 条领 +100 铜钱嘉奖！）" % [disc_cnt, total_cnt]
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.20, 0.48, 0.28))
	top_hb.add_child(hdr)

	var claim_m := GameState.get_claimable_milestone()
	if claim_m > 0:
		var cb := Button.new()
		cb.text = "领满 %d 条 +100钱" % claim_m
		cb.custom_minimum_size = Vector2(138.0, 34.0)
		cb.add_theme_font_size_override("font_size", 13)
		_style_btn(cb, Color(0.88, 0.62, 0.18), Color(1.0, 0.99, 0.92), 12)
		cb.pressed.connect(func():
			if GameState.claim_journal_milestone(claim_m):
				SoundSynth.play_quest_done()
				_rebuild_hub()
		)
		top_hb.add_child(cb)

	var last_cat := ""
	for je in GameState.JOURNAL_CATALOG:
		var cat := String(je["cat"])
		if cat != last_cat:
			last_cat = cat
			var ch := Label.new()
			ch.text = "◆ %s" % cat
			ch.add_theme_font_size_override("font_size", 14)
			ch.add_theme_color_override("font_color", Color(0.56, 0.30, 0.10))
			_hub_content.add_child(ch)

		var jid := String(je["id"])
		var unlocked := GameState.discovered.has(jid)
		var card := _make_hub_card(Color(0.98, 0.96, 0.89, 0.96) if unlocked else Color(0.92, 0.90, 0.84, 0.85))
		_hub_content.add_child(card)
		var lv := VBoxContainer.new()
		lv.add_theme_constant_override("separation", 2)
		card.add_child(lv)

		var nm := Label.new()
		nm.text = ("★ " + String(je["name"])) if unlocked else "○ ？？？ （尚未收录）"
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", Color(0.20, 0.14, 0.08) if unlocked else Color(0.54, 0.48, 0.40))
		lv.add_child(nm)

		var nt := Label.new()
		nt.text = String(je["note"]) if unlocked else "去菜畦种植、荷塘垂钓、土灶烹制或探索四季与小铺解锁这条手账吧。"
		nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nt.add_theme_font_size_override("font_size", 12)
		nt.add_theme_color_override("font_color", Color(0.42, 0.32, 0.22) if unlocked else Color(0.58, 0.52, 0.44))
		lv.add_child(nt)

func _build_sleep_overlay() -> void:
	_sleep_overlay = ColorRect.new()
	_sleep_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep_overlay.color = Color(0.05, 0.08, 0.16, 1.0)
	_sleep_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_sleep_overlay.visible = false
	_sleep_overlay.modulate.a = 0.0
	_sleep_overlay.z_index = 200
	add_child(_sleep_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_overlay.add_child(cc)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	cc.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.text = "☽  老屋枕星眠 · 盛夏好梦  ☽"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.70))
	vb.add_child(title_lbl)

	_sleep_lbl = Label.new()
	_sleep_lbl.text = "夜色渐深，老屋安眠中 · 听虫鸣伴好梦…"
	_sleep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sleep_lbl.add_theme_font_size_override("font_size", 17)
	_sleep_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86))
	vb.add_child(_sleep_lbl)

func _begin_sleep_curtain() -> void:
	if _sleep_phase > 0 or not _sleep_overlay:
		return
	_more_panel.visible = false
	_hub_panel.visible = false
	_bag_panel.visible = false
	_dialogue_panel.visible = false
	_reset_all_touches()
	_sleep_phase = 1
	_sleep_t = 0.0
	_sleep_overlay.color = Color(0.05, 0.08, 0.16, 1.0)
	_sleep_overlay.modulate.a = 0.0
	_sleep_overlay.visible = true
	if _sleep_lbl:
		_sleep_lbl.text = "夜色渐深，老屋安眠中 · 听虫鸣伴好梦…"

func _open_minigame(kind: String, ctx: Dictionary) -> void:
	_more_panel.visible = false
	_hub_panel.visible = false
	_bag_panel.visible = false
	if kind == "fishing":
		_minigames.open_fishing(bool(ctx.get("from_boat", false)))
	elif kind == "cooking":
		_minigames.open_cooking()

func _on_prompt_updated(label_text: String, can_act: bool, mode_str: String, short_btn: String) -> void:
	_prompt_pill.text = label_text
	_prompt_pill.visible = (label_text != "")
	if _seed_btn:
		_seed_btn.visible = (mode_str == "foot")
	if mode_str == "scooter":
		_action_btn.text = "下车"
		_jump_btn.text = "滴滴"
	elif mode_str == "boat_dock":
		_action_btn.text = "靠岸"
		_jump_btn.text = "划桨"
	elif mode_str == "boat_fish":
		_action_btn.text = "垂钓"
		_jump_btn.text = "划桨"
	elif mode_str == "swing":
		_action_btn.text = "荡高"
		_jump_btn.text = "下来"
	elif mode_str == "bench":
		_action_btn.text = "品茶"
		_jump_btn.text = "起身"
	elif mode_str == "table_seat":
		_action_btn.text = "品尝"
		_jump_btn.text = "起身"
	else:
		_action_btn.text = short_btn if short_btn != "" else ("互动" if can_act else "伸懒腰")
		_jump_btn.text = "跳"
	_action_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if can_act else Color(1.0, 1.0, 1.0, 0.82)

func _refresh_top_bar() -> void:
	if _status_label:
		_status_label.text = "第%d天 · %s · %s  |  %d铜钱  |  ♥%d" % [
			GameState.day_count,
			GameState.get_season_name(),
			GameState.get_time_string(),
			GameState.coins,
			GameState.cat_affection
		]
	if _stamina_bar:
		_stamina_bar.value = GameState.stamina
	if _hub_btn:
		var alert := GameState.has_ready_order() or GameState.get_claimable_milestone() > 0
		_hub_btn.text = "★ 可领!" if alert else "★ 手账"
		_style_btn(
			_hub_btn,
			Color(0.95, 0.80, 0.36, 0.96) if alert else Color(0.99, 0.97, 0.90, 0.90),
			Color(0.32, 0.16, 0.04) if alert else Color(0.42, 0.24, 0.08),
			18
		)

func _show_toast(msg: String) -> void:
	if _toast_lbl:
		_toast_lbl.text = msg
		_toast_lbl.visible = true
		_toast_timer = 4.2

func _reset_all_touches() -> void:
	_touches.clear()
	_joy_touch_id = -1
	_last_pinch_dist = 0.0
	if _joy:
		_joy.end_floating()
	if world:
		world.joy_input = Vector2.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if _sleep_phase > 0 or _minigames.visible or _dialogue_panel.visible or _bag_panel.visible or _hub_panel.visible:
		if _joy_touch_id != -1 or not _touches.is_empty():
			_reset_all_touches()
		return

	# Close "More" popover if tapping anywhere else on the world
	if _more_panel.visible:
		if (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
			_more_panel.visible = false

	var vp := get_viewport().get_visible_rect().size

	# 1. NATIVE MULTI-TOUCH ROUTER (iOS / iPadOS — zero mouse-emulation double-fire!)
	if event is InputEventScreenTouch:
		_seen_real_touch = true
		var st := event as InputEventScreenTouch
		var now_ms := Time.get_ticks_msec()
		if st.pressed:
			var is_left := st.position.x < vp.x * 0.44
			var role := "left_pending" if (is_left and _joy_touch_id == -1) else "right_pending"
			_touches[st.index] = {
				"start": st.position,
				"pos": st.position,
				"t_ms": now_ms,
				"role": role
			}
			# Two-finger pinch zoom whenever 2 non-joystick fingers are on screen
			var non_joy := _get_non_joy_touch_positions()
			if non_joy.size() >= 2:
				_last_pinch_dist = non_joy[0].distance_to(non_joy[1])
		else:
			if _touches.has(st.index):
				var td: Dictionary = _touches[st.index]
				var role := String(td["role"])
				var moved := (st.position - (td["start"] as Vector2)).length()
				var elapsed := now_ms - int(td["t_ms"])
				_touches.erase(st.index)
				if st.index == _joy_touch_id:
					_joy_touch_id = -1
					_joy.end_floating()
					world.joy_input = Vector2.ZERO
				elif (role == "left_pending" or role == "right_pending") and moved < 18.0 and elapsed < 320:
					# Crisp Tap-to-Walk / Tap-to-Interact!
					world.handle_screen_tap(st.position)
			_last_pinch_dist = 0.0
		return

	if event is InputEventScreenDrag:
		_seen_real_touch = true
		var sd := event as InputEventScreenDrag
		if not _touches.has(sd.index):
			return
		var td: Dictionary = _touches[sd.index]
		td["pos"] = sd.position
		var role := String(td["role"])
		var start_p: Vector2 = td["start"]

		# Check two-finger pinch zoom first (when 2 non-joy fingers are dragging)
		var non_joy := _get_non_joy_touch_positions()
		if non_joy.size() >= 2 and sd.index != _joy_touch_id:
			var d := non_joy[0].distance_to(non_joy[1])
			if _last_pinch_dist > 10.0:
				world.adjust_zoom((_last_pinch_dist - d) * 0.022)
			_last_pinch_dist = d
			td["role"] = "pinch"
			return

		if role == "left_pending":
			if sd.position.distance_to(start_p) > 12.0:
				td["role"] = "joy"
				_joy_touch_id = sd.index
				_joy.begin_floating(start_p)
				world.joy_input = _joy.update_drag(sd.position)
		elif role == "joy":
			world.joy_input = _joy.update_drag(sd.position)
		elif role == "right_pending":
			if sd.position.distance_to(start_p) > 10.0:
				td["role"] = "orbit"
				world.orbit_camera(sd.relative.x * 0.0046, sd.relative.y * 0.0036)
		elif role == "orbit":
			world.orbit_camera(sd.relative.x * 0.0046, sd.relative.y * 0.0036)
		return

	# 2. DESKTOP MOUSE FALLBACK (completely ignored once any real touchscreen event arrives!)
	if _seen_real_touch:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			world.adjust_zoom(-1.1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			world.adjust_zoom(1.1)
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_mouse_down = true
				_mouse_start = mb.position
				_mouse_t_ms = Time.get_ticks_msec()
				_mouse_dragging = false
			else:
				var moved := mb.position.distance_to(_mouse_start)
				var elapsed := Time.get_ticks_msec() - _mouse_t_ms
				if _mouse_down and not _mouse_dragging and moved < 14.0 and elapsed < 320 and mb.button_index == MOUSE_BUTTON_LEFT:
					world.handle_screen_tap(mb.position)
				_mouse_down = false
				_mouse_dragging = false
	elif event is InputEventMouseMotion and _mouse_down:
		var mm := event as InputEventMouseMotion
		if not _mouse_dragging and mm.position.distance_to(_mouse_start) > 10.0:
			_mouse_dragging = true
		if _mouse_dragging:
			world.orbit_camera(mm.relative.x * 0.0048, mm.relative.y * 0.0038)

func _get_non_joy_touch_positions() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for k in _touches.keys():
		if int(k) != _joy_touch_id:
			pts.append(_touches[k]["pos"] as Vector2)
	return pts

func _process(delta: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.distance_to(_last_vp_size) > 4.0:
		_apply_safe_area()
	_refresh_top_bar()
	var modal_open := (_sleep_phase > 0) or _minigames.visible or _dialogue_panel.visible or _hub_panel.visible or _bag_panel.visible
	var rc := get_node_or_null("RightControls") as Control
	if rc:
		rc.visible = not modal_open
	if _joy:
		_joy.visible = not modal_open
	if _prompt_pill:
		_prompt_pill.visible = (not modal_open) and (_prompt_pill.text != "")
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_lbl:
			_toast_lbl.visible = false
	if _sleep_phase > 0 and _sleep_overlay:
		_sleep_t += delta
		if _sleep_phase == 1:
			var u := clampf(_sleep_t / 0.72, 0.0, 1.0)
			_sleep_overlay.modulate.a = u * u * (3.0 - 2.0 * u)
			if _sleep_t >= 0.72:
				_sleep_phase = 2
				_sleep_t = 0.0
				_sleep_overlay.modulate.a = 1.0
				if _sleep_lbl:
					_sleep_lbl.text = "☀ 晨雾初散 · 鸡鸣报晓，体力已全满！"
				if world:
					world.finish_sleep_dawn()
		elif _sleep_phase == 2:
			var u := clampf(_sleep_t / 0.68, 0.0, 1.0)
			_sleep_overlay.color = Color(0.05, 0.08, 0.16, 1.0).lerp(Color(0.24, 0.17, 0.22, 1.0), u)
			if _sleep_t >= 0.68:
				_sleep_phase = 3
				_sleep_t = 0.0
		elif _sleep_phase == 3:
			var u := clampf(_sleep_t / 0.72, 0.0, 1.0)
			_sleep_overlay.modulate.a = 1.0 - (u * u * (3.0 - 2.0 * u))
			if _sleep_t >= 0.72:
				_sleep_overlay.visible = false
				_sleep_overlay.modulate.a = 0.0
				_sleep_overlay.color = Color(0.05, 0.08, 0.16, 1.0)
				_sleep_phase = 0
				_sleep_t = 0.0
		return
	if Input.is_action_just_pressed("interact") and not _minigames.visible and not _dialogue_panel.visible and not _hub_panel.visible:
		world.perform_primary_action()
	if Input.is_action_just_pressed("jump") and not _minigames.visible and not _dialogue_panel.visible and not _hub_panel.visible:
		world.trigger_jump_or_horn()
