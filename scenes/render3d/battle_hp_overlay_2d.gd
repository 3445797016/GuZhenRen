class_name BattleHpOverlay2D
extends Control
## 单 pass 屏幕投影 2D 血条与手动瞄准准星层（避免 128 个独立血条节点或 Label3D 开销）。

var _bars: Array[Dictionary] = [] # {pos: Vector2, w: float, h: float, ratio: float}
var _show_crosshair: bool = false
var _crosshair_pos: Vector2 = Vector2.ZERO


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_bars(bars: Array[Dictionary], show_crosshair: bool = false, crosshair_pos: Vector2 = Vector2.ZERO) -> void:
	_bars = bars
	_show_crosshair = show_crosshair
	_crosshair_pos = crosshair_pos
	queue_redraw()


func _draw() -> void:
	for b: Dictionary in _bars:
		var sp: Vector2 = b["pos"] as Vector2
		var bw: float = float(b["w"])
		var bh: float = float(b["h"])
		var ratio: float = clampf(float(b["ratio"]), 0.0, 1.0)
		var rect: Rect2 = Rect2(sp - Vector2(bw * 0.5, bh), Vector2(bw, bh))
		draw_rect(rect, Color(0.06, 0.04, 0.04, 0.90), true)
		draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), Vector2((bw - 2.0) * ratio, maxf(1.0, bh - 2.0))), Color(0.95, 0.24, 0.20, 1.0), true)
	if _show_crosshair:
		draw_arc(_crosshair_pos, 10.0, 0.0, TAU, 20, Color(0.96, 0.86, 0.48, 0.85), 1.6, true)
		draw_circle(_crosshair_pos, 2.2, Color(0.96, 0.86, 0.48, 0.95))
