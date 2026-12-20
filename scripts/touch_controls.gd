class_name TouchControls
extends Node2D

signal dash_pressed
signal pause_pressed

var active: bool = false
var move_vector: Vector2 = Vector2.ZERO
var dash_ready: bool = true
var dash_cooldown_ratio: float = 0.0
var dash_remaining_sec: float = 0.0

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_knob: Vector2 = Vector2.ZERO
var _joy_radius: float = 72.0
var _joy_knob_radius: float = 29.0
var _joy_deadzone: float = 8.0

var _dash_touch_id: int = -1
var _dash_radius: float = 58.0
var _dash_flash: float = 0.0
var _last_vp_size: Vector2 = Vector2.ZERO

func _get_vp_size() -> Vector2:
	var vp := get_viewport_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		vp = Vector2(1280.0, 720.0)
	return vp

func _get_home_joy_pos(vp: Vector2) -> Vector2:
	return Vector2(146.0, vp.y - 142.0)

func _get_dash_pos(vp: Vector2) -> Vector2:
	return Vector2(vp.x - 138.0, vp.y - 142.0)

func _get_pause_rect(vp: Vector2) -> Rect2:
	return Rect2(vp.x - 72.0, 22.0, 50.0, 50.0)

func set_active(p_active: bool) -> void:
	if active == p_active:
		return
	active = p_active
	visible = p_active
	if not active:
		reset()
	else:
		queue_redraw()

func reset() -> void:
	_joy_touch_id = -1
	_dash_touch_id = -1
	move_vector = Vector2.ZERO
	_dash_flash = 0.0
	queue_redraw()

func update_state(delta: float, p_dash_ready: bool, p_ratio: float, p_remaining: float) -> void:
	if not active:
		return
	var vp := _get_vp_size()
	var needs_redraw := (vp != _last_vp_size)
	_last_vp_size = vp
	if _dash_flash > 0.0:
		_dash_flash = maxf(0.0, _dash_flash - delta * 5.0)
		needs_redraw = true
	if dash_ready != p_dash_ready or absf(dash_cooldown_ratio - p_ratio) > 0.01:
		dash_ready = p_dash_ready
		dash_cooldown_ratio = clampf(p_ratio, 0.0, 1.0)
		dash_remaining_sec = maxf(0.0, p_remaining)
		needs_redraw = true
	if needs_redraw:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not active:
		return
	var vp := _get_vp_size()
	var pause_hit := _get_pause_rect(vp).grow(12.0)
	var dash_center := _get_dash_pos(vp)
	var home_joy := _get_home_joy_pos(vp)

	if event is InputEventScreenTouch:
		var ev: InputEventScreenTouch = event
		var pos: Vector2 = ev.position
		if ev.pressed:
			# 1. Pause button (top-right)
			if pause_hit.has_point(pos):
				pause_pressed.emit()
				get_viewport().set_input_as_handled()
				return

			# 2. Dash button (bottom-right)
			if pos.distance_to(dash_center) <= _dash_radius + 28.0 and _dash_touch_id == -1:
				_dash_touch_id = ev.index
				_dash_flash = 1.0
				dash_pressed.emit()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return

			# 3. Left 65% of screen -> virtual joystick (fixed home if touched near pad, floating otherwise)
			if pos.x <= vp.x * 0.65 and _joy_touch_id == -1:
				_joy_touch_id = ev.index
				if pos.distance_to(home_joy) <= _joy_radius * 1.35:
					_joy_origin = home_joy
					_update_joystick_from_pos(pos)
				else:
					_joy_origin = pos
					_joy_knob = pos
					move_vector = Vector2.ZERO
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
		else:
			if ev.index == _joy_touch_id:
				_joy_touch_id = -1
				move_vector = Vector2.ZERO
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if ev.index == _dash_touch_id:
				_dash_touch_id = -1
				queue_redraw()
				get_viewport().set_input_as_handled()
				return

	elif event is InputEventScreenDrag:
		var ev: InputEventScreenDrag = event
		if _joy_touch_id == -1 and ev.index != _dash_touch_id and ev.position.x <= vp.x * 0.65:
			_joy_touch_id = ev.index
			_joy_origin = ev.position
			_joy_knob = ev.position
		if ev.index == _joy_touch_id:
			_update_joystick_from_pos(ev.position)
			queue_redraw()
			get_viewport().set_input_as_handled()
			return

func _update_joystick_from_pos(pos: Vector2) -> void:
	var diff := pos - _joy_origin
	var dist := diff.length()
	# Dynamic follow: if thumb drags beyond outer ring, pull joystick base along so reversing is instant!
	if dist > _joy_radius:
		var dir := diff / dist
		_joy_origin = pos - dir * _joy_radius
		_joy_knob = pos
		move_vector = dir
	elif dist > _joy_deadzone:
		_joy_knob = pos
		var strength := clampf((dist - _joy_deadzone) / (_joy_radius - _joy_deadzone), 0.0, 1.0)
		move_vector = (diff / dist) * strength
	else:
		_joy_knob = pos
		move_vector = Vector2.ZERO

