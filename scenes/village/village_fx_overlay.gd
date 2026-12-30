class_name VillageFxOverlay
extends Control
## 古月山寨战斗反馈叠加层：3D 世界坐标投影飘字与低强度受击红闪（纯视觉，零孤儿节点）。

const MAX_POPUPS: int = 24
const OUTLINE_COL: Color = Color(0.03, 0.06, 0.05, 0.90)
const MOTE_COUNT: int = 26

var cam: Camera3D = null
var atmosphere_mode: String = ""
var atmosphere_enabled: bool = true
var _popups: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _hurt_flash: float = 0.0
var _font: Font = null
var _mote_time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_init_motes()


func _init_motes() -> void:
	_motes.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261231
	for i: int in range(MOTE_COUNT):
		_motes.append({
			"nx": rng.randf(),
			"ny": rng.randf(),
			"speed_x": rng.randf_range(0.008, 0.026),
			"speed_y": rng.randf_range(-0.022, 0.018),
			"phase": rng.randf_range(0.0, TAU),
			"radius": rng.randf_range(1.6, 4.2),
			"alpha": rng.randf_range(0.18, 0.48),
			"warm": i % 3 == 0,
		})


## 切换水墨氛围微尘模式（"" / "village" / "cavern" / "wild"）。
func set_atmosphere(mode: String) -> void:
	if atmosphere_mode == mode:
		return
	atmosphere_mode = mode
	if _motes.is_empty():
		_init_motes()
	queue_redraw()


## 返回当前活跃微尘数量（便于单元测试核验）。
func get_mote_count() -> int:
	if not atmosphere_enabled or atmosphere_mode.is_empty():
		return 0
	return _motes.size()


## 在 3D 世界坐标上方弹出一条描边浮字（支持暴击弹性放大与背面剔除）。
func spawn_world(world_pos: Vector3, text: String, color: Color = Color("fff6d9"), is_big: bool = false, duration: float = 0.72) -> void:
	if text.is_empty():
		return
	if _popups.size() >= MAX_POPUPS:
		_popups.pop_front()
	_popups.append({
		"pos": world_pos,
		"text": text,
		"color": color,
		"big": is_big,
		"age": 0.0,
		"dur": maxf(0.25, duration),
		"rise": 54.0 if is_big else 40.0,
		"drift_x": float((_popups.size() % 3) - 1) * 14.0,
	})
	queue_redraw()


## 触发轻度屏幕边缘受击红闪（0~1）。
func flash_hurt(strength: float = 0.55) -> void:
	_hurt_flash = maxf(_hurt_flash, clampf(strength, 0.0, 1.0))
	queue_redraw()


## 清空当前全部浮字与红闪（如打开弹窗或切换场景时调用）。
func clear_all() -> void:
	_popups.clear()
	_hurt_flash = 0.0
	queue_redraw()


## 返回当前活跃浮字数量（便于单元测试断言清理逻辑）。
func get_popup_count() -> int:
	return _popups.size()


## 推进飘字动画、微尘飘动与受击红闪（独立于 hitstop，确保画面流畅）。
func step(dt: float) -> void:
	var dirty: bool = false
	if atmosphere_enabled and not atmosphere_mode.is_empty() and not _motes.is_empty():
		_mote_time += dt
		for m: Dictionary in _motes:
			var nx: float = float(m["nx"]) + float(m["speed_x"]) * dt
			var ny: float = float(m["ny"]) + float(m["speed_y"]) * dt
			if atmosphere_mode == "wild":
				nx += 0.018 * dt
				ny += 0.008 * sin(_mote_time * 1.4 + float(m["phase"])) * dt
			elif atmosphere_mode == "cavern":
				ny -= 0.012 * dt
				nx += 0.006 * sin(_mote_time * 0.9 + float(m["phase"])) * dt
			else:
				ny += 0.009 * dt
				nx += 0.008 * sin(_mote_time * 1.1 + float(m["phase"])) * dt
			m["nx"] = fposmod(nx, 1.0)
			m["ny"] = fposmod(ny, 1.0)
		dirty = true
	if _hurt_flash > 0.0:
		_hurt_flash = maxf(0.0, _hurt_flash - dt * 2.6)
		dirty = true
	if not _popups.is_empty():
		dirty = true
		var kept: Array[Dictionary] = []
		for item: Dictionary in _popups:
			var next_age: float = float(item["age"]) + dt
			if next_age < float(item["dur"]):
				item["age"] = next_age
				kept.append(item)
		_popups = kept
	if dirty:
		queue_redraw()


