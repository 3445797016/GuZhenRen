class_name BattleDamageTextNode
extends Node2D
## 对象池飘字节点：高对比白色伤害飘字（支持弹出弹性缩放、暴击高伤着色与柔和阴影）。

var text: String = ""
var text_color: Color = Color.WHITE
var elapsed: float = 0.0
var duration: float = 0.64
var velocity: Vector2 = Vector2(0.0, -64.0)
var alive: bool = false
var is_crit: bool = false
var _font_size: int = 18


func setup(pos: Vector2, p_text: String, p_color: Color = Color.WHITE, p_font_size: int = 18, p_is_crit: bool = false) -> void:
	position = pos
	text = p_text
	is_crit = p_is_crit
	text_color = Color(1.0, 0.88, 0.36) if p_is_crit else p_color
	_font_size = (p_font_size + 5) if p_is_crit else p_font_size
	elapsed = 0.0
	duration = 0.72 if p_is_crit else 0.62
	velocity = Vector2(0.0, -78.0 if p_is_crit else -58.0)
	scale = Vector2(1.42, 1.42) if p_is_crit else Vector2(1.22, 1.22)
	alive = true
	z_index = 22 if p_is_crit else 20
	queue_redraw()


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false
	elapsed = 0.0
	scale = Vector2.ONE


func step(dt: float) -> bool:
	elapsed += dt
	position += velocity * dt
	velocity.y *= maxf(0.0, 1.0 - dt * 2.6)
	var pop_t: float = clampf(elapsed / 0.14, 0.0, 1.0)
	var s: float = lerpf(1.42 if is_crit else 1.22, 1.0, pop_t)
	scale = Vector2(s, s)
	queue_redraw()
	return elapsed >= duration


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null or text.is_empty():
		return
	var alpha: float = clampf(1.0 - pow(elapsed / maxf(0.05, duration), 1.9), 0.0, 1.0)
	var col: Color = Color(text_color.r, text_color.g, text_color.b, alpha)
	var shadow: Color = Color(0.0, 0.0, 0.0, alpha * 0.88)
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size)
	var draw_pos: Vector2 = Vector2(-sz.x * 0.5, 0.0)
	draw_string(font, draw_pos + Vector2(1.6, 1.6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, shadow)
	draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, col)
