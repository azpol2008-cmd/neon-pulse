class_name Enemy
extends Node2D

var kind: String = "chaser"
var hp: float = 20.0
var max_hp: float = 20.0
var speed: float = 95.0
var damage: float = 10.0
var radius: float = 14.0
var xp_value: float = 5.0
var score_value: int = 100
var color: Color = Color(1.0, 0.24, 0.62)

var velocity: Vector2 = Vector2.ZERO
var knockback: Vector2 = Vector2.ZERO
var hit_flash: float = 0.0
var anim_t: float = 0.0
var is_boss: bool = false
var boss_name: String = ""

# Special AI state (dasher / boss)
var ai_timer: float = 0.0
var ai_state: int = 0 # 0: chase, 1: charge/telegraph, 2: dash
var dash_dir: Vector2 = Vector2.RIGHT
var boss_shoot_timer: float = 2.0
var boss_pattern: int = 0

func setup(p_kind: String, time_scale: float, p_pos: Vector2) -> void:
	kind = p_kind
	position = p_pos
	anim_t = randf() * TAU
	match kind:
		"swarmer":
			max_hp = 12.0 * time_scale
			speed = 138.0 + minf(time_scale * 6.0, 55.0)
			damage = 7.0
			radius = 10.0
			xp_value = 3.0
			score_value = 60
			color = Color(1.0, 0.42, 0.28)
		"tank":
			max_hp = 68.0 * time_scale
			speed = 64.0 + minf(time_scale * 3.0, 28.0)
			damage = 16.0
			radius = 22.0
			xp_value = 14.0
			score_value = 260
			color = Color(1.0, 0.68, 0.12)
		"dasher":
			max_hp = 34.0 * time_scale
			speed = 112.0 + minf(time_scale * 5.0, 42.0)
			damage = 13.0
			radius = 13.0
			xp_value = 9.0
			score_value = 180
			color = Color(0.76, 0.26, 1.0)
			ai_timer = randf_range(1.6, 3.0)
		"boss":
			is_boss = true
			max_hp = 680.0 * time_scale
			speed = 76.0
			damage = 24.0
			radius = 38.0
			xp_value = 120.0
			score_value = 2500
			color = Color(1.0, 0.16, 0.36)
			boss_shoot_timer = 2.2
		_: # chaser
			max_hp = 24.0 * time_scale
			speed = 98.0 + minf(time_scale * 4.5, 45.0)
			damage = 10.0
			radius = 14.0
			xp_value = 5.0
			score_value = 100
			color = Color(1.0, 0.22, 0.62)
	hp = max_hp
	queue_redraw()

func apply_hit(amount: float, kb_dir: Vector2, kb_force: float) -> bool:
	hp -= amount
	hit_flash = 1.0
	var kb_resist := 0.12 if is_boss else (0.35 if kind == "tank" else 1.0)
	knockback += kb_dir * kb_force * kb_resist
	return hp <= 0.0

func tick(delta: float, player_pos: Vector2, separation: Vector2) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	anim_t += delta
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 8.0)
	knockback = knockback.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))

	var to_player := player_pos - position
	var dist := to_player.length()
	var dir := to_player / maxf(dist, 0.001)

	if kind == "dasher":
		ai_timer -= delta
		match ai_state:
			0: # chase
				velocity = dir * speed + separation
				if ai_timer <= 0.0 and dist < 440.0:
					ai_state = 1
					ai_timer = 0.55
					dash_dir = dir
			1: # telegraph charge
				velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 12.0))
				dash_dir = dash_dir.lerp(dir, minf(1.0, delta * 2.5)).normalized()
				if ai_timer <= 0.0:
					ai_state = 2
					ai_timer = 0.38
			2: # dash
				velocity = dash_dir * (speed * 3.8)
				if ai_timer <= 0.0:
					ai_state = 0
					ai_timer = randf_range(2.2, 3.6)
	elif is_boss:
		velocity = dir * speed + separation * 0.3
		boss_shoot_timer -= delta
		if boss_shoot_timer <= 0.0:
			boss_shoot_timer = 2.6 if hp > max_hp * 0.5 else 1.85
			boss_pattern = (boss_pattern + 1) % 2
			events.append({"type": "boss_volley", "pattern": boss_pattern, "dir": dir})
	else:
		velocity = dir * speed + separation

	position += (velocity + knockback) * delta
	queue_redraw()
	return events

