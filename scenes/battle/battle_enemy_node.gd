class_name BattleEnemyNode
extends Node2D
## 对象池敌人节点：支持受击闪白、冰缓蓝光、流血指示、精英/首领光环与受伤后红色血条。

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
var alive: bool = false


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
	if flash_timer > 0.0 or slow_timer > 0.0 or bleed_dmg > 0:
		queue_redraw()
	return bleed_dmg


func get_effective_speed() -> float:
	return move_speed * (1.0 - slow_ratio if slow_timer > 0.0 else 1.0)


func _draw() -> void:
	# 地面阴影
	draw_circle(Vector2(0, 4), radius + 1.5, Color(0.0, 0.0, 0.0, 0.36))

	# 精英/首领光环
	if tier == "boss":
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 36, Color(0.95, 0.35, 0.25, 0.85), 2.8, true)
	elif tier == "elite":
		draw_arc(Vector2.ZERO, radius + 4.0, 0.0, TAU, 32, Color(0.93, 0.78, 0.34, 0.80), 2.2, true)

	# 冰缓蓝环
	if slow_timer > 0.0:
		draw_arc(Vector2.ZERO, radius + 2.5, 0.0, TAU, 24, Color(0.45, 0.86, 1.0, 0.85), 2.0, true)

	# 主体着色（受击闪白）
	var fill: Color = Color(1.0, 0.98, 0.95, 1.0) if flash_timer > 0.0 else (base_color.lerp(Color(0.35, 0.72, 0.95, 1.0), 0.35) if slow_timer > 0.0 else base_color)
	var border_col: Color = Color(1.0, 1.0, 1.0, 1.0) if flash_timer > 0.0 else Color(0.10, 0.06, 0.06, 0.92)
	draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, border_col, 2.0, true)

	# 流血暗红点
	if bleed_timer > 0.0:
		draw_circle(Vector2(radius * 0.65, -radius * 0.65), 3.5, Color(0.92, 0.16, 0.16, 0.95))

	# 印字
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var fsize: int = maxi(12, int(round(radius * 1.05)))
		var sz: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		var txt_col: Color = Color(0.15, 0.15, 0.15, 1.0) if flash_timer > 0.0 else Color(0.98, 0.95, 0.88, 1.0)
		draw_string(font, Vector2(-sz.x * 0.5, sz.y * 0.25), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, txt_col)

	# 受伤后显示高对比红血条
	if hp < max_hp:
		var bar_w: float = maxf(28.0, radius * 2.2)
		var bar_h: float = 5.0
		var bar_pos: Vector2 = Vector2(-bar_w * 0.5, -radius - 10.0)
		draw_rect(Rect2(bar_pos, Vector2(bar_w, bar_h)), Color(0.08, 0.04, 0.04, 0.9), true)
		var ratio: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		draw_rect(Rect2(bar_pos + Vector2(1, 1), Vector2((bar_w - 2.0) * ratio, bar_h - 2.0)), Color(0.92, 0.24, 0.22, 1.0), true)
