extends Node

# =========================================================================
# 《盛夏小院》 Studio Adaptive Music, Countryside Ambience & Foley Manager
# Autoload name kept as SoundSynth for seamless compatibility across scenes.
# =========================================================================

enum AudioMode {
	ALL,      # BGM + Countryside Ambience + Foley SFX
	SFX_ONLY, # Countryside Ambience + Foley SFX (no BGM)
	MUTED     # Completely silent
}

const AUDIO_DIR := "res://assets/audio/"

var audio_mode: int = AudioMode.ALL
var muted: bool = false

# Adaptive BGM layers (seamless FluidSynth acoustic chamber loops)
var _bgm_players: Dictionary = {}
var _bgm_weights: Dictionary = {"day": 1.0, "sunset": 0.0, "night": 0.0}

# Adaptive Nature & Weather Ambience layers
var _amb_players: Dictionary = {}
var _amb_weights: Dictionary = {"day": 0.85, "night": 0.0, "rain": 0.0}

# Dynamic electric scooter hub-motor loop
var _scooter_player: AudioStreamPlayer
var _scooter_gain: float = 0.0
var _scooter_target_gain: float = 0.0
var _scooter_target_pitch: float = 0.92

# Polyphonic SFX pool (8 concurrent voices so footsteps, water & chimes never clip each other)
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _sfx_streams: Dictionary = {}

# Gentle temporary BGM ducking during celebratory fanfare
var _duck_timer: float = 0.0

func _ready() -> void:
	# 1. Load & start looping BGM tracks (all synchronized softly, volume-crossfaded)
	var bgm_files := {
		"day": "bgm_day.ogg",
		"sunset": "bgm_sunset.ogg",
		"night": "bgm_night.ogg"
	}
	for k in bgm_files.keys():
		var p := _make_loop_player(AUDIO_DIR + String(bgm_files[k]), -80.0)
		_bgm_players[k] = p

	# 2. Load & start looping Countryside Ambience tracks
	var amb_files := {
		"day": "amb_day.ogg",
		"night": "amb_night.ogg",
		"rain": "amb_rain.ogg"
	}
	for k in amb_files.keys():
		var p := _make_loop_player(AUDIO_DIR + String(amb_files[k]), -80.0)
		_amb_players[k] = p

	# 3. Load Scooter continuous electric motor loop
	_scooter_player = _make_loop_player(AUDIO_DIR + "sfx_scooter_loop.ogg", -80.0)

	# 4. Build 8-voice polyphonic SFX player pool & preload all foley/musical streams
	for _i in range(8):
		var sp := AudioStreamPlayer.new()
		sp.volume_db = -4.0
		add_child(sp)
		_sfx_pool.append(sp)

	var sfx_map := {
		"step_stone": "sfx_step_stone.ogg",
		"step_grass": "sfx_step_grass.ogg",
		"hoe": "sfx_hoe.ogg",
		"water": "sfx_water.ogg",
		"harvest": "sfx_harvest.ogg",
		"coin": "sfx_coin.ogg",
		"quest_done": "sfx_quest_done.ogg",
		"cat_meow": "sfx_cat_meow.ogg",
		"rooster": "sfx_rooster.ogg",
		"duck": "sfx_duck.ogg",
		"scooter_horn": "sfx_scooter_horn.ogg",
		"oar_splash": "sfx_oar_splash.ogg",
		"fish_bite": "sfx_fish_bite.ogg",
		"wok_sizzle": "sfx_wok_sizzle.ogg",
		"ui_tap": "sfx_ui_tap.ogg"
	}
	for key in sfx_map.keys():
		var st := _load_stream(AUDIO_DIR + String(sfx_map[key]), false)
		if st:
			_sfx_streams[key] = st

	# Snap initial day/sunset/night weights right away so first frame starts warmly!
	_update_mix(10.0)