func _draw() -> void:
	var c := Color.WHITE if hit_flash > 0.25 else color
	var fill := Color(1.0, 1.0, 1.0, 0.92) if hit_flash > 0.25 else Color(c.r * 0.22, c.g * 0.22, c.b * 0.28, 0.94)

	# Telegraph line for dasher
	if kind == "dasher" and ai_state == 1 and dash_dir.length_squared() > 0.01:
		draw_line(Vector2.ZERO, dash_dir * 165.0, Color(1.0, 0.4, 1.0, 0.5 + 0.3 * sin(anim_t * 32.0)), 2.5)

	# Subtle glow halo
	draw_circle(Vector2.ZERO, radius * (1.42 if is_boss else 1.32), Color(c.r, c.g, c.b, 0.16 if not is_boss else 0.24))

	match kind:
		"swarmer":
			draw_set_transform(Vector2.ZERO, velocity.angle(), Vector2.ONE)
			var pts := PackedVector2Array([
				Vector2(radius * 1.25, 0),
				Vector2(-radius * 0.85, -radius * 0.85),
				Vector2(-radius * 0.85, radius * 0.85)
			])
			draw_colored_polygon(pts, fill)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), c, 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"tank":
			var rot := anim_t * 0.8
			var poly := PackedVector2Array()
			var line := PackedVector2Array()
			for i in range(6):
				var p := Vector2.from_angle(rot + TAU * float(i) / 6.0) * radius
				poly.append(p)
				line.append(p)
			line.append(poly[0])
			draw_colored_polygon(poly, fill)
			draw_polyline(line, c, 2.8)
			draw_circle(Vector2.ZERO, radius * 0.35, Color(c.r, c.g, c.b, 0.65))
		"dasher":
			var ang := dash_dir.angle() if ai_state >= 1 else velocity.angle()
			draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
			var pts := PackedVector2Array([
				Vector2(radius * 1.45, 0),
				Vector2(-radius * 0.5, -radius * 0.95),
				Vector2(-radius * 1.0, 0),
				Vector2(-radius * 0.5, radius * 0.95)
			])
			draw_colored_polygon(pts, fill)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), c, 2.3)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"boss":
			var rot := anim_t * 1.2
			var poly := PackedVector2Array()
			var line := PackedVector2Array()
			var spikes := 10
			for i in range(spikes * 2):
				var r := radius * (1.16 if i % 2 == 0 else 0.72)
				var p := Vector2.from_angle(rot + TAU * float(i) / float(spikes * 2)) * r
				poly.append(p)
				line.append(p)
			line.append(poly[0])
			draw_colored_polygon(poly, fill)
			draw_polyline(line, c, 3.4)
			draw_arc(Vector2.ZERO, radius * 0.52, -rot * 1.5, -rot * 1.5 + TAU, 24, Color(1.0, 0.85, 0.3, 0.9), 2.5)
			draw_circle(Vector2.ZERO, radius * 0.24 + sin(anim_t * 8.0) * 2.5, Color(1.0, 0.92, 0.95))
		_: # chaser diamond
			var rot := anim_t * 1.8
			var poly := PackedVector2Array()
			var line := PackedVector2Array()
			for i in range(4):
				var p := Vector2.from_angle(rot + TAU * float(i) / 4.0) * (radius * 1.05)
				poly.append(p)
				line.append(p)
			line.append(poly[0])
			draw_colored_polygon(poly, fill)
			draw_polyline(line, c, 2.3)
			draw_circle(Vector2.ZERO, radius * 0.28, c)

	# Small health bar if damaged (non-boss)
	if not is_boss and hp < max_hp:
		var bw := radius * 1.8
		var bh := 3.5
		var by := -radius - 9.0
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, by, bw, bh), Color(0.05, 0.05, 0.12, 0.8))
		draw_rect(Rect2(-bw * 0.5, by, bw * ratio, bh), c)
