class_name LobbyFacilityNode
extends Node2D
## 营地大厅 2.5D 斜俯视可交互设施节点（带立面厚度、投影、符文辉光与靠近高亮）。

var facility_id: String = ""
var display_name: String = ""
var kind: String = "stele" # gate | codex | heart | alchemy | npc
var trigger_radius: float = 95.0
var is_highlighted: bool = false
var _pulse: float = 0.0


func setup(p_id: String, p_name: String, p_kind: String, p_pos: Vector2, p_radius: float = 95.0) -> void:
	facility_id = p_id
	display_name = p_name
	kind = p_kind
	position = p_pos
	trigger_radius = p_radius
	queue_redraw()


func set_highlighted(on: bool) -> void:
	if is_highlighted != on:
		is_highlighted = on
		queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta * 2.2
	if is_highlighted or kind == "gate" or kind == "alchemy":
		queue_redraw()


func _draw() -> void:
	var glow_a: float = 0.55 + 0.25 * sin(_pulse) if is_highlighted else 0.18
	if is_highlighted:
		draw_arc(Vector2(0, 6), 58.0, 0.0, TAU, 36, Color(0.94, 0.82, 0.45, glow_a), 2.2, true)
	# 地面椭圆投影
	draw_colored_polygon(_ellipse_pts(Vector2(4, 10), 48.0 if kind == "gate" else 34.0, 18.0), Color(0.0, 0.0, 0.0, 0.44))

	match kind:
		"gate":
			_draw_trial_gate(glow_a)
		"codex":
			_draw_stele(Color(0.22, 0.54, 0.58, 1.0), Color(0.50, 0.90, 0.96, glow_a + 0.2), "鉴")
		"heart":
			_draw_stele(Color(0.32, 0.42, 0.24, 1.0), Color(0.95, 0.80, 0.40, glow_a + 0.2), "心")
		"alchemy":
			_draw_alchemy_altar(glow_a)
		"npc":
			_draw_elder_npc()

	# 底部名称铭牌
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var fsize: int = 13
		var sz: Vector2 = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		var tag_rect: Rect2 = Rect2(Vector2(-sz.x * 0.5 - 8.0, 18.0), Vector2(sz.x + 16.0, 22.0))
		draw_rect(tag_rect, Color(0.05, 0.11, 0.09, 0.90), true)
		var border_col: Color = Color(0.94, 0.82, 0.45, 0.95) if is_highlighted else Color(0.45, 0.42, 0.28, 0.72)
		draw_rect(tag_rect, border_col, false, 1.2)
		draw_string(font, Vector2(-sz.x * 0.5, 33.5), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.97, 0.92, 0.78, 1.0) if is_highlighted else Color(0.86, 0.84, 0.76, 0.95))


func _draw_trial_gate(glow_a: float) -> void:
	# 2.5D 石阶底座
	draw_rect(Rect2(-56, -8, 112, 22), Color(0.16, 0.23, 0.20, 1.0), true)
	draw_rect(Rect2(-56, -8, 112, 8), Color(0.24, 0.34, 0.29, 1.0), true)
	# 两侧立体石柱
	for side: float in [-1.0, 1.0]:
		var px: float = side * 40.0
		draw_rect(Rect2(px - 10, -88, 20, 82), Color(0.13, 0.20, 0.18, 1.0), true)
		draw_rect(Rect2(px - 10, -88, 6, 82), Color(0.26, 0.36, 0.31, 1.0), true)
		draw_rect(Rect2(px - 10, -88, 20, 82), Color(0.58, 0.50, 0.30, 0.8), false, 1.2)
	# 门内幽光漩涡
	draw_rect(Rect2(-30, -76, 60, 68), Color(0.08, 0.28, 0.24, 0.88), true)
	draw_arc(Vector2(0, -42), 20.0 + sin(_pulse) * 2.5, 0.0, TAU, 28, Color(0.45, 0.94, 0.78, clampf(glow_a + 0.15, 0.0, 1.0)), 3.0, true)
	draw_circle(Vector2(0, -42), 10.0, Color(0.92, 0.82, 0.48, 0.42 + 0.15 * sin(_pulse)))
	# 飞檐顶梁（2.5D 厚度）
	var roof: PackedVector2Array = PackedVector2Array([Vector2(-68, -86), Vector2(-52, -106), Vector2(52, -106), Vector2(68, -86)])
	draw_colored_polygon(roof, Color(0.15, 0.25, 0.21, 1.0))
	draw_polyline(PackedVector2Array([Vector2(-68, -86), Vector2(-52, -106), Vector2(52, -106), Vector2(68, -86), Vector2(-68, -86)]), Color(0.89, 0.74, 0.42, 0.92), 2.0)


