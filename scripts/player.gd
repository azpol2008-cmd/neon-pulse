class_name Player
extends Node2D

signal damaged(current_hp: float, max_hp: float)
signal died
signal leveled_up(new_level: int)
signal xp_changed(xp: float, xp_needed: float, level: int)

var hp: float = 100.0
var max_hp: float = 100.0
var base_speed: float = 295.0
var speed_mult: float = 1.0
var damage_mult: float = 1.0
var crit_chance: float = 0.08
var crit_mult: float = 2.0
var regen_rate: float = 0.0
var magnet_radius: float = 115.0
var magnet_speed_bonus: float = 1.0

var xp: float = 0.0
var xp_needed: float = 24.0
var level: int = 1
var radius: float = 16.0

var velocity: Vector2 = Vector2.ZERO
var facing_angle: float = -PI * 0.5
var move_input: Vector2 = Vector2.ZERO

# Dash state
var dash_cooldown: float = 2.0
var dash_timer: float = 0.0
var dash_active_timer: float = 0.0
var dash_duration: float = 0.17
var dash_speed: float = 920.0
var dash_dir: Vector2 = Vector2.RIGHT
var _afterimage_timer: float = 0.0

# Invulnerability
var invuln_timer: float = 0.0
var hit_flash: float = 0.0
var pulse_t: float = 0.0

# Upgrade levels dictionary
var upgrades: Dictionary = {}

# Weapon timers
var pulse_timer: float = 0.0
var nova_timer: float = 0.0
var lightning_timer: float = 0.0
var missile_timer: float = 0.0
var beam_timer: float = 0.0
var orbit_angle: float = 0.0
var orbit_hit_cooldowns: Dictionary = {}

func reset() -> void:
	position = Vector2.ZERO
	velocity = Vector2.ZERO
	facing_angle = -PI * 0.5
	max_hp = 100.0
	hp = 100.0
	speed_mult = 1.0
	damage_mult = 1.0
	crit_chance = 0.08
	crit_mult = 2.0
	regen_rate = 0.0
	magnet_radius = 115.0
	magnet_speed_bonus = 1.0
	xp = 0.0
	xp_needed = 24.0
	level = 1
	dash_cooldown = 2.0
	dash_timer = 0.0
	dash_active_timer = 0.0
	invuln_timer = 0.0
	hit_flash = 0.0
	upgrades.clear()
	upgrades["pulse_blaster"] = 1
	pulse_timer = 0.25
	nova_timer = 1.2
	lightning_timer = 0.9
	missile_timer = 1.5
	beam_timer = 2.2
	orbit_angle = 0.0
	orbit_hit_cooldowns.clear()
	xp_changed.emit(xp, xp_needed, level)
	damaged.emit(hp, max_hp)
	queue_redraw()

var touch_move: Vector2 = Vector2.ZERO

func get_move_input() -> Vector2:
	if touch_move.length_squared() > 0.01:
		return touch_move.limit_length(1.0)
	var v := Vector2.ZERO
	# Physical keys automatically map ZQSD on AZERTY and WASD on QWERTY!
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	if v.length_squared() > 0.0:
		v = v.normalized()
	return v

func try_dash() -> bool:
	if dash_timer > 0.0 or dash_active_timer > 0.0:
		return false
	dash_dir = move_input if move_input.length_squared() > 0.01 else Vector2.from_angle(facing_angle)
	dash_active_timer = dash_duration
	dash_timer = dash_cooldown
	invuln_timer = maxf(invuln_timer, dash_duration + 0.09)
	_afterimage_timer = 0.0
	return true

