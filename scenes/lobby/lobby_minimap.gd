class_name LobbyMinimap
extends Control
## 营地大厅精致小地图：石砖庭院矩形边框、南北引道十字暗线、设施缩写标签与玩家金点。

var bounds: Rect2 = Rect2(-540, -320, 1080, 640)
var player_pos: Vector2 = Vector2.ZERO
var facilities: Array[Dictionary] = [] # {pos: Vector2, kind: String, name: String}


func _init() -> void:
	custom_minimum_size = Vector2(188, 122)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_state(p_pos: Vector2, p_facilities: Array[Dictionary], p_bounds: Rect2) -> void:
	player_pos = p_pos
	facilities = p_facilities
	bounds = p_bounds
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.035, 0.075, 0.068, 0.92), true)
	draw_rect(rect, Color(0.62, 0.54, 0.32, 0.90), false, 1.5)

	var pad_x: float = 12.0
	var pad_y: float = 12.0
	var inner_rect: Rect2 = Rect2(pad_x, pad_y, maxf(10.0, size.x - pad_x * 2.0), maxf(10.0, size.y - pad_y * 2.0))
	# 石砖庭院矩形台基轮廓
	draw_rect(inner_rect, Color(0.08, 0.15, 0.13, 0.95), true)
	draw_rect(inner_rect, Color(0.42, 0.46, 0.33, 0.72), false, 1.2)
	# 中心十字暗线与中央阵纹提示
	var cx: float = inner_rect.get_center().x
	var cy: float = inner_rect.get_center().y
	draw_line(Vector2(cx, inner_rect.position.y + 4.0), Vector2(cx, inner_rect.end.y - 4.0), Color(0.38, 0.44, 0.32, 0.34), 1.0)
	draw_line(Vector2(inner_rect.position.x + 6.0, cy), Vector2(inner_rect.end.x - 6.0, cy), Color(0.38, 0.44, 0.32, 0.24), 1.0)
	draw_arc(Vector2(cx, cy + 8.0), 13.0, 0.0, TAU, 24, Color(0.64, 0.58, 0.36, 0.38), 1.0, true)

	# 设施点位与缩写字标
	var font: Font = ThemeDB.fallback_font
	for f: Dictionary in facilities:
		var wp: Vector2 = f["pos"] as Vector2
		var mp: Vector2 = _map_point(wp, inner_rect)
		var kind: String = str(f.get("kind", "stele"))
		var col: Color = Color(0.38, 0.88, 0.72, 1.0)
		var tag: String = "老"
		if kind == "gate":
			col = Color(0.96, 0.78, 0.32, 1.0)
			tag = "门"
		elif kind == "codex":
			col = Color(0.45, 0.86, 0.98, 1.0)
			tag = "鉴"
		elif kind == "heart":
			col = Color(0.92, 0.80, 0.42, 1.0)
			tag = "心"
		elif kind == "alchemy":
			col = Color(0.94, 0.52, 0.28, 1.0)
			tag = "炉"
		draw_circle(mp, 5.2 if kind == "gate" else 4.0, col)
		draw_arc(mp, 6.2 if kind == "gate" else 4.9, 0.0, TAU, 16, Color(0.04, 0.08, 0.07, 0.85), 1.0, true)
		if font != null:
			var tsz: Vector2 = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
			var ty: float = mp.y + 15.0 if kind == "gate" else mp.y - 7.0
			draw_string(font, Vector2(mp.x - tsz.x * 0.5, ty), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.94, 0.92, 0.82, 0.92))

	# 玩家位置
	var pp: Vector2 = _map_point(player_pos, inner_rect)
	draw_circle(pp, 4.4, Color(1.0, 1.0, 1.0, 0.98))
	draw_arc(pp, 6.4, 0.0, TAU, 16, Color(0.95, 0.82, 0.42, 0.96), 1.5, true)


func _map_point(wp: Vector2, inner: Rect2) -> Vector2:
	var nx: float = clampf((wp.x - bounds.position.x) / maxf(1.0, bounds.size.x), 0.0, 1.0)
	var ny: float = clampf((wp.y - bounds.position.y) / maxf(1.0, bounds.size.y), 0.0, 1.0)
	return Vector2(inner.position.x + nx * inner.size.x, inner.position.y + ny * inner.size.y)
