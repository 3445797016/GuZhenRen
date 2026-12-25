class_name BattleEnemyNode
extends Node2D
## 对象池敌人节点：椭圆投影、行走起伏、受击闪白、冰缓蓝光、流血指示、精英/首领光环与红血条。

var def: EnemyDef = null
var max_hp: int = 30
var hp: int = 30
var move_speed: float = 90.0
var contact_damage: int = 6
var xp_drop: int = 10
var stone_drop: int = 1
var radius: float = 14.0
var knockback_resist: float = 0.0
var base_color: Color = Color(0.75, 0.25, 0.25, 1.0)
var glyph: String = "狼"
var tier: String = "normal"

var flash_timer: float = 0.0
var slow_timer: float = 0.0
var slow_ratio: float = 0.0
var bleed_timer: float = 0.0
var bleed_dps: float = 0.0
var bleed_tick_acc: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var facing_x: float = 1.0
var alive: bool = false
var _bob_clock: float = 0.0


func setup(p_def: EnemyDef, spawn_pos: Vector2, hp_scale: float = 1.0, speed_scale: float = 1.0) -> void:
	def = p_def
	position = spawn_pos
	max_hp = maxi(1, int(round(float(p_def.max_hp) * hp_scale)))
	hp = max_hp
	move_speed = p_def.move_speed * speed_scale
	contact_damage = p_def.contact_damage
	xp_drop = p_def.xp_drop
	stone_drop = p_def.stone_drop
	radius = p_def.radius
	knockback_resist = p_def.knockback_resist
	base_color = Color.html(p_def.color_hex) if Color.html_is_valid(p_def.color_hex) else Color(0.75, 0.25, 0.25, 1.0)
	glyph = p_def.glyph
	tier = p_def.tier
	flash_timer = 0.0
	slow_timer = 0.0
	slow_ratio = 0.0
	bleed_timer = 0.0
	bleed_dps = 0.0
	bleed_tick_acc = 0.0
	knockback_vel = Vector2.ZERO
	facing_x = 1.0
	_bob_clock = fmod(absf(spawn_pos.x * 0.03 + spawn_pos.y * 0.07), TAU)
	alive = true
	queue_redraw()


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false
	flash_timer = 0.0
	slow_timer = 0.0
	bleed_timer = 0.0
	knockback_vel = Vector2.ZERO


func apply_hit(dmg: int, kb_impulse: Vector2, p_slow_ratio: float, p_slow_dur: float, p_bleed_dps: float) -> bool:
	hp = maxi(0, hp - dmg)
	flash_timer = 0.11
	knockback_vel += kb_impulse
	if p_slow_ratio > 0.0:
		slow_ratio = maxf(slow_ratio, p_slow_ratio)
		slow_timer = maxf(slow_timer, p_slow_dur)
	if p_bleed_dps > 0.0:
		bleed_dps = maxf(bleed_dps, p_bleed_dps)
		bleed_timer = maxf(bleed_timer, 3.0)
	queue_redraw()
	return hp <= 0


func tick_status(dt: float) -> int:
	if move_speed > 1.0:
		_bob_clock += dt * (4.0 if slow_timer > 0.0 else 8.5)
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - dt)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - dt)
		if slow_timer <= 0.0:
			slow_ratio = 0.0
	if knockback_vel.length_squared() > 1.0:
		knockback_vel = knockback_vel.lerp(Vector2.ZERO, minf(1.0, dt * 10.0))
	else:
		knockback_vel = Vector2.ZERO
	var bleed_dmg: int = 0
	if bleed_timer > 0.0:
		bleed_timer = maxf(0.0, bleed_timer - dt)
		bleed_tick_acc += dt
		if bleed_tick_acc >= 0.65:
			bleed_tick_acc -= 0.65
			bleed_dmg = maxi(1, int(round(bleed_dps * 0.65)))
			hp = maxi(0, hp - bleed_dmg)
			flash_timer = 0.05
	if move_speed > 1.0 or flash_timer > 0.0 or slow_timer > 0.0 or bleed_dmg > 0:
		queue_redraw()
	return bleed_dmg


