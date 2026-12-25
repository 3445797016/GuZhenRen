class_name BattlePlayerNode
extends Node2D
## 主角「方源」俯视角渲染节点：金边墨绿圆印、瞄准方向指示、受击无敌闪烁与嗜血光环。

var aim_dir: Vector2 = Vector2.RIGHT
var invuln_timer: float = 0.0
var lifesteal_flash: float = 0.0
var radius: float = 17.0
var _blink_clock: float = 0.0


func update_visual(p_aim_dir: Vector2, p_invuln: float, dt: float) -> void:
	if p_aim_dir.length_squared() > 0.0001:
		aim_dir = p_aim_dir.normalized()
	invuln_timer = p_invuln
	if lifesteal_flash > 0.0:
		lifesteal_flash = maxf(0.0, lifesteal_flash - dt)
	_blink_clock += dt
	queue_redraw()


func trigger_lifesteal_pulse() -> void:
	lifesteal_flash = 0.25


func _draw() -> void:
	# 地面阴影
	draw_circle(Vector2(0, 5), radius + 2.0, Color(0.0, 0.0, 0.0, 0.42))

	# 嗜血回复脉冲
	if lifesteal_flash > 0.0:
		var a: float = lifesteal_flash / 0.25
		draw_arc(Vector2.ZERO, radius + 12.0 * (1.0 - a * 0.5), 0.0, TAU, 32, Color(0.32, 0.88, 0.55, a * 0.8), 2.5, true)

	# 瞄准指示三角
	var tip: Vector2 = aim_dir * (radius + 14.0)
	var perp: Vector2 = Vector2(-aim_dir.y, aim_dir.x)
	var tri: PackedVector2Array = PackedVector2Array([
		tip,
		aim_dir * (radius + 3.0) + perp * 5.5,
		aim_dir * (radius + 3.0) - perp * 5.5,
	])
	draw_colored_polygon(tri, Color(0.95, 0.85, 0.52, 0.90))

	# 无敌帧闪烁透明度
	var blink_alpha: float = 1.0
	if invuln_timer > 0.0 and int(floor(_blink_clock * 16.0)) % 2 == 0:
		blink_alpha = 0.42

	# 主体印章圆盘
	draw_circle(Vector2.ZERO, radius, Color(0.11, 0.26, 0.21, blink_alpha))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.93, 0.81, 0.46, blink_alpha), 2.6, true)
	draw_arc(Vector2.ZERO, radius - 4.0, 0.0, TAU, 28, Color(0.38, 0.72, 0.56, 0.65 * blink_alpha), 1.2, true)

	# 中心「源」字
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var txt: String = "源"
		var fsize: int = 18
		var sz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		draw_string(font, Vector2(-sz.x * 0.5, sz.y * 0.26), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.98, 0.94, 0.82, blink_alpha))
