class_name ActionMinigames
extends Control

signal minigame_closed(refresh_table: bool)
signal fishing_live_update(phase: String, reeling: bool, fish_id: String)
signal cooking_live_update(event_kind: String, dish_id: String)

var _panel: PanelContainer
var _content: VBoxContainer
var _mode: String = ""

# Fishing state (Stardew-style live reel tension!)
var _fish_phase: String = "wait" # wait / reel
var _fish_wait_timer: float = 0.0
var _fish_pos: float = 0.45
var _fish_target: float = 0.6
var _fish_target_timer: float = 0.0
var _bar_pos: float = 0.42
var _bar_vel: float = 0.0
var _bar_size: float = 0.28
var _catch_prog: float = 0.32
var _reel_held: bool = false
var _last_reel_sent: bool = false
var _from_boat: bool = false
var _hooked_king_id: String = ""
var _fish_status_lbl: Label
var _fish_draw_box: Control
var _fish_btn: Button

# Cooking state (Wok heat-zone stir-fry timing!)
var _cook_recipe: Dictionary = {}
var _cook_needle: float = 0.1
var _cook_dir: float = 1.0
var _cook_hits: int = 0
var _cook_misses: int = 0
var _cook_draw_box: Control
var _cook_status_lbl: Label

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Soft translucent veil so the live 3D hero fishing/cooking remains crystal clear above!
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.08, 0.06, 0.04, 0.16)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dimmer)

	var dock := MarginContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock.add_theme_constant_override("margin_left", 16)
	dock.add_theme_constant_override("margin_right", 16)
	dock.add_theme_constant_override("margin_top", 24)
	dock.add_theme_constant_override("margin_bottom", 22)
	add_child(dock)

	var vb_align := VBoxContainer.new()
	vb_align.alignment = BoxContainer.ALIGNMENT_END
	dock.add_child(vb_align)

	var hb_center := HBoxContainer.new()
	hb_center.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_align.add_child(hb_center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(390.0, 238.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.97, 0.91, 0.95)
	sb.border_color = Color(0.56, 0.40, 0.24, 0.88)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", sb)
	hb_center.add_child(_panel)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 9)
	_panel.add_child(_content)

func _clear_content() -> void:
	for c in _content.get_children():
		c.queue_free()

func _make_pill(bg: Color, border: Color, radius: int = 16, pad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

func _style_btn(b: Button, bg: Color, fg: Color, radius: int = 16) -> void:
	var normal := _make_pill(bg, Color(0.54, 0.38, 0.22, 0.65), radius, 8)
	var pressed := _make_pill(bg.darkened(0.10), Color(0.42, 0.28, 0.14, 0.85), radius, 8)
	var disabled := _make_pill(Color(0.91, 0.88, 0.80, 0.75), Color(0.65, 0.56, 0.44, 0.45), radius, 8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.46, 0.36, 0.85))
	b.add_theme_font_size_override("font_size", 16)