func get_effective_speed() -> float:
	return move_speed * (1.0 - slow_ratio if slow_timer > 0.0 else 1.0)


func _draw() -> void:
	var bob_y: float = -absf(sin(_bob_clock)) * (2.6 if tier != "dummy" else 0.0)
	var body_c: Vector2 = Vector2(0.0, bob_y)

	# 椭圆脚底投影（伪 2.5D）
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(18):
		var a: float = float(i) * TAU / 18.0
		sh_pts.append(Vector2(cos(a) * (radius + 2.5), radius * 0.58 + sin(a) * (radius * 0.36)))
	draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.42))

	# 精英/首领强化光环与脚底双环
	if tier == "boss":
		draw_arc(Vector2(0, radius * 0.52), radius + 9.0, 0.0, TAU, 36, Color(0.95, 0.30, 0.22, 0.60), 3.0, true)
		draw_arc(body_c, radius + 6.0, 0.0, TAU, 36, Color(0.98, 0.46, 0.26, 0.92), 3.2, true)
	elif tier == "elite":
		draw_arc(body_c, radius + 4.5, 0.0, TAU, 32, Color(0.94, 0.80, 0.36, 0.88), 2.5, true)

	if slow_timer > 0.0:
		draw_arc(body_c, radius + 2.5, 0.0, TAU, 24, Color(0.45, 0.86, 1.0, 0.88), 2.2, true)

	var fill: Color = Color(1.0, 0.98, 0.95, 1.0) if flash_timer > 0.0 else (base_color.lerp(Color(0.35, 0.72, 0.95, 1.0), 0.35) if slow_timer > 0.0 else base_color)
	var border_col: Color = Color(1.0, 1.0, 1.0, 1.0) if flash_timer > 0.0 else Color(0.10, 0.06, 0.06, 0.92)
	draw_circle(body_c, radius, fill)
	draw_arc(body_c, radius, 0.0, TAU, 24, border_col, 2.2 if tier == "boss" else 1.8, true)

	# 朝向微点
	if tier != "dummy":
		draw_circle(body_c + Vector2(facing_x * radius * 0.68, -radius * 0.18), 2.2, Color(0.98, 0.90, 0.68, 0.75))

	if bleed_timer > 0.0:
		draw_circle(body_c + Vector2(radius * 0.65, -radius * 0.65), 3.5, Color(0.92, 0.16, 0.16, 0.95))

	var font: Font = ThemeDB.fallback_font
	if font != null:
		var fsize: int = maxi(12, int(round(radius * 1.05)))
		var sz: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		var txt_col: Color = Color(0.15, 0.15, 0.15, 1.0) if flash_timer > 0.0 else Color(0.98, 0.95, 0.88, 1.0)
		draw_string(font, body_c + Vector2(-sz.x * 0.5, sz.y * 0.25), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, txt_col)

	# 受伤后（或首领/精英常驻）显示高对比红血条
	if hp < max_hp or tier == "boss" or tier == "elite":
		var bar_w: float = maxf(30.0, radius * (2.6 if tier == "boss" else 2.2))
		var bar_h: float = 7.0 if tier == "boss" else 5.0
		var bar_pos: Vector2 = body_c + Vector2(-bar_w * 0.5, -radius - (14.0 if tier == "boss" else 10.0))
		draw_rect(Rect2(bar_pos, Vector2(bar_w, bar_h)), Color(0.08, 0.04, 0.04, 0.92), true)
		var ratio: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		draw_rect(Rect2(bar_pos + Vector2(1, 1), Vector2((bar_w - 2.0) * ratio, bar_h - 2.0)), Color(0.94, 0.24, 0.20, 1.0), true)
