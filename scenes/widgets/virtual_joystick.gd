class_name TouchJoystick
extends Control
## 双端虚拟摇杆组件（支持移动端多点触控与 PC 鼠标拖拽，供战斗与 Phase 3 大厅复用）。

signal direction_changed(direction: Vector2)

@export var max_radius: float = 48.0
@export var deadzone: float = 0.12

var output_vector: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _mouse_dragging: bool = false
var _knob_offset: Vector2 = Vector2.ZERO


func _init() -> void:
	custom_minimum_size = Vector2(146, 146)
	mouse_filter = Control.MOUSE_FILTER_STOP


func get_vector() -> Vector2:
	return output_vector


func reset() -> void:
	_touch_index = -1
	_mouse_dragging = false
	_knob_offset = Vector2.ZERO
	if output_vector != Vector2.ZERO:
		output_vector = Vector2.ZERO
		direction_changed.emit(output_vector)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var center: Vector2 = size * 0.5
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed and _touch_index == -1:
			_touch_index = te.index
			_update_knob(te.position - center)
			accept_event()
		elif not te.pressed and te.index == _touch_index:
			reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		if de.index == _touch_index:
			_update_knob(de.position - center)
			accept_event()
	elif event is InputEventMouseButton:
		var me: InputEventMouseButton = event as InputEventMouseButton
		if me.button_index == MOUSE_BUTTON_LEFT:
			if me.pressed:
				_mouse_dragging = true
				_update_knob(me.position - center)
				accept_event()
			elif _mouse_dragging:
				reset()
				accept_event()
	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_update_knob(mm.position - center)
		accept_event()


func _update_knob(raw_offset: Vector2) -> void:
	var r: float = maxf(16.0, max_radius)
	if raw_offset.length() > r:
		_knob_offset = raw_offset.normalized() * r
	else:
		_knob_offset = raw_offset
	var norm: Vector2 = _knob_offset / r
	if norm.length() < deadzone:
		output_vector = Vector2.ZERO
	else:
		output_vector = norm
	direction_changed.emit(output_vector)
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var max_fit: float = maxf(24.0, minf(size.x, size.y) * 0.5 - 4.0)
	var base_r: float = minf(max_radius + 14.0, max_fit)
	# 外底盘（暗绿半透明 + 铜金细边）
	draw_circle(c, base_r, Color(0.04, 0.09, 0.08, 0.58))
	draw_arc(c, base_r, 0.0, TAU, 48, Color(0.54, 0.50, 0.31, 0.72), 2.0, true)
	draw_arc(c, base_r * 0.55, 0.0, TAU, 36, Color(0.32, 0.52, 0.43, 0.35), 1.2, true)
	# 四个方向刻痕
	for ang_deg: float in [0.0, 90.0, 180.0, 270.0]:
		var a: float = deg_to_rad(ang_deg)
		var dir: Vector2 = Vector2(cos(a), sin(a))
		draw_line(c + dir * (base_r - 9.0), c + dir * (base_r - 3.0), Color(0.89, 0.74, 0.42, 0.6), 2.0, true)
	# 摇杆圆钮
	var knob_pos: Vector2 = c + _knob_offset
	draw_circle(knob_pos + Vector2(0, 2), 22.0, Color(0.0, 0.0, 0.0, 0.38))
	draw_circle(knob_pos, 21.0, Color(0.14, 0.28, 0.23, 0.92))
	draw_arc(knob_pos, 21.0, 0.0, TAU, 32, Color(0.89, 0.74, 0.42, 0.92), 2.0, true)
	draw_circle(knob_pos, 6.0, Color(0.89, 0.74, 0.42, 0.75))
