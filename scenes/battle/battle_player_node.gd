class_name BattlePlayerNode
extends Node2D
## 主角「方源」俯视角渲染节点：金边墨绿圆印、瞄准方向指示、受击无敌闪烁与嗜血光环。

var aim_dir: Vector2 = Vector2.RIGHT
var invuln_timer: float = 0.0
var lifesteal_flash: float = 0.0
var level_up_flash: float = 0.0
var is_moving: bool = false
var radius: float = 17.0
var _blink_clock: float = 0.0


func update_visual(p_aim_dir: Vector2, p_invuln: float, dt: float, p_moving: bool = false) -> void:
	if p_aim_dir.length_squared() > 0.0001:
		aim_dir = p_aim_dir.normalized()
	invuln_timer = p_invuln
	is_moving = p_moving
	if lifesteal_flash > 0.0:
		lifesteal_flash = maxf(0.0, lifesteal_flash - dt)
	if level_up_flash > 0.0:
		level_up_flash = maxf(0.0, level_up_flash - dt)
	_blink_clock += dt
	queue_redraw()


func trigger_lifesteal_pulse() -> void:
	lifesteal_flash = 0.25


func trigger_level_up_pulse() -> void:
	level_up_flash = 0.55


func _draw() -> void:
	var bob_y: float = -absf(sin(_blink_clock * 11.0)) * 3.5 if is_moving else sin(_blink_clock * 2.5) * 1.0
	# 脚底椭圆接触投影（伪 2.5D）
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(20):
		var a: float = float(i) * TAU / 20.0
		sh_pts.append(Vector2(cos(a) * (radius + 3.0), 10.0 + sin(a) * 8.0))
	draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.45))

	# 升级金色涟漪
	if level_up_flash > 0.0:
		var lt: float = 1.0 - level_up_flash / 0.55
		draw_arc(Vector2(0, bob_y), radius + 14.0 + lt * 46.0, 0.0, TAU, 40, Color(0.96, 0.84, 0.40, (1.0 - lt) * 0.92), 3.6 * (1.0 - lt * 0.5), true)

	# 嗜血回复脉冲
	if lifesteal_flash > 0.0:
		var a: float = lifesteal_flash / 0.25
		draw_arc(Vector2(0, bob_y), radius + 12.0 * (1.0 - a * 0.5), 0.0, TAU, 32, Color(0.32, 0.88, 0.55, a * 0.8), 2.5, true)

	# 瞄准指示三角
	var body_c: Vector2 = Vector2(0, bob_y)
	var tip: Vector2 = body_c + aim_dir * (radius + 14.0)
	var perp: Vector2 = Vector2(-aim_dir.y, aim_dir.x)
	var tri: PackedVector2Array = PackedVector2Array([
		tip,
		body_c + aim_dir * (radius + 3.0) + perp * 5.5,
		body_c + aim_dir * (radius + 3.0) - perp * 5.5,
	])
	draw_colored_polygon(tri, Color(0.95, 0.85, 0.52, 0.92))

	var blink_alpha: float = 1.0
	if invuln_timer > 0.0 and int(floor(_blink_clock * 16.0)) % 2 == 0:
		blink_alpha = 0.42

	draw_circle(body_c, radius, Color(0.11, 0.26, 0.21, blink_alpha))
	draw_arc(body_c, radius, 0.0, TAU, 32, Color(0.93, 0.81, 0.46, blink_alpha), 2.6, true)
	draw_arc(body_c, radius - 4.0, 0.0, TAU, 28, Color(0.38, 0.72, 0.56, 0.65 * blink_alpha), 1.2, true)

	var font: Font = ThemeDB.fallback_font
	if font != null:
		var txt: String = "源"
		var fsize: int = 18
		var sz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		draw_string(font, body_c + Vector2(-sz.x * 0.5, sz.y * 0.26), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.98, 0.94, 0.82, blink_alpha))
