class_name LowHpVignette
extends Control
## 低血量（< 30%）柔和红色边缘脉动警示层（自适应任意宽屏分辨率）。

var intensity: float = 0.0
var _pulse: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_hp_ratio(ratio: float) -> void:
	intensity = clampf((0.30 - ratio) / 0.30, 0.0, 1.0) if ratio < 0.30 else 0.0
	visible = intensity > 0.01


func _process(delta: float) -> void:
	if intensity > 0.01:
		_pulse += delta * 5.2
		queue_redraw()


func _draw() -> void:
	if intensity <= 0.01:
		return
	var a: float = intensity * (0.28 + 0.14 * sin(_pulse))
	var w: float = size.x
	var h: float = size.y
	var band: float = clampf(minf(w, h) * 0.09, 28.0, 72.0)
	var col: Color = Color(0.86, 0.14, 0.12, a)
	var steps: int = 3
	for i: int in range(steps):
		var t: float = 1.0 - float(i) / float(steps)
		var b: float = band * t
		var sc: Color = Color(col.r, col.g, col.b, a * (0.45 / float(steps)))
		draw_rect(Rect2(0, 0, w, b), sc, true)
		draw_rect(Rect2(0, h - b, w, b), sc, true)
		draw_rect(Rect2(0, b, b, h - b * 2.0), sc, true)
		draw_rect(Rect2(w - b, b, b, h - b * 2.0), sc, true)
