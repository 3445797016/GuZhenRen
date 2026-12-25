class_name LobbyMinimap
extends Control
## 营地大厅简洁小地图：标示庭院边界、玩家位置与各交互设施。

var bounds: Rect2 = Rect2(-540, -320, 1080, 640)
var player_pos: Vector2 = Vector2.ZERO
var facilities: Array[Dictionary] = [] # {pos: Vector2, kind: String, name: String}


func _init() -> void:
	custom_minimum_size = Vector2(176, 114)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_state(p_pos: Vector2, p_facilities: Array[Dictionary], p_bounds: Rect2) -> void:
	player_pos = p_pos
	facilities = p_facilities
	bounds = p_bounds
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.04, 0.09, 0.08, 0.86), true)
	draw_rect(rect, Color(0.54, 0.50, 0.31, 0.85), false, 1.5)

	var pad: float = 10.0
	var inner_w: float = maxf(10.0, size.x - pad * 2.0)
	var inner_h: float = maxf(10.0, size.y - pad * 2.0)

	for f: Dictionary in facilities:
		var wp: Vector2 = f["pos"] as Vector2
		var mp: Vector2 = _map_point(wp, pad, inner_w, inner_h)
		var kind: String = str(f.get("kind", "stele"))
		var col: Color = Color(0.38, 0.88, 0.72, 1.0)
		if kind == "gate":
			col = Color(0.95, 0.78, 0.32, 1.0)
		elif kind == "codex":
			col = Color(0.45, 0.82, 0.96, 1.0)
		elif kind == "alchemy":
			col = Color(0.94, 0.52, 0.28, 1.0)
		draw_circle(mp, 4.6 if kind == "gate" else 3.6, col)

	var pp: Vector2 = _map_point(player_pos, pad, inner_w, inner_h)
	draw_circle(pp, 4.5, Color(1.0, 1.0, 1.0, 0.98))
	draw_arc(pp, 6.2, 0.0, TAU, 16, Color(0.95, 0.82, 0.42, 0.9), 1.4, true)


func _map_point(wp: Vector2, pad: float, iw: float, ih: float) -> Vector2:
	var nx: float = clampf((wp.x - bounds.position.x) / maxf(1.0, bounds.size.x), 0.0, 1.0)
	var ny: float = clampf((wp.y - bounds.position.y) / maxf(1.0, bounds.size.y), 0.0, 1.0)
	return Vector2(pad + nx * iw, pad + ny * ih)