func tick(delta: float) -> void:
	pulse_t += delta
	if regen_rate > 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + regen_rate * delta)

	if invuln_timer > 0.0:
		invuln_timer -= delta
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 6.0)
	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)

	move_input = get_move_input()

	if dash_active_timer > 0.0:
		dash_active_timer -= delta
		velocity = dash_dir * dash_speed
		_afterimage_timer -= delta
	else:
		var target_vel := move_input * base_speed * speed_mult
		var accel := 14.0 if move_input.length_squared() > 0.0 else 11.0
		velocity = velocity.lerp(target_vel, minf(1.0, accel * delta))

	position += velocity * delta

	if move_input.length_squared() > 0.01:
		facing_angle = lerp_angle(facing_angle, move_input.angle(), minf(1.0, delta * 14.0))

	# Clean up orbit hit cooldowns
	var expired: Array = []
	for eid in orbit_hit_cooldowns.keys():
		orbit_hit_cooldowns[eid] -= delta
		if orbit_hit_cooldowns[eid] <= 0.0:
			expired.append(eid)
	for eid in expired:
		orbit_hit_cooldowns.erase(eid)

	queue_redraw()

func take_damage(amount: float) -> bool:
	if invuln_timer > 0.0 or hp <= 0.0:
		return false
	hp = maxf(0.0, hp - amount)
	invuln_timer = 0.65
	hit_flash = 1.0
	damaged.emit(hp, max_hp)
	if hp <= 0.0:
		died.emit()
	return true

func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	damaged.emit(hp, max_hp)

func add_xp(amount: float) -> bool:
	xp += amount
	var did_level := false
	while xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = roundf(xp_needed * 1.24 + 12.0)
		did_level = true
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_needed, level)
	return did_level

func apply_upgrade(id: String) -> void:
	var new_lvl := int(upgrades.get(id, 0)) + 1
	upgrades[id] = new_lvl
	match id:
		"damage":
			var bonuses := [0.20, 0.20, 0.22, 0.25, 0.25, 0.35]
			damage_mult += bonuses[mini(new_lvl - 1, bonuses.size() - 1)]
		"move_speed":
			var s_bonus := 0.15 if new_lvl >= 6 else 0.12
			speed_mult += s_bonus
			dash_cooldown = maxf(0.65, dash_cooldown * (0.85 if new_lvl >= 6 else 0.88))
		"max_hp":
			var hp_add: float = [25.0, 25.0, 30.0, 30.0, 35.0, 50.0][mini(new_lvl - 1, 5)]
			var heal_add: float = 9999.0 if new_lvl >= 6 else hp_add + 5.0
			max_hp += hp_add
			heal(heal_add)
		"magnet":
			var m_add: float = [0.40, 0.40, 0.45, 0.45, 0.50, 0.60][mini(new_lvl - 1, 5)]
			magnet_radius *= (1.0 + m_add * 0.72)
			magnet_speed_bonus += 0.16
		"crit_chance":
			crit_chance += (0.15 if new_lvl >= 6 else 0.10)
			if new_lvl == 4:
				crit_mult = 2.25
			elif new_lvl >= 6:
				crit_mult = 2.5
		"regen":
			var rates := [1.5, 3.0, 4.5, 6.0, 8.0, 11.0]
			regen_rate = rates[mini(new_lvl - 1, rates.size() - 1)]

func get_orbit_blade_positions() -> Array[Vector2]:
	var lvl := int(upgrades.get("orbit_blades", 0))
	var res: Array[Vector2] = []
	if lvl <= 0:
		return res
	var counts := [2, 3, 3, 4, 4, 6]
	var radii := [78.0, 84.0, 98.0, 102.0, 108.0, 122.0]
	var count: int = counts[mini(lvl - 1, 5)]
	var rad: float = radii[mini(lvl - 1, 5)]
	for i in range(count):
		var a := orbit_angle + TAU * float(i) / float(count)
		res.append(position + Vector2.from_angle(a) * rad)
	return res