func open_fishing(from_boat: bool) -> void:
	_clear_content()
	_mode = "fishing"
	_from_boat = from_boat
	_hooked_king_id = ""
	_fish_phase = "wait"
	_fish_wait_timer = randf_range(1.2, 2.3)
	_fish_pos = 0.45
	_fish_target = 0.65
	_bar_size = 0.28 + GameState.get_fishing_bar_bonus()
	_bar_pos = 0.36
	_bar_vel = 0.0
	_catch_prog = 0.34
	_reel_held = false
	_last_reel_sent = false
	visible = true
	fishing_live_update.emit("wait", false, "")

	var title := Label.new()
	title.text = "荷塘泛舟垂钓" if from_boat else "木栈道甩竿钓鱼"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)

	_fish_status_lbl = Label.new()
	_fish_status_lbl.text = "浮漂轻轻晃动中，静静等待鱼儿咬钩…"
	_fish_status_lbl.add_theme_font_size_override("font_size", 16)
	_fish_status_lbl.add_theme_color_override("font_color", Color(0.14, 0.44, 0.56))
	_fish_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_fish_status_lbl)

	_fish_draw_box = Control.new()
	_fish_draw_box.custom_minimum_size = Vector2(380.0, 120.0)
	_fish_draw_box.draw.connect(_draw_fishing_bar)
	_content.add_child(_fish_draw_box)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_content.add_child(row)

	_fish_btn = Button.new()
	_fish_btn.text = "长按拉竿收线"
	_fish_btn.custom_minimum_size = Vector2(210.0, 56.0)
	_style_btn(_fish_btn, Color(0.23, 0.57, 0.35), Color(1.0, 0.98, 0.92), 18)
	_fish_btn.button_down.connect(func(): _reel_held = true)
	_fish_btn.button_up.connect(func(): _reel_held = false)
	row.add_child(_fish_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "收竿离开"
	cancel_btn.custom_minimum_size = Vector2(110.0, 56.0)
	_style_btn(cancel_btn, Color(0.95, 0.91, 0.82), Color(0.28, 0.18, 0.10), 18)
	cancel_btn.pressed.connect(func():
		SoundSynth.play_ui_tap()
		_close_all()
	)
	row.add_child(cancel_btn)

func open_cooking() -> void:
	_clear_content()
	_mode = "cooking_pick"
	visible = true
	SoundSynth.play_ui_tap()

	var title := Label.new()
	title.text = "农家土灶 · 挑选今日拿手菜"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.28, 0.16, 0.08))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)

	var sub := Label.new()
	sub.text = "选中食材后进入控火颠勺小游戏，炒好后会自动端上院中石桌！"
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.45, 0.34, 0.22))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(sub)

	for recipe in GameState.DISH_RECIPES:
		var can_cook := true
		var ing_parts: Array[String] = []
		var ings: Dictionary = recipe["ing"]
		for iid in ings.keys():
			var need := int(ings[iid])
			var have := GameState.get_item_count(String(iid))
			if have < need:
				can_cook = false
			ing_parts.append("%s %d/%d" % [GameState.get_item_name(String(iid)), have, need])

		var btn := Button.new()
		btn.text = "%s  （%s）" % [String(recipe["name"]), " · ".join(ing_parts)]
		btn.custom_minimum_size = Vector2(380.0, 44.0)
		btn.disabled = not can_cook
		_style_btn(btn, Color(0.24, 0.56, 0.35), Color(1.0, 0.98, 0.92), 14)
		btn.pressed.connect(func(): _start_wok_minigame(recipe))
		_content.add_child(btn)

	var close_btn := Button.new()
	close_btn.text = "离开灶台"
	close_btn.custom_minimum_size = Vector2(140.0, 42.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(close_btn, Color(0.95, 0.91, 0.82), Color(0.28, 0.18, 0.10), 14)
	close_btn.pressed.connect(func():
		SoundSynth.play_ui_tap()
		_close_all()
	)
	_content.add_child(close_btn)

func _start_wok_minigame(recipe: Dictionary) -> void:
	var ings: Dictionary = recipe["ing"]
	for iid in ings.keys():
		if not GameState.consume_item(String(iid), int(ings[iid])):
			return
	_clear_content()
	_mode = "cooking_wok"
	_cook_recipe = recipe
	_cook_needle = 0.08
	_cook_dir = 1.0
	_cook_hits = 0
	_cook_misses = 0
	SoundSynth.play_sizzle()
	cooking_live_update.emit("start", String(recipe["id"]))

	var title := Label.new()
	title.text = "正在生火烹饪「%s」" % String(recipe["name"])
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.32, 0.16, 0.08))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)

	_cook_status_lbl = Label.new()
	_cook_status_lbl.text = "趁火候指针落入金色热区时，连击 3 次「颠勺翻炒」！（0/3）"
	_cook_status_lbl.add_theme_font_size_override("font_size", 15)
	_cook_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.28, 0.10))
	_cook_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_cook_status_lbl)

	_cook_draw_box = Control.new()
	_cook_draw_box.custom_minimum_size = Vector2(360.0, 88.0)
	_cook_draw_box.draw.connect(_draw_wok_bar)
	_content.add_child(_cook_draw_box)

	var toss_btn := Button.new()
	toss_btn.text = "颠勺翻炒！"
	toss_btn.custom_minimum_size = Vector2(240.0, 56.0)
	toss_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(toss_btn, Color(0.86, 0.42, 0.16), Color(1.0, 0.98, 0.92), 18)
	toss_btn.pressed.connect(_on_wok_toss)
	_content.add_child(toss_btn)

func _on_wok_toss() -> void:
	if _mode != "cooking_wok":
		return
	var did := String(_cook_recipe["id"])
	if _cook_needle >= 0.36 and _cook_needle <= 0.64:
		_cook_hits += 1
		SoundSynth.play_sizzle()
		cooking_live_update.emit("toss_hit", did)
		if _cook_hits >= 3:
			GameState.add_item(did, 1)
			GameState.total_dishes_cooked += 1
			if not GameState.table_dishes.has(did):
				GameState.table_dishes.push_front(did)
				if GameState.table_dishes.size() > 3:
					GameState.table_dishes.pop_back()
			var bonus := 30 if _cook_misses == 0 else 10
			GameState.add_coins(bonus)
			if _cook_misses == 0:
				SoundSynth.play_quest_done()
			else:
				SoundSynth.play_harvest()
			var rank := "绝佳火候" if _cook_misses == 0 else "喷香出锅"
			GameState.toast_requested.emit("★ %s！端上了「%s」并摆上院中石桌（厨艺赏 %d 铜钱）" % [rank, String(_cook_recipe["name"]), bonus])
			GameState.save_game()
			visible = false
			_mode = ""
			cooking_live_update.emit("finish", did)
			minigame_closed.emit(true)
			return
		_cook_status_lbl.text = "火候正好！滋啦飘香！（已成功 %d/3 次）" % _cook_hits
	else:
		_cook_misses += 1
		SoundSynth.play_hoe()
		cooking_live_update.emit("toss_miss", did)
		_cook_status_lbl.text = "偏了一点点，看准中间金色旺火区再颠勺！（%d/3）" % _cook_hits

