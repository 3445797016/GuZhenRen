class_name BattleDamageTextNode
extends Node2D
## 对象池飘字节点：高对比白色伤害飘字（支持冰缓/嗜血/暴击着色）。

var text: String = ""
var text_color: Color = Color.WHITE
var elapsed: float = 0.0
var duration: float = 0.62
var velocity: Vector2 = Vector2(0.0, -56.0)
var alive: bool = false
var _font_size: int = 18


func setup(pos: Vector2, p_text: String, p_color: Color = Color.WHITE, p_font_size: int = 18) -> void:
	position = pos
	text = p_text
	text_color = p_color
	_font_size = p_font_size
	elapsed = 0.0
	duration = 0.62
	velocity = Vector2(0.0, -58.0)
	alive = true
	z_index = 20
	queue_redraw()


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false
	elapsed = 0.0


func step(dt: float) -> bool:
	elapsed += dt
	position += velocity * dt
	velocity.y *= maxf(0.0, 1.0 - dt * 2.2)
	queue_redraw()
	return elapsed >= duration


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null or text.is_empty():
		return
	var alpha: float = clampf(1.0 - pow(elapsed / maxf(0.05, duration), 1.8), 0.0, 1.0)
	var col: Color = Color(text_color.r, text_color.g, text_color.b, alpha)
	var shadow: Color = Color(0.0, 0.0, 0.0, alpha * 0.85)
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size)
	var draw_pos: Vector2 = Vector2(-sz.x * 0.5, 0.0)
	draw_string(font, draw_pos + Vector2(1.5, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, shadow)
	draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, col)
