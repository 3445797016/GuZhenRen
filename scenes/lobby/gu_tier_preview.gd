class_name GuTierPreview
extends Control
## 蛊虫「一转 ~ 四转」程序化动态演示画布（纯 _draw() 实时循环预览）。

var _gu_def: GuDef = null
var _tier_rank: int = 1
var _archetype: String = "projectile"
var _stat: Dictionary = {}
var _accent_color: Color = Color(0.55, 0.92, 0.98, 1.0)
var _clock: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(360, 168)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup_preview(gu_def: GuDef, tier_rank: int) -> void:
	_gu_def = gu_def
	_tier_rank = clampi(tier_rank, 1, 4)
	_archetype = GuCodexFilter.get_preview_archetype(gu_def)
	_stat = gu_def.get_tier_stat(_tier_rank) if gu_def != null else {}
	_accent_color = _resolve_color(gu_def)
	_clock = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_clock += delta
		queue_redraw()


func _draw() -> void:
	var w: float = maxf(240.0, size.x)
	var h: float = maxf(130.0, size.y)
	var rect: Rect2 = Rect2(Vector2.ZERO, Vector2(w, h))

	# 暗绿石板演示舞台背景与网格参照
	draw_rect(rect, Color(0.04, 0.085, 0.075, 1.0), true)
	draw_rect(rect, Color(0.48, 0.44, 0.28, 0.72), false, 1.5)
	var gx: float = 40.0
	while gx < w:
		draw_line(Vector2(gx, 0), Vector2(gx, h), Color(0.18, 0.30, 0.25, 0.24), 1.0)
		gx += 40.0
	var gy: float = 40.0
	while gy < h:
		draw_line(Vector2(0, gy), Vector2(w, gy), Color(0.18, 0.30, 0.25, 0.24), 1.0)
		gy += 40.0

	if _gu_def == null:
		return

	match _archetype:
		"summon":
			_draw_summon_demo(w, h)
		"shield":
			_draw_aura_demo(w, h, "shield")
		"heal":
			_draw_aura_demo(w, h, "heal")
		"passive":
			_draw_aura_demo(w, h, "passive")
		"special":
			_draw_cicada_demo(w, h)
		_:
			_draw_projectile_demo(w, h)

	# 右上角转数角标
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var badge: String = "%d转 · %s" % [_tier_rank, "精配实装" if not _gu_def.tier_stats.is_empty() else "图鉴预览"]
		var sz: Vector2 = font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		draw_string(font, Vector2(w - sz.x - 10.0, 20.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.83, 0.52, 0.92))


func _draw_projectile_demo(w: float, h: float) -> void:
	var caster: Vector2 = Vector2(58.0, h * 0.54)
	var target_base: Vector2 = Vector2(w - 76.0, h * 0.54)
	var cycle: float = fmod(_clock, 1.45) / 1.45
	var dmg: int = int(_stat.get("damage", 20))
	var count: int = clampi(int(_stat.get("projectiles", 1)), 1, 5)
	var pierce: int = int(_stat.get("pierce", 0))
	var aoe_r: float = float(_stat.get("area_radius", 0.0))

	# 施法者印记
	_draw_unit(caster, 16.0, Color(0.11, 0.27, 0.22, 1.0), Color(0.93, 0.81, 0.46, 1.0), "源")

	# 右侧靶标队列（展示穿透数量）
	var dummy_count: int = clampi(1 + (1 if pierce >= 1 else 0) + (1 if pierce >= 3 else 0), 1, 3)
	var hit_flash: bool = cycle >= 0.58 and cycle <= 0.78
	for i: int in range(dummy_count):
		var tp: Vector2 = target_base + Vector2(-float(i) * 44.0, (float(i % 2) - 0.5) * 20.0 if dummy_count >= 2 else 0.0)
		_draw_unit(tp, 14.0, Color(0.95, 0.95, 0.92, 1.0) if hit_flash else Color(0.46, 0.22, 0.20, 1.0), Color(0.88, 0.42, 0.36, 0.95), "靶")

	# 扇形弹道
	var spread_deg: float = 11.0 if _gu_def.id == "frost_needle" else 14.0
	var offsets: Array[float] = SurvivorCombatMath.compute_fan_angles(count, spread_deg)
	var travel_t: float = clampf(cycle / 0.85, 0.0, 1.0)
	var travel_dist: float = (w - 92.0) * travel_t
	for ang: float in offsets:
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var p: Vector2 = caster + dir * (18.0 + travel_dist)
		if p.x < w - 10.0 and p.y > 10.0 and p.y < h - 10.0:
			_draw_projectile_glyph(p, ang)

	# 范围爆环与伤害数字
	if cycle >= 0.56:
		var pop_t: float = clampf((cycle - 0.56) / 0.44, 0.0, 1.0)
		if aoe_r > 0.0:
			var r_vis: float = minf(58.0, aoe_r * 0.75) * (0.3 + 0.7 * pop_t)
			draw_arc(target_base, r_vis, 0.0, TAU, 28, Color(_accent_color.r, _accent_color.g, _accent_color.b, (1.0 - pop_t) * 0.9), 2.6, true)
		var font: Font = ThemeDB.fallback_font
		if font != null:
			var d_txt: String = str(dmg)
			draw_string(font, target_base + Vector2(-12.0, -20.0 - pop_t * 22.0), d_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 1.0 - pop_t))


