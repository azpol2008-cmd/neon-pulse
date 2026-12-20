class_name Projectile
extends Node2D

var is_enemy: bool = false
var is_missile: bool = false
var velocity: Vector2 = Vector2.ZERO
var speed: float = 680.0
var damage: float = 16.0
var radius: float = 6.0
var pierce: int = 0
var life: float = 1.8
var splash_radius: float = 0.0
var color: Color = Color(0.16, 0.92, 1.0)
var hit_ids: Dictionary = {}
var trail: PackedVector2Array = PackedVector2Array()
var turn_rate: float = 6.2

func _safe_dir(d: Vector2) -> Vector2:
	if d.length_squared() < 0.0001:
		return Vector2.RIGHT
	return d.normalized()

func setup_bullet(p_pos: Vector2, p_dir: Vector2, p_speed: float, p_damage: float, p_pierce: int, p_color: Color, p_radius: float = 6.0, p_enemy: bool = false) -> void:
	position = p_pos
	speed = p_speed
	velocity = _safe_dir(p_dir) * speed
	damage = p_damage
	pierce = p_pierce
	color = p_color
	radius = p_radius
	is_enemy = p_enemy
	is_missile = false
	life = 3.2 if p_enemy else 1.5
	trail.clear()
	trail.append(position)
	queue_redraw()

func setup_missile(p_pos: Vector2, p_dir: Vector2, p_speed: float, p_damage: float, p_splash: float, p_color: Color) -> void:
	position = p_pos
	speed = p_speed
	velocity = _safe_dir(p_dir) * speed
	damage = p_damage
	splash_radius = p_splash
	color = p_color
	radius = 7.0
	is_enemy = false
	is_missile = true
	life = 2.6
	trail.clear()
	trail.append(position)
	queue_redraw()

func tick(delta: float, target_pos: Vector2 = Vector2.ZERO, has_target: bool = false) -> bool:
	life -= delta
	if life <= 0.0:
		return false
	if is_missile and has_target:
		var diff := target_pos - position
		if diff.length_squared() > 1.0:
			var desired := diff.normalized()
			var cur_angle := velocity.angle()
			var new_angle := lerp_angle(cur_angle, desired.angle(), minf(1.0, delta * turn_rate))
			velocity = Vector2.from_angle(new_angle) * speed
	position += velocity * delta
	if trail.is_empty() or trail[trail.size() - 1].distance_squared_to(position) > 4.0:
		trail.append(position)
		if trail.size() > (8 if is_missile else 5):
			trail.remove_at(0)
	queue_redraw()
	return true

func _draw() -> void:
	if trail.size() >= 2:
		for i in range(trail.size() - 1):
			var p1 := trail[i] - position
			var p2 := trail[i + 1] - position
			if p1.distance_squared_to(p2) > 1.0:
				var a := float(i + 1) / float(trail.size())
				draw_line(p1, p2, Color(color.r, color.g, color.b, a * 0.52), maxf(1.5, radius * (0.65 + a * 0.4)))

	if is_enemy:
		draw_circle(Vector2.ZERO, radius * 1.55, Color(color.r, color.g, color.b, 0.25))
		draw_circle(Vector2.ZERO, radius, color)
		draw_circle(Vector2.ZERO, radius * 0.48, Color(1.0, 0.92, 0.95))
	elif is_missile:
		draw_set_transform(Vector2.ZERO, velocity.angle(), Vector2.ONE)
		draw_circle(Vector2.ZERO, radius * 1.5, Color(color.r, color.g, color.b, 0.22))
		var pts := PackedVector2Array([
			Vector2(10, 0),
			Vector2(-7, -5.5),
			Vector2(-4, 0),
			Vector2(-7, 5.5)
		])
		draw_colored_polygon(pts, color)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.WHITE, 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_set_transform(Vector2.ZERO, velocity.angle(), Vector2.ONE)
		draw_circle(Vector2.ZERO, radius * 1.65, Color(color.r, color.g, color.b, 0.2))
		var rect := Rect2(-radius * 1.6, -radius * 0.55, radius * 3.2, radius * 1.1)
		draw_rect(rect, color)
		draw_rect(Rect2(-radius * 1.0, -radius * 0.28, radius * 2.1, radius * 0.56), Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