func _draw() -> void:
	# Blink during invulnerability
	if invuln_timer > 0.0 and dash_active_timer <= 0.0 and int(invuln_timer * 18.0) % 2 == 0:
		modulate.a = 0.45
	else:
		modulate.a = 1.0

	# Dash cooldown ring subtly around player
	if dash_timer > 0.0:
		var prog := 1.0 - (dash_timer / maxf(dash_cooldown, 0.01))
		draw_arc(Vector2.ZERO, 26.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 28, Color(0.2, 0.95, 1.0, 0.45), 2.2, true)
	else:
		var ready_pulse := 0.22 + 0.1 * sin(pulse_t * 6.0)
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 28, Color(0.2, 0.95, 1.0, ready_pulse), 1.6, true)

	# Orbit blades drawn in player's local space
	var blade_lvl := int(upgrades.get("orbit_blades", 0))
	if blade_lvl > 0:
		var counts := [2, 3, 3, 4, 4, 6]
		var radii := [78.0, 84.0, 98.0, 102.0, 108.0, 122.0]
		var b_size := 15.0 if blade_lvl >= 6 else 11.0
		var count: int = counts[mini(blade_lvl - 1, 5)]
		var rad: float = radii[mini(blade_lvl - 1, 5)]
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 48, Color(0.96, 0.28, 0.88, 0.12), 1.5, true)
		for i in range(count):
			var a := orbit_angle + TAU * float(i) / float(count)
			var bp := Vector2.from_angle(a) * rad
			draw_circle(bp, b_size * 1.6, Color(0.96, 0.28, 0.88, 0.20))
			var b_pts := PackedVector2Array([
				bp + Vector2.from_angle(a + PI * 0.5) * b_size * 1.35,
				bp + Vector2.from_angle(a) * b_size * 0.65,
				bp + Vector2.from_angle(a - PI * 0.5) * b_size * 1.35,
				bp - Vector2.from_angle(a) * b_size * 0.65
			])
			draw_colored_polygon(b_pts, Color(1.0, 0.52, 0.95))
			draw_polyline(PackedVector2Array([b_pts[0], b_pts[1], b_pts[2], b_pts[3], b_pts[0]]), Color(1.0, 0.95, 1.0), 1.8, true)

	# Outer neon aura
	var glow_col := Color(1.0, 0.25, 0.35, 0.28) if hit_flash > 0.2 else Color(0.12, 0.92, 1.0, 0.18)
	draw_circle(Vector2.ZERO, 24.0 + sin(pulse_t * 5.0) * 1.5, glow_col)

	# Rotate ship drawing
	draw_set_transform(Vector2.ZERO, facing_angle, Vector2.ONE)

	# Thruster flame
	var flame_len := 14.0 + sin(pulse_t * 36.0) * 4.0
	if dash_active_timer > 0.0:
		flame_len = 34.0
	elif move_input.length_squared() < 0.01:
		flame_len = 8.0 + sin(pulse_t * 14.0) * 2.0
	var flame := PackedVector2Array([
		Vector2(-10, -5),
		Vector2(-10 - flame_len, 0),
		Vector2(-10, 5)
	])
	draw_colored_polygon(flame, Color(0.95, 0.32, 0.92, 0.85))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -2.5), Vector2(-10 - flame_len * 0.6, 0), Vector2(-10, 2.5)]), Color(1.0, 0.96, 1.0))

	# Sleek neon ship hull
	var hull := PackedVector2Array([
		Vector2(19, 0),
		Vector2(-11, -13),
		Vector2(-6, 0),
		Vector2(-11, 13)
	])
	var fill_col := Color(1.0, 1.0, 1.0) if hit_flash > 0.25 else Color(0.05, 0.16, 0.28)
	var edge_col := Color(1.0, 1.0, 1.0) if hit_flash > 0.25 else Color(0.18, 0.96, 1.0)
	draw_colored_polygon(hull, fill_col)
	draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[0]]), edge_col, 2.6, true)

	# Inner core diamond
	var core := PackedVector2Array([
		Vector2(8, 0),
		Vector2(-1, -4.5),
		Vector2(-5, 0),
		Vector2(-1, 4.5)
	])
	draw_colored_polygon(core, Color(0.85, 1.0, 1.0))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