func _load_stream(path: String, enable_loop: bool) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var res := load(path)
	if res is AudioStreamOggVorbis:
		var ogg := (res as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = enable_loop
		return ogg
	return res as AudioStream

func _make_loop_player(path: String, init_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var st := _load_stream(path, true)
	p.stream = st
	p.volume_db = init_db
	add_child(p)
	if st:
		p.play()
	return p

var _mix_acc: float = 0.0

func _process(delta: float) -> void:
	if _duck_timer > 0.0:
		_duck_timer = maxf(0.0, _duck_timer - delta)
	_mix_acc += delta
	if _mix_acc >= 0.12:
		var dt := _mix_acc
		_mix_acc = 0.0
		_update_mix(dt)

func _update_mix(delta: float) -> void:
	var h: float = GameState.time_hours if is_instance_valid(GameState) else 14.0
	var is_rain: bool = (GameState.weather == "rain" and GameState.season_idx != 3) if is_instance_valid(GameState) else false
	var is_winter: bool = (GameState.season_idx == 3) if is_instance_valid(GameState) else false

	# Determine target BGM layer by 24h countryside clock
	var tgt_day := 0.0
	var tgt_sunset := 0.0
	var tgt_night := 0.0
	if h >= 6.8 and h < 16.8:
		tgt_day = 1.0
	elif (h >= 16.8 and h < 19.6) or (h >= 5.3 and h < 6.8):
		tgt_sunset = 1.0
	else:
		tgt_night = 1.0

	var bgm_enabled := (not muted) and (audio_mode == AudioMode.ALL)
	var amb_enabled := (not muted) and (audio_mode != AudioMode.MUTED)
	var duck_mult := 0.72 if _duck_timer > 0.0 else 1.0
	var rate := clampf(delta * 1.15, 0.0, 1.0)

	# Smoothly crossfade BGM layers (warm cinematic balance: ~ -6.5 dB peak layer)
	var bgm_targets := {
		"day": tgt_day if bgm_enabled else 0.0,
		"sunset": tgt_sunset if bgm_enabled else 0.0,
		"night": tgt_night if bgm_enabled else 0.0
	}
	for k in _bgm_players.keys():
		var w := lerpf(float(_bgm_weights[k]), float(bgm_targets[k]), rate)
		_bgm_weights[k] = w
		var p: AudioStreamPlayer = _bgm_players[k]
		if p.stream:
			var eff := w * 0.70 * duck_mult
			if eff <= 0.0008:
				p.volume_db = -80.0
				if p.playing:
					p.stream_paused = true
			else:
				if p.stream_paused:
					p.stream_paused = false
				elif not p.playing:
					p.play()
				p.volume_db = linear_to_db(eff)

	# Smoothly crossfade Nature & Weather Ambience layers
	var is_day_amb := (h >= 6.0 and h < 18.8)
	var day_amb_tgt := (0.30 if is_winter else (0.34 if is_rain else 0.72)) if is_day_amb else 0.0
	var night_amb_tgt := (0.26 if is_winter else (0.32 if is_rain else 0.68)) if not is_day_amb else 0.0
	var rain_amb_tgt := 0.84 if is_rain else 0.0
	var amb_targets := {
		"day": day_amb_tgt if amb_enabled else 0.0,
		"night": night_amb_tgt if amb_enabled else 0.0,
		"rain": rain_amb_tgt if amb_enabled else 0.0
	}
	for k in _amb_players.keys():
		var w := lerpf(float(_amb_weights[k]), float(amb_targets[k]), rate)
		_amb_weights[k] = w
		var p: AudioStreamPlayer = _amb_players[k]
		if p.stream:
			var eff := w * 0.56
			if eff <= 0.0008:
				p.volume_db = -80.0
				if p.playing:
					p.stream_paused = true
			else:
				if p.stream_paused:
					p.stream_paused = false
				elif not p.playing:
					p.play()
				p.volume_db = linear_to_db(eff)

	# Smoothly modulate Electric Scooter hub-motor loop
	if _scooter_player and _scooter_player.stream:
		var sc_tgt := _scooter_target_gain if amb_enabled else 0.0
		_scooter_gain = lerpf(_scooter_gain, sc_tgt, clampf(delta * 5.5, 0.0, 1.0))
		if _scooter_gain <= 0.002:
			_scooter_player.volume_db = -80.0
			if _scooter_player.playing:
				_scooter_player.stream_paused = true
		else:
			if _scooter_player.stream_paused:
				_scooter_player.stream_paused = false
			elif not _scooter_player.playing:
				_scooter_player.play()
			_scooter_player.volume_db = linear_to_db(_scooter_gain * 0.34)
			_scooter_player.pitch_scale = lerpf(_scooter_player.pitch_scale, _scooter_target_pitch, clampf(delta * 6.0, 0.0, 1.0))

# =========================================================================
# PUBLIC CONTROLS & AUDIO MODE TOGGLE
# =========================================================================

func cycle_audio_mode() -> String:
	audio_mode = (audio_mode + 1) % 3
	muted = (audio_mode == AudioMode.MUTED)
	if not muted:
		play_ui_tap()
	if audio_mode == AudioMode.ALL:
		return "音乐与音效已全部开启（昼夜自动切换配乐与虫鸣雨声）"
	elif audio_mode == AudioMode.SFX_ONLY:
		return "已切换为「纯自然音效」模式（仅保留夏蝉、虫鸣、雨声与交互音效）"
	else:
		return "已静音，再次点击即可恢复配乐与音效"

func get_mode_label() -> String:
	if muted or audio_mode == AudioMode.MUTED:
		return "♪ 静音"
	elif audio_mode == AudioMode.SFX_ONLY:
		return "♪ 仅效"
	return "♪ 音乐"

func set_scooter_engine(active: bool, speed_ratio: float = 0.0) -> void:
	if not active:
		_scooter_target_gain = 0.0
		_scooter_target_pitch = 0.88
		return
	var s := clampf(speed_ratio, 0.0, 1.0)
	_scooter_target_gain = lerpf(0.18, 0.92, s)
	_scooter_target_pitch = lerpf(0.86, 1.36, s)

# =========================================================================
# POLYPHONIC FOLEY & MUSICAL SFX TRIGGERS
# =========================================================================

func _play_sfx(key: String, vol_db: float = -4.0, pitch_min: float = 0.96, pitch_max: float = 1.04) -> void:
	if muted or audio_mode == AudioMode.MUTED:
		return
	if not _sfx_streams.has(key):
		return
	var chosen: AudioStreamPlayer = null
	for sp in _sfx_pool:
		if not sp.playing:
			chosen = sp
			break
	if chosen == null:
		chosen = _sfx_pool[_sfx_idx % _sfx_pool.size()]
		_sfx_idx += 1
	chosen.stream = _sfx_streams[key]
	chosen.volume_db = vol_db
	chosen.pitch_scale = randf_range(pitch_min, pitch_max)
	chosen.play()

func play_step(on_stone: bool) -> void:
	if on_stone:
		_play_sfx("step_stone", -12.5, 0.92, 1.10)
	else:
		_play_sfx("step_grass", -13.5, 0.90, 1.12)

func play_ui_tap() -> void:
	_play_sfx("ui_tap", -10.5, 0.97, 1.05)

func play_chime() -> void:
	_play_sfx("harvest", -4.5, 0.98, 1.03)

func play_harvest() -> void:
	_play_sfx("harvest", -3.8, 0.98, 1.04)

func play_coin() -> void:
	_play_sfx("coin", -4.5, 0.97, 1.05)

func play_quest_done() -> void:
	_duck_timer = 2.4
	_play_sfx("quest_done", -2.5, 1.0, 1.0)

func play_hoe() -> void:
	_play_sfx("hoe", -4.5, 0.92, 1.08)

func play_water() -> void:
	_play_sfx("water", -5.0, 0.94, 1.07)

func play_cat_meow() -> void:
	_play_sfx("cat_meow", -3.5, 0.95, 1.08)

func play_rooster() -> void:
	_play_sfx("rooster", -4.5, 0.95, 1.06)

func play_duck() -> void:
	_play_sfx("duck", -4.5, 0.94, 1.07)

func play_splash() -> void:
	_play_sfx("oar_splash", -5.5, 0.92, 1.08)

func play_fish_bite() -> void:
	_play_sfx("fish_bite", -3.2, 0.96, 1.06)

func play_sizzle() -> void:
	_play_sfx("wok_sizzle", -4.2, 0.94, 1.06)

func play_scooter_horn() -> void:
	_play_sfx("scooter_horn", -4.8, 0.99, 1.02)