func _draw_stele(stone_col: Color, rune_col: Color, glyph: String) -> void:
	# 底座（顶面 + 立面）
	draw_rect(Rect2(-26, -6, 52, 16), Color(0.14, 0.20, 0.18, 1.0), true)
	draw_rect(Rect2(-26, -6, 52, 6), Color(0.24, 0.33, 0.28, 1.0), true)
	# 碑身（正面 + 右侧暗面体现厚度）
	draw_rect(Rect2(-18, -66, 32, 62), Color(0.16, 0.22, 0.20, 1.0).lerp(stone_col, 0.32), true)
	draw_rect(Rect2(14, -62, 8, 58), Color(0.08, 0.13, 0.12, 1.0), true)
	draw_rect(Rect2(-18, -66, 32, 62), Color(0.62, 0.56, 0.36, 0.85), false, 1.4)
	# 顶缘斜面
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -66), Vector2(-10, -72), Vector2(22, -72), Vector2(14, -66)]), Color(0.26, 0.36, 0.32, 1.0))
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var sz: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		draw_string(font, Vector2(-2.0 - sz.x * 0.5, -28.0), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, rune_col)


func _draw_alchemy_altar(glow_a: float) -> void:
	# 八角石台立面
	draw_colored_polygon(_ellipse_pts(Vector2(0, 4), 32.0, 16.0), Color(0.13, 0.19, 0.17, 1.0))
	draw_rect(Rect2(-32, -16, 64, 20), Color(0.15, 0.21, 0.19, 1.0), true)
	draw_colored_polygon(_ellipse_pts(Vector2(0, -16), 32.0, 16.0), Color(0.23, 0.32, 0.27, 1.0))
	draw_arc(Vector2(0, -16), 21.0, 0.0, TAU, 28, Color(0.89, 0.74, 0.42, 0.75), 1.6, true)
	# 丹炉主体与微火
	draw_circle(Vector2(0, -28), 16.0, Color(0.26, 0.20, 0.14, 1.0))
	draw_arc(Vector2(0, -28), 16.0, 0.0, TAU, 24, Color(0.82, 0.62, 0.32, 0.9), 2.0, true)
	draw_circle(Vector2(0, -34), 7.0 + sin(_pulse) * 1.4, Color(0.95, 0.48, 0.22, clampf(glow_a + 0.2, 0.0, 1.0)))


func _draw_elder_npc() -> void:
	# 石座
	draw_colored_polygon(_ellipse_pts(Vector2(0, 4), 24.0, 12.0), Color(0.18, 0.27, 0.23, 1.0))
	# 长袍立体轮廓
	var robe: PackedVector2Array = PackedVector2Array([Vector2(-15, 2), Vector2(-10, -36), Vector2(10, -36), Vector2(15, 2)])
	draw_colored_polygon(robe, Color(0.15, 0.30, 0.26, 1.0))
	draw_polyline(PackedVector2Array([Vector2(-15, 2), Vector2(-10, -36), Vector2(10, -36), Vector2(15, 2), Vector2(-15, 2)]), Color(0.88, 0.74, 0.42, 0.85), 1.6)
	# 头部与发冠
	draw_circle(Vector2(0, -48), 11.0, Color(0.90, 0.82, 0.68, 1.0))
	draw_rect(Rect2(-6, -63, 12, 7), Color(0.14, 0.22, 0.20, 1.0), true)
	draw_rect(Rect2(-6, -63, 12, 7), Color(0.90, 0.76, 0.42, 0.9), false, 1.2)


func _ellipse_pts(center: Vector2, rx: float, ry: float, segs: int = 24) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(segs):
		var a: float = float(i) * TAU / float(segs)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