func _process(delta: float) -> void:
	step(minf(delta, 0.08))


func _draw() -> void:
	if atmosphere_enabled and not atmosphere_mode.is_empty() and size.x > 1.0 and size.y > 1.0:
		var cool: Color = Color("99e9ce") if atmosphere_mode == "village" else (Color("67c7b4") if atmosphere_mode == "cavern" else Color("e4efd9"))
		var warm: Color = Color("f4d898") if atmosphere_mode == "village" else (Color("ff926b") if atmosphere_mode == "cavern" else Color("d8c599"))
		for m: Dictionary in _motes:
			var col: Color = warm if bool(m["warm"]) else cool
			var pulse: float = 0.72 + 0.28 * sin(_mote_time * 1.6 + float(m["phase"]))
			col.a = float(m["alpha"]) * pulse
			var p: Vector2 = Vector2(float(m["nx"]) * size.x, float(m["ny"]) * size.y)
			var r: float = float(m["radius"])
			if atmosphere_mode == "village" and bool(m["warm"]):
				draw_circle(p, r * 1.75, Color(col.r, col.g, col.b, col.a * 0.25))
			draw_circle(p, r, col)

	if _hurt_flash > 0.005:
		var a: float = _hurt_flash * 0.28
		var edge: float = 52.0
		draw_rect(Rect2(0, 0, size.x, edge), Color(0.85, 0.16, 0.12, a))
		draw_rect(Rect2(0, size.y - edge, size.x, edge), Color(0.85, 0.16, 0.12, a))
		draw_rect(Rect2(0, edge, edge, size.y - edge * 2.0), Color(0.85, 0.16, 0.12, a))
		draw_rect(Rect2(size.x - edge, edge, edge, size.y - edge * 2.0), Color(0.85, 0.16, 0.12, a))

	if cam == null or not is_instance_valid(cam) or _popups.is_empty():
		return
	var f: Font = _font if _font != null else ThemeDB.fallback_font
	for item: Dictionary in _popups:
		var wp: Vector3 = item["pos"] as Vector3
		if cam.is_position_behind(wp):
			continue
		var age: float = float(item["age"])
		var dur: float = float(item["dur"])
		var t: float = clampf(age / dur, 0.0, 1.0)
		var screen: Vector2 = cam.unproject_position(wp)
		screen.y -= float(item["rise"]) * (1.0 - pow(1.0 - t, 2.2))
		screen.x += float(item["drift_x"]) * t
		var is_big: bool = bool(item["big"])
		var base_px: int = 24 if is_big else 18
		var pop_scale: float = 1.0
		if t < 0.18:
			pop_scale = lerpf(1.42 if is_big else 1.22, 1.0, t / 0.18)
		var px: int = maxi(12, int(round(float(base_px) * pop_scale)))
		var alpha: float = 1.0 if t < 0.62 else clampf(1.0 - (t - 0.62) / 0.38, 0.0, 1.0)
		var col: Color = item["color"] as Color
		col.a = alpha
		var out_col: Color = OUTLINE_COL
		out_col.a = alpha * 0.92
		var txt: String = str(item["text"])
		var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var draw_pos: Vector2 = Vector2(screen.x - w * 0.5, screen.y)
		draw_string_outline(f, draw_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5 if is_big else 4, out_col)
		draw_string(f, draw_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
