class_name TouchControls
extends Control

signal dash_pressed
signal pause_pressed

var move_vector: Vector2 = Vector2.ZERO
var dash_cooldown_ratio: float = 0.0 # 0 = ready, 1 = cooling down
var dash_ready: bool = true

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_current: Vector2 = Vector2.ZERO
var _joy_radius: float = 68.0
var _joy_deadzone: float = 10.0

var _dash_touch_id: int = -1
var _dash_center: Vector2 = Vector2.ZERO
var _dash_radius: float = 52.0

var _pause_rect: Rect2 = Rect2()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_layout()

func _update_layout() -> void:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		s = get_viewport_rect().size
	_dash_center = Vector2(s.x - 108.0, s.y - 122.0)
	_pause_rect = Rect2(s.x - 68.0, 74.0, 48.0, 48.0)
	queue_redraw()

func reset() -> void:
	_joy_touch_id = -1
	_dash_touch_id = -1
	move_vector = Vector2.ZERO
	queue_redraw()

func set_dash_state(ready: bool, cooldown_ratio: float) -> void:
	if dash_ready != ready or absf(dash_cooldown_ratio - cooldown_ratio) > 0.01:
		dash_ready = ready
		dash_cooldown_ratio = clampf(cooldown_ratio, 0.0, 1.0)
		queue_redraw()

func handle_input(event: InputEvent) -> bool:
	if not visible:
		return false
	if event is InputEventScreenTouch:
		var ev: InputEventScreenTouch = event
		var pos: Vector2 = ev.position
		if ev.pressed:
			# Check pause button first
			if _pause_rect.has_point(pos):
				pause_pressed.emit()
				return true
			# Check dash button
			if pos.distance_to(_dash_center) <= _dash_radius + 26.0 and _dash_touch_id == -1:
				_dash_touch_id = ev.index
				dash_pressed.emit()
				queue_redraw()
				return true
			# Left 62% of screen activates floating joystick
			if pos.x <= size.x * 0.62 and _joy_touch_id == -1:
				_joy_touch_id = ev.index
				_joy_origin = pos
				_joy_current = pos
				move_vector = Vector2.ZERO
				queue_redraw()
				return true
		else:
			if ev.index == _joy_touch_id:
				_joy_touch_id = -1
				move_vector = Vector2.ZERO
				queue_redraw()
				return true
			if ev.index == _dash_touch_id:
				_dash_touch_id = -1
				queue_redraw()
				return true
	elif event is InputEventScreenDrag:
		var ev: InputEventScreenDrag = event
		if ev.index == _joy_touch_id:
			var delta := ev.position - _joy_origin
			var dist := delta.length()
			if dist > _joy_radius:
				delta = delta / dist * _joy_radius
			_joy_current = _joy_origin + delta
			if dist > _joy_deadzone:
				move_vector = delta / _joy_radius
			else:
				move_vector = Vector2.ZERO
			queue_redraw()
			return true
	return false

func _draw() -> void:
	if not visible:
		return

	var font := ThemeDB.fallback_font

	# Subtle idle hint on bottom-left when joystick isn't held
	if _joy_touch_id == -1:
		var idle_pos := Vector2(118.0, size.y - 122.0)
		draw_arc(idle_pos, 46.0, 0.0, TAU, 36, Color(0.2, 0.92, 1.0, 0.16), 2.0, true)
		draw_circle(idle_pos, 14.0, Color(0.2, 0.92, 1.0, 0.10))
	else:
		# Active floating joystick
		draw_circle(_joy_origin, _joy_radius, Color(0.05, 0.12, 0.24, 0.36))
		draw_arc(_joy_origin, _joy_radius, 0.0, TAU, 40, Color(0.22, 0.95, 1.0, 0.65), 2.8, true)
		draw_circle(_joy_current, 26.0, Color(0.22, 0.95, 1.0, 0.48))
		draw_arc(_joy_current, 26.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.85), 2.0, true)

	# DASH button on bottom-right
	var d_col := Color(0.22, 0.96, 1.0) if dash_ready else Color(0.45, 0.55, 0.72)
	var d_fill := Color(0.05, 0.16, 0.28, 0.62 if _dash_touch_id == -1 else 0.9)
	draw_circle(_dash_center, _dash_radius, d_fill)
	if dash_ready:
		draw_arc(_dash_center, _dash_radius, 0.0, TAU, 40, Color(d_col.r, d_col.g, d_col.b, 0.85), 3.0, true)
	else:
		draw_arc(_dash_center, _dash_radius, 0.0, TAU, 40, Color(0.25, 0.32, 0.46, 0.45), 2.4, true)
		var prog := 1.0 - dash_cooldown_ratio
		draw_arc(_dash_center, _dash_radius, -PI * 0.5, -PI * 0.5 + TAU * prog, 40, Color(0.22, 0.96, 1.0, 0.9), 3.4, true)

	var label := "DASH"
	var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
	draw_string(font, _dash_center + Vector2(-ts.x * 0.5, 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, d_col)

	# Compact pause icon button (top-right below score)
	draw_rect(_pause_rect, Color(0.05, 0.09, 0.2, 0.62), true)
	draw_rect(_pause_rect, Color(0.24, 0.9, 1.0, 0.6), false, 2.0)
	var cx := _pause_rect.position.x + _pause_rect.size.x * 0.5
	var cy := _pause_rect.position.y + _pause_rect.size.y * 0.5
	draw_rect(Rect2(cx - 8.0, cy - 10.0, 5.5, 20.0), Color(0.88, 0.96, 1.0))
	draw_rect(Rect2(cx + 2.5, cy - 10.0, 5.5, 20.0), Color(0.88, 0.96, 1.0))
