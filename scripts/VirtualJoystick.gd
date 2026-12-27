class_name TouchThumbstick
extends Control

signal joystick_changed(vec: Vector2)

var output: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _base_center: Vector2 = Vector2(100.0, 100.0)
var _knob_offset: Vector2 = Vector2.ZERO
const MAX_RADIUS := 68.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(210.0, 210.0)
	_base_center = Vector2(105.0, 105.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed and _touch_index == -1:
			_touch_index = ev.index
			_update_knob(ev.position)
			accept_event()
		elif not ev.pressed and ev.index == _touch_index:
			_reset_stick()
			accept_event()
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == _touch_index:
			_update_knob(ev.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_touch_index = 99
				_update_knob(mb.position)
			else:
				_reset_stick()
			accept_event()
	elif event is InputEventMouseMotion and _touch_index == 99:
		_update_knob((event as InputEventMouseMotion).position)
		accept_event()

func _update_knob(local_pos: Vector2) -> void:
	var diff := local_pos - _base_center
	if diff.length() > MAX_RADIUS:
		diff = diff.normalized() * MAX_RADIUS
	_knob_offset = diff
	output = diff / MAX_RADIUS
	joystick_changed.emit(output)
	queue_redraw()

func _reset_stick() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	joystick_changed.emit(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	_base_center = size * 0.5
	# Warm cream pastoral joystick ring
	draw_circle(_base_center, MAX_RADIUS + 8.0, Color(0.18, 0.14, 0.09, 0.28))
	draw_arc(_base_center, MAX_RADIUS + 6.0, 0.0, TAU, 48, Color(1.0, 0.97, 0.88, 0.65), 3.0, true)
	# Inner thumb nub
	var knob_pos := _base_center + _knob_offset
	draw_circle(knob_pos, 29.0, Color(1.0, 0.97, 0.88, 0.86))
	draw_arc(knob_pos, 29.0, 0.0, TAU, 32, Color(0.32, 0.58, 0.36, 0.92), 3.0, true)
