class_name Pickup
extends Node2D

var kind: String = "xp" # "xp", "heal", "magnet"
var value: float = 5.0
var color: Color = Color(0.22, 0.92, 1.0)
var radius: float = 6.0
var magnetized: bool = false
var anim_t: float = 0.0
var pop_vel: Vector2 = Vector2.ZERO

func setup(p_pos: Vector2, p_kind: String, p_value: float) -> void:
	position = p_pos
	kind = p_kind
	value = p_value
	anim_t = randf() * TAU
	pop_vel = Vector2.from_angle(randf() * TAU) * randf_range(50.0, 120.0)
	if kind == "heal":
		color = Color(0.32, 1.0, 0.52)
		radius = 10.0
	elif kind == "magnet":
		color = Color(0.8, 0.45, 1.0)
		radius = 11.0
	else:
		if value >= 25.0:
			color = Color(1.0, 0.88, 0.24)
			radius = 8.5
		elif value >= 10.0:
			color = Color(0.82, 0.36, 1.0)
			radius = 7.2
		else:
			color = Color(0.18, 0.92, 1.0)
			radius = 5.8
	queue_redraw()

func tick(delta: float, player_pos: Vector2, magnet_radius: float, speed_bonus: float) -> bool:
	anim_t += delta
	pop_vel = pop_vel.lerp(Vector2.ZERO, minf(1.0, delta * 7.5))
	var to_p := player_pos - position
	var d := to_p.length()
	if d <= magnet_radius:
		magnetized = true
	if magnetized:
		var pull_speed := (520.0 + maxf(0.0, 260.0 - d) * 1.4) * speed_bonus
		position += (to_p / maxf(d, 0.001)) * pull_speed * delta
	else:
		position += pop_vel * delta
	queue_redraw()
	return d <= 24.0

func _draw() -> void:
	var s := 1.0 + sin(anim_t * 6.0) * 0.12
	draw_circle(Vector2.ZERO, radius * 1.75 * s, Color(color.r, color.g, color.b, 0.2))
	if kind == "heal":
		draw_circle(Vector2.ZERO, radius * 0.95, Color(0.06, 0.22, 0.12))
		draw_arc(Vector2.ZERO, radius * 0.95, 0.0, TAU, 16, color, 2.0, true)
		draw_rect(Rect2(-2.2, -5.8, 4.4, 11.6), Color.WHITE)
		draw_rect(Rect2(-5.8, -2.2, 11.6, 4.4), Color.WHITE)
	elif kind == "magnet":
		draw_circle(Vector2.ZERO, radius * 0.95, Color(0.16, 0.08, 0.28))
		draw_arc(Vector2.ZERO, radius * 0.95, 0.0, TAU, 16, color, 2.2, true)
		draw_arc(Vector2.ZERO, radius * 0.5, 0.0, PI, 12, Color.WHITE, 2.4, true)
		draw_line(Vector2(-radius * 0.5, -radius * 0.35), Vector2(-radius * 0.5, 0.0), Color.WHITE, 2.4)
		draw_line(Vector2(radius * 0.5, -radius * 0.35), Vector2(radius * 0.5, 0.0), Color.WHITE, 2.4)
	else:
		var pts := PackedVector2Array([
			Vector2(0, -radius * 1.2 * s),
			Vector2(radius * 0.85 * s, 0),
			Vector2(0, radius * 1.2 * s),
			Vector2(-radius * 0.85 * s, 0)
		])
		draw_colored_polygon(pts, color)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.WHITE, 1.2, true)
