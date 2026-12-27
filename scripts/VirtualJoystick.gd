class_name TouchThumbstick
extends Control

# Silky Floating Dynamic Thumbstick Display (driven by HUD3D's unified multi-touch router
# so touch and emulated-mouse NEVER conflict on iPhone/iPad!)

const MAX_RADIUS := 66.0

var active: bool = false
var center_pos: Vector2 = Vector2(124.0, 560.0)
var idle_pos: Vector2 = Vector2(124.0, 560.0)
var knob_offset: Vector2 = Vector2.ZERO
var _vis_alpha: float = 0.42

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func set_idle_anchor(pos: Vector2) -> void:
	idle_pos = pos
	if not active:
		center_pos = idle_pos
		queue_redraw()

func begin_floating(start_screen_pos: Vector2) -> void:
	active = true
	center_pos = start_screen_pos
	knob_offset = Vector2.ZERO
	queue_redraw()

func update_drag(cur_screen_pos: Vector2) -> Vector2:
	var diff := cur_screen_pos - center_pos
	var dist := diff.length()
	if dist > MAX_RADIUS:
		# Softly let the floating base follow thumb if dragged far, like Genshin / Animal Crossing!
		var pull := (dist - MAX_RADIUS) * 0.25
		center_pos += diff.normalized() * pull
		diff = diff.normalized() * MAX_RADIUS
		dist = MAX_RADIUS
	knob_offset = diff
	queue_redraw()
	var norm := dist / MAX_RADIUS
	if norm < 0.08:
		return Vector2.ZERO
	# Smooth response curve for gentle strolling vs full running
	var strength := clampf((norm - 0.08) / 0.92, 0.0, 1.0)
	strength = lerpf(strength * strength, strength, 0.55)
	return diff.normalized() * strength

func end_floating() -> void:
	active = false
	knob_offset = Vector2.ZERO
	center_pos = idle_pos
	queue_redraw()

func _process(delta: float) -> void:
	var tgt := 0.96 if active else 0.36
	if absf(_vis_alpha - tgt) > 0.01:
		_vis_alpha = lerpf(_vis_alpha, tgt, clampf(delta * 10.0, 0.0, 1.0))
		queue_redraw()

func _draw() -> void:
	var c := center_pos if active else idle_pos
	var a := _vis_alpha
	# Soft translucent frosted parchment ring
	draw_circle(c, MAX_RADIUS + 4.0, Color(0.16, 0.14, 0.10, 0.22 * a))
	draw_arc(c, MAX_RADIUS + 2.0, 0.0, TAU, 48, Color(1.0, 0.98, 0.90, 0.78 * a), 2.5, true)
	# Direction subtle inner cross dots when idle
	if not active:
		for d in [Vector2(0, -34), Vector2(0, 34), Vector2(-34, 0), Vector2(34, 0)]:
			draw_circle(c + d, 3.0, Color(1.0, 0.98, 0.90, 0.55 * a))
	# Thumb nub
	var knob := c + knob_offset
	draw_circle(knob, 27.0, Color(1.0, 0.98, 0.92, 0.92 * a))
	draw_arc(knob, 27.0, 0.0, TAU, 36, Color(0.24, 0.58, 0.36, 0.95 * a), 3.0, true)