func _roll_legendary_fish_king() -> String:
	var king_chance := 0.10
	if _from_boat:
		king_chance += 0.08
	if GameState.has_decor("koi_school"):
		king_chance += 0.08
	if GameState.weather == "rain" or GameState.season_idx == 3:
		king_chance += 0.08
	if randf() > king_chance:
		return ""
	if GameState.weather == "rain" and randf() < 0.65:
		return "fish_jade_turtle"
	if (GameState.is_night() or GameState.is_sunset() or GameState.season_idx == 2) and randf() < 0.65:
		return "fish_moon_crab"
	if _from_boat or randf() < 0.55:
		return "fish_gold_koi"
	return "fish_moon_crab"

func _process(delta: float) -> void:
	if not visible:
		return

	if _mode == "fishing":
		if _fish_phase == "wait":
			_fish_wait_timer -= delta
			if _fish_wait_timer <= 0.0:
				_fish_phase = "reel"
				_hooked_king_id = _roll_legendary_fish_king()
				SoundSynth.play_fish_bite()
				fishing_live_update.emit("bite", false, _hooked_king_id)
				if _hooked_king_id != "":
					_fish_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.42, 0.06))
					_fish_status_lbl.text = "★★★ 巨物咬钩！！疑似传说鱼王上钩，稳住绿条！"
				else:
					_fish_status_lbl.add_theme_color_override("font_color", Color(0.14, 0.44, 0.56))
					_fish_status_lbl.text = "★ 鱼咬钩了！长按按钮或空格让绿条框住小鱼！"
		elif _fish_phase == "reel":
			_fish_target_timer -= delta
			if _fish_target_timer <= 0.0:
				_fish_target_timer = randf_range(0.38, 0.92) if _hooked_king_id != "" else randf_range(0.45, 1.15)
				_fish_target = randf_range(0.08, 0.90)
			var fish_spd := 3.15 if _hooked_king_id != "" else 2.5
			_fish_pos = lerpf(_fish_pos, _fish_target, delta * fish_spd)

			var holding := _reel_held or Input.is_action_pressed("jump") or Input.is_action_pressed("interact")
			if holding != _last_reel_sent:
				_last_reel_sent = holding
				fishing_live_update.emit("reel", holding, _hooked_king_id)
			if holding:
				_bar_vel += 2.35 * delta
			else:
				_bar_vel -= 1.85 * delta
			_bar_vel = clampf(_bar_vel, -0.95, 0.95)
			_bar_pos += _bar_vel * delta
			if _bar_pos < 0.0:
				_bar_pos = 0.0
				_bar_vel = maxf(0.0, -_bar_vel * 0.25)
			elif _bar_pos > 1.0 - _bar_size:
				_bar_pos = 1.0 - _bar_size
				_bar_vel = minf(0.0, -_bar_vel * 0.25)

			var inside := _fish_pos >= _bar_pos and _fish_pos <= (_bar_pos + _bar_size)
			if inside:
				_catch_prog = minf(1.0, _catch_prog + delta * (0.31 if _hooked_king_id != "" else 0.34))
			else:
				_catch_prog = maxf(0.0, _catch_prog - delta * (0.24 if _hooked_king_id != "" else 0.22))

			if _catch_prog >= 1.0:
				_finish_fishing(true)
			elif _catch_prog <= 0.0:
				_finish_fishing(false)
		if _fish_draw_box:
			_fish_draw_box.queue_redraw()

	elif _mode == "cooking_wok":
		var spd := 0.95 + float(_cook_hits) * 0.28
		_cook_needle += _cook_dir * spd * delta
		if _cook_needle >= 0.96:
			_cook_needle = 0.96
			_cook_dir = -1.0
		elif _cook_needle <= 0.04:
			_cook_needle = 0.04
			_cook_dir = 1.0
		if _cook_draw_box:
			_cook_draw_box.queue_redraw()