func _draw() -> void:
	if not active:
		return

	var vp := _get_vp_size()
	var font := ThemeDB.fallback_font
	var joy_base := _get_home_joy_pos(vp) if _joy_touch_id == -1 else _joy_origin
	var joy_knob := joy_base if _joy_touch_id == -1 else _joy_knob
	var is_held := (_joy_touch_id != -1)

	# --- 1. VIRTUAL JOYSTICK (always clearly visible, brightens when held) ---
	var outer_fill := Color(0.03, 0.09, 0.20, 0.62 if is_held else 0.48)
	var outer_ring := Color(0.18, 0.94, 1.0, 0.95 if is_held else 0.72)
	draw_circle(joy_base, _joy_radius + 6.0, Color(0.12, 0.85, 1.0, 0.14 if is_held else 0.08))
	draw_circle(joy_base, _joy_radius, outer_fill)
	draw_arc(joy_base, _joy_radius, 0.0, TAU, 44, outer_ring, 3.2)
	draw_arc(joy_base, _joy_radius * 0.62, 0.0, TAU, 32, Color(0.18, 0.92, 1.0, 0.20), 1.5)

	# 4 directional chevron ticks inside the pad
	for i in range(4):
		var a := float(i) * PI * 0.5
		var dir := Vector2.from_angle(a)
		var perp := Vector2(-dir.y, dir.x)
		var tip := joy_base + dir * (_joy_radius - 11.0)
		var p1 := tip - dir * 8.0 + perp * 6.0
		var p2 := tip - dir * 8.0 - perp * 6.0
		var chev_col := Color(0.55, 0.96, 1.0, 0.75 if is_held else 0.55)
		draw_colored_polygon(PackedVector2Array([tip, p1, p2]), chev_col)

	# Connection stem when dragged
	if is_held and joy_base.distance_squared_to(joy_knob) > 4.0:
		draw_line(joy_base, joy_knob, Color(0.22, 0.96, 1.0, 0.55), 5.0)

	# Thumb stick knob
	draw_circle(joy_knob, _joy_knob_radius + 5.0, Color(0.20, 0.96, 1.0, 0.28))
	draw_circle(joy_knob, _joy_knob_radius, Color(0.16, 0.86, 1.0, 0.88 if is_held else 0.72))
	draw_arc(joy_knob, _joy_knob_radius, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.95), 2.4)
	draw_circle(joy_knob, 8.0, Color(0.92, 1.0, 1.0, 0.95))

	# --- 2. DASH BUTTON (bottom-right) ---
	var dash_center := _get_dash_pos(vp)
	var pressed_now := (_dash_touch_id != -1) or (_dash_flash > 0.2)
	var d_accent := Color(0.22, 0.98, 1.0) if dash_ready else Color(0.52, 0.62, 0.78)
	var d_bg := Color(0.12, 0.36, 0.52, 0.85) if pressed_now else Color(0.04, 0.12, 0.24, 0.68)

	draw_circle(dash_center, _dash_radius + 7.0, Color(d_accent.r, d_accent.g, d_accent.b, 0.18 if dash_ready else 0.06))
	draw_circle(dash_center, _dash_radius, d_bg)

	if dash_ready:
		draw_arc(dash_center, _dash_radius, 0.0, TAU, 40, d_accent, 3.6)
		draw_arc(dash_center, _dash_radius - 7.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.35), 1.6)
	else:
		draw_arc(dash_center, _dash_radius, 0.0, TAU, 40, Color(0.24, 0.32, 0.48, 0.55), 3.0)
		var prog := clampf(1.0 - dash_cooldown_ratio, 0.02, 1.0)
		draw_arc(dash_center, _dash_radius, -PI * 0.5, -PI * 0.5 + TAU * prog, 40, Color(0.22, 0.96, 1.0, 0.95), 4.0)

	var d_txt := "DASH" if dash_ready else "%.1fs" % dash_remaining_sec
	var d_fsize := 18 if dash_ready else 16
	var ts := font.get_string_size(d_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, d_fsize)
	draw_string(font, dash_center + Vector2(-ts.x * 0.5, 6.0), d_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, d_fsize, Color.WHITE if dash_ready else d_accent)

	# --- 3. PAUSE BUTTON (top-right) ---
	var pr := _get_pause_rect(vp)
	draw_rect(pr, Color(0.04, 0.09, 0.20, 0.78), true)
	draw_rect(pr, Color(0.22, 0.94, 1.0, 0.85), false, 2.4)
	var cx := pr.position.x + pr.size.x * 0.5
	var cy := pr.position.y + pr.size.y * 0.5
	draw_rect(Rect2(cx - 8.5, cy - 11.0, 5.5, 22.0), Color(0.94, 0.99, 1.0))
	draw_rect(Rect2(cx + 3.0, cy - 11.0, 5.5, 22.0), Color(0.94, 0.99, 1.0))
