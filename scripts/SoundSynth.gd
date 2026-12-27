extends Node

# Pure procedural native AudioStreamGenerator SFX & cozy chimes (zero external files)
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _sample_rate: float = 22050.0
var _active_notes: Array[Dictionary] = []
var muted: bool = false

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _sample_rate
	gen.buffer_length = 0.12
	_player.stream = gen
	_player.volume_db = -8.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
	if muted or _playback == null:
		return
	var frames_avail := _playback.get_frames_available()
	if frames_avail <= 0:
		return
	var to_fill := mini(frames_avail, 512)
	for _i in range(to_fill):
		var sample := 0.0
		for j in range(_active_notes.size() - 1, -1, -1):
			var n: Dictionary = _active_notes[j]
			var t: float = n["t"]
			var dur: float = n["dur"]
			if t >= dur:
				_active_notes.remove_at(j)
				continue
			var env := exp(-t * float(n["decay"]))
			var freq: float = lerpf(float(n["f0"]), float(n["f1"]), clampf(t / dur, 0.0, 1.0))
			var wave := 0.0
			if String(n["wave"]) == "noise":
				wave = randf_range(-1.0, 1.0) * 0.45
			else:
				wave = sin(float(n["phase"])) * 0.65 + sin(float(n["phase"]) * 2.0) * 0.22
				n["phase"] = float(n["phase"]) + TAU * freq / _sample_rate
			sample += wave * env * float(n["amp"])
			n["t"] = t + 1.0 / _sample_rate
		sample = clampf(sample, -0.85, 0.85)
		_playback.push_frame(Vector2(sample, sample))

func _push_note(f0: float, f1: float, dur: float, amp: float = 0.28, decay: float = 7.0, wave: String = "sine") -> void:
	if muted:
		return
	_active_notes.append({
		"f0": f0,
		"f1": f1,
		"dur": dur,
		"amp": amp,
		"decay": decay,
		"wave": wave,
		"t": 0.0,
		"phase": 0.0
	})

func play_chime() -> void:
	_push_note(523.25, 523.25, 0.35, 0.24, 6.0)
	get_tree().create_timer(0.08).timeout.connect(func(): _push_note(659.25, 659.25, 0.38, 0.22, 6.0))
	get_tree().create_timer(0.16).timeout.connect(func(): _push_note(783.99, 783.99, 0.45, 0.20, 5.5))

func play_hoe() -> void:
	_push_note(170.0, 72.0, 0.14, 0.35, 16.0)
	_push_note(240.0, 120.0, 0.09, 0.16, 18.0, "noise")

func play_water() -> void:
	_push_note(420.0, 760.0, 0.16, 0.22, 11.0)
	_push_note(580.0, 920.0, 0.18, 0.15, 10.0, "noise")

func play_cat_meow() -> void:
	_push_note(540.0, 790.0, 0.16, 0.24, 5.0)
	get_tree().create_timer(0.13).timeout.connect(func(): _push_note(760.0, 510.0, 0.22, 0.20, 6.5))

func play_splash() -> void:
	_push_note(280.0, 110.0, 0.22, 0.28, 9.0, "noise")
	_push_note(360.0, 520.0, 0.18, 0.18, 8.0)

func play_sizzle() -> void:
	_push_note(900.0, 1200.0, 0.16, 0.22, 10.0, "noise")
	_push_note(660.0, 880.0, 0.18, 0.18, 9.0)

func play_scooter_horn() -> void:
	_push_note(620.0, 640.0, 0.14, 0.24, 5.0)
	get_tree().create_timer(0.16).timeout.connect(func(): _push_note(620.0, 640.0, 0.16, 0.24, 5.0))