func _finish_fishing(success: bool) -> void:
	visible = false
	_mode = ""
	if success:
		var catch_id := _hooked_king_id
		if catch_id == "":
			var roll := randf()
			catch_id = "carp"
			var has_koi_school := GameState.has_decor("koi_school")
			if (_from_boat and roll > (0.50 if has_koi_school else 0.72)) or (has_koi_school and roll > 0.80):
				catch_id = "koi"
			elif roll > 0.72:
				catch_id = "crayfish"
			elif roll > 0.52:
				catch_id = "lotus"
			elif roll > 0.30:
				catch_id = "shrimp"
		GameState.add_item(catch_id, 1)
		GameState.total_fish_caught += 1
		GameState.today_stats["fish"] = int(GameState.today_stats.get("fish", 0)) + 1
		if _hooked_king_id != "":
			SoundSynth.play_quest_done()
			GameState.toast_requested.emit("★★★ 传说奇遇！！竟钓起了「%s」（估值 %d 铜钱）！" % [GameState.get_item_name(catch_id), GameState.get_item_sell_price(catch_id)])
		else:
			SoundSynth.play_harvest()
			GameState.toast_requested.emit("★ 提竿成功！钓起了一条活蹦乱跳的「%s」！" % GameState.get_item_name(catch_id))
		fishing_live_update.emit("catch", false, catch_id)
		GameState.save_game()
	else:
		SoundSynth.play_splash()
		fishing_live_update.emit("end", false, "")
		GameState.toast_requested.emit("哎呀，鱼儿甩尾脱钩跑掉了，再试一竿吧！")
	_hooked_king_id = ""
	minigame_closed.emit(false)

func _close_all() -> void:
	var prev_mode := _mode
	visible = false
	_mode = ""
	_hooked_king_id = ""
	if prev_mode == "fishing":
		fishing_live_update.emit("end", false, "")
	elif prev_mode.begins_with("cooking"):
		cooking_live_update.emit("end", "")
	minigame_closed.emit(false)

func _draw_fishing_bar() -> void:
	var w := _fish_draw_box.size.x
	# Main horizontal water track
	var track := Rect2(10.0, 14.0, w - 20.0, 42.0)
	_fish_draw_box.draw_rect(track, Color(0.16, 0.36, 0.56) if _hooked_king_id != "" else Color(0.11, 0.42, 0.55), true)

	# Green player capture zone
	var gx := track.position.x + _bar_pos * track.size.x
	var gw := _bar_size * track.size.x
	_fish_draw_box.draw_rect(Rect2(gx, track.position.y + 3.0, gw, track.size.y - 6.0), Color(0.32, 0.84, 0.44, 0.82), true)

	# Darting fish marker (golden crown aura when a Legendary Fish King bites!)
	var fx := track.position.x + _fish_pos * track.size.x
	var fy := track.position.y + track.size.y * 0.5
	if _hooked_king_id != "":
		_fish_draw_box.draw_circle(Vector2(fx, fy), 16.5, Color(1.0, 0.78, 0.14, 0.45))
		_fish_draw_box.draw_circle(Vector2(fx, fy), 13.0, Color(1.0, 0.52, 0.14))
		_fish_draw_box.draw_circle(Vector2(fx + 4.5, fy - 3.5), 2.8, Color(1.0, 0.96, 0.70))
	else:
		_fish_draw_box.draw_circle(Vector2(fx, fy), 12.0, Color(1.0, 0.86, 0.32))
		_fish_draw_box.draw_circle(Vector2(fx + 4.0, fy - 3.0), 2.5, Color(0.15, 0.12, 0.08))

	# Golden catch meter below
	var prog_bg := Rect2(10.0, 74.0, w - 20.0, 22.0)
	_fish_draw_box.draw_rect(prog_bg, Color(0.24, 0.18, 0.12, 0.3), true)
	_fish_draw_box.draw_rect(Rect2(10.0, 74.0, (w - 20.0) * _catch_prog, 22.0), Color(0.95, 0.72, 0.18), true)

func _draw_wok_bar() -> void:
	var w := _cook_draw_box.size.x
	var track := Rect2(10.0, 24.0, w - 20.0, 44.0)
	_cook_draw_box.draw_rect(track, Color(0.30, 0.22, 0.18), true)
	# Golden sweet spot (0.36 .. 0.64)
	var sx := track.position.x + 0.36 * track.size.x
	var sw := 0.28 * track.size.x
	_cook_draw_box.draw_rect(Rect2(sx, track.position.y + 3.0, sw, track.size.y - 6.0), Color(0.96, 0.70, 0.18), true)
	# Moving flame needle
	var nx := track.position.x + _cook_needle * track.size.x
	_cook_draw_box.draw_rect(Rect2(nx - 5.0, track.position.y - 6.0, 10.0, track.size.y + 12.0), Color(1.0, 0.96, 0.88), true)
