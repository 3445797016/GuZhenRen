class_name BattleXpOrbNode
extends Node2D
## 对象池经验珠节点：玉绿/鎏金微光珠子，靠近玩家时磁吸飞入。

var xp_value: int = 10
var alive: bool = false
var _phase: float = 0.0


func setup(pos: Vector2, value: int) -> void:
	position = pos
	xp_value = maxi(1, value)
	_phase = fmod(absf(pos.x + pos.y) * 0.05, TAU)
	alive = true
	queue_redraw()


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false


func _draw() -> void:
	var is_big: bool = xp_value >= 25
	var r: float = 7.0 if is_big else 5.2
	var glow_col: Color = Color(0.95, 0.80, 0.28, 0.30) if is_big else Color(0.32, 0.88, 0.68, 0.28)
	var core_col: Color = Color(1.0, 0.88, 0.42, 0.98) if is_big else Color(0.45, 0.98, 0.78, 0.98)
	draw_circle(Vector2.ZERO, r + 3.5, glow_col)
	draw_circle(Vector2.ZERO, r, core_col)
	draw_circle(Vector2(-1.2, -1.2), r * 0.35, Color(1.0, 1.0, 1.0, 0.9))