func _draw_summon_demo(w: float, h: float) -> void:
	var caster: Vector2 = Vector2(58.0, h * 0.55)
	var target: Vector2 = Vector2(w - 78.0, h * 0.55)
	var count: int = clampi(int(_stat.get("projectiles", 1)), 1, 4)
	var dmg: int = int(_stat.get("damage", 16))
	var cycle: float = fmod(_clock, 1.6) / 1.6
	_draw_unit(caster, 16.0, Color(0.11, 0.27, 0.22, 1.0), Color(0.93, 0.81, 0.46, 1.0), "源")
	_draw_unit(target, 16.0, Color(0.95, 0.95, 0.92, 1.0) if cycle > 0.65 and cycle < 0.82 else Color(0.46, 0.22, 0.20, 1.0), Color(0.88, 0.42, 0.36, 0.95), "靶")
	for i: int in range(count):
		var lane_y: float = (float(i) - float(count - 1) * 0.5) * 26.0
		var rush_t: float = clampf(cycle / 0.72, 0.0, 1.0)
		var p: Vector2 = caster.lerp(target, rush_t) + Vector2(0.0, lane_y * (1.0 - rush_t * 0.65) - absf(sin(cycle * PI * 3.0)) * 7.0)
		_draw_unit(p, 11.0, Color(0.28, 0.46, 0.34, 1.0), _accent_color, "犬")
	if cycle > 0.65:
		var ft: float = (cycle - 0.65) / 0.35
		var font: Font = ThemeDB.fallback_font
		if font != null:
			draw_string(font, target + Vector2(-12.0, -24.0 - ft * 20.0), "%d×%d" % [dmg, count], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 1.0 - ft))


func _draw_aura_demo(w: float, h: float, mode: String) -> void:
	var c: Vector2 = Vector2(w * 0.5, h * 0.54)
	var pulse: float = fmod(_clock * 0.9, 1.0)
	var rings: int = clampi(_tier_rank, 1, 4)
	for i: int in range(rings):
		var t: float = fmod(pulse + float(i) / float(rings), 1.0)
		var r: float = 22.0 + t * (40.0 + float(_tier_rank) * 8.0)
		draw_arc(c, r, 0.0, TAU, 36, Color(_accent_color.r, _accent_color.g, _accent_color.b, (1.0 - t) * 0.85), 2.4, true)
	var center_glyph: String = "源"
	_draw_unit(c, 18.0, Color(0.11, 0.27, 0.22, 1.0), Color(0.93, 0.81, 0.46, 1.0), center_glyph)
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var label_txt: String = "护盾震退" if mode == "shield" else ("生机回复" if mode == "heal" else "道韵常驻增益")
		draw_string(font, Vector2(14.0, h - 14.0), "%s · %d转强度" % [label_txt, _tier_rank], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.84, 0.92, 0.86, 0.9))


func _draw_cicada_demo(w: float, h: float) -> void:
	var c: Vector2 = Vector2(w * 0.5, h * 0.54)
	for i: int in range(4):
		var phase: float = fmod(_clock * 0.45 + float(i) * 0.25, 1.0)
		draw_arc(c, 18.0 + phase * 62.0, -PI * 0.85, PI * 0.85, 42, Color(0.86, 0.72, 0.96, (1.0 - phase) * 0.75), 2.2, true)
	_draw_unit(c, 19.0, Color(0.24, 0.17, 0.30, 1.0), Color(0.95, 0.82, 0.46, 1.0), "蝉")
	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(14.0, h - 14.0), "光阴长河涟漪 · 特殊展示与轮回彩蛋", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.90, 0.82, 0.96, 0.92))


func _draw_projectile_glyph(pos: Vector2, ang: float) -> void:
	draw_set_transform(pos, ang, Vector2.ONE)
	if _gu_def.id == "frost_needle":
		draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(-5, -4.5), Vector2(-10, 0), Vector2(-5, 4.5)]), Color(0.75, 0.95, 1.0, 1.0))
	elif _gu_def.id == "crimson_blood_moon":
		draw_arc(Vector2.ZERO, 11.0, -PI * 0.65, PI * 0.65, 18, Color(0.98, 0.25, 0.25, 1.0), 4.2, true)
	else:
		draw_arc(Vector2(-4, 0), 12.0, -PI * 0.48, PI * 0.48, 18, _accent_color, 4.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_unit(pos: Vector2, r: float, fill: Color, border: Color, glyph: String) -> void:
	draw_circle(pos + Vector2(0, 4), r, Color(0, 0, 0, 0.38))
	draw_circle(pos, r, fill)
	draw_arc(pos, r, 0.0, TAU, 24, border, 2.0, true)
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var fs: int = maxi(12, int(round(r * 0.95)))
		var sz: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, pos + Vector2(-sz.x * 0.5, sz.y * 0.26), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.98, 0.95, 0.88, 1.0))


func _resolve_color(g: GuDef) -> Color:
	if g == null:
		return Color(0.65, 0.92, 0.98, 1.0)
	match g.path_id:
		"crimson":
			return Color(0.95, 0.28, 0.26, 1.0)
		"frost":
			return Color(0.48, 0.88, 1.0, 1.0)
		"ember":
			return Color(0.98, 0.56, 0.22, 1.0)
		"bone":
			return Color(0.90, 0.88, 0.80, 1.0)
		"moss":
			return Color(0.42, 0.88, 0.62, 1.0)
		"might":
			return Color(0.94, 0.76, 0.36, 1.0)
		"chronicle":
			return Color(0.84, 0.66, 0.98, 1.0)
		"venom":
			return Color(0.72, 0.45, 0.94, 1.0)
		"lunar":
			return Color(0.70, 0.95, 1.0, 1.0)
		_:
			return Color(0.62, 0.86, 0.78, 1.0)
