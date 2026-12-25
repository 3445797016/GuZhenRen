class_name BattleRingVfx
extends Node2D
## 一次性扩散波纹特效节点（用于四转霜环、三转血雾溅射等范围反馈）。

var max_radius: float = 60.0
var color: Color = Color(0.55, 0.90, 1.0, 0.9)
var elapsed: float = 0.0
var duration: float = 0.32


func setup(pos: Vector2, p_radius: float, p_color: Color) -> void:
	position = pos
	max_radius = p_radius
	color = p_color
	elapsed = 0.0
	duration = 0.32
	z_index = 15
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(elapsed / maxf(0.05, duration), 0.0, 1.0)
	var cur_r: float = max_radius * (0.25 + 0.75 * t)
	var alpha: float = (1.0 - t) * color.a
	draw_circle(Vector2.ZERO, cur_r, Color(color.r, color.g, color.b, alpha * 0.22))
	draw_arc(Vector2.ZERO, cur_r, 0.0, TAU, 36, Color(color.r, color.g, color.b, alpha), 3.0 * (1.0 - t * 0.5), true)
