class_name FloatingText
extends Node2D

var text: String = ""
var color: Color = Color.WHITE
var velocity: Vector2 = Vector2(0, -65)
var life: float = 0.65
var max_life: float = 0.65
var font_size: int = 16

func setup(p_pos: Vector2, p_text: String, p_color: Color, p_size: int = 16, p_life: float = 0.62) -> void:
	position = p_pos + Vector2(randf_range(-10.0, 10.0), randf_range(-12.0, -4.0))
	text = p_text
	color = p_color
	font_size = p_size
	life = p_life
	max_life = p_life
	velocity = Vector2(randf_range(-24.0, 24.0), -randf_range(58.0, 92.0))
	queue_redraw()

func tick(delta: float) -> bool:
	life -= delta
	if life <= 0.0:
		return false
	position += velocity * delta
	velocity *= pow(0.18, delta)
	queue_redraw()
	return true

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var a := clampf(life / (max_life * 0.45), 0.0, 1.0)
	var c := Color(color.r, color.g, color.b, a)
	var shadow := Color(0.0, 0.0, 0.0, a * 0.75)
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var pos := Vector2(-size.x * 0.5, 0.0)
	draw_string(font, pos + Vector2(1.5, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shadow)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, c)
