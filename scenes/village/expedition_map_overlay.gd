class_name VillageExpeditionOverlay
extends Control
## 南疆舆图与出寨远行面板：嵌入古月山寨统一体验，共用元石、日历、蛊虫口粮与 3D 兽潮历练。

signal closed
signal switch_to_village_map
signal beast_tide_requested(chapter_id: String)
signal state_changed(toast_message: String)

const MAP_BG: Texture2D = preload("res://assets/art/map_bg.png")

var _exp: VillageExpedition = null
var _walk: VillageWalk = null
var _selected_id: String = VillageExpedition.HOME_ID

var _map_canvas: Control = null
var _node_btns: Dictionary = {}
var _preview_tex: TextureRect = null
var _loc_title: Label = null
var _loc_desc: Label = null
var _route_lbl: Label = null
var _status_lbl: Label = null
var _travel_btn: Button = null
var _explore_btn: Button = null
var _beast_btn: Button = null
var _return_btn: Button = null
var _log_lbl: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


## 打开南疆舆图面板并刷新节点、最短路线与当前位置。
func open(expedition: VillageExpedition, walk: VillageWalk) -> void:
	_exp = expedition
	_walk = walk
	_selected_id = _exp.current_location_id if _exp != null else VillageExpedition.HOME_ID
	visible = true
	_rebuild_nodes()
	_refresh_detail()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.05, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(1148, 650)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.06, 0.13, 0.11, 0.98), UiTheme.BORDER_GOLD, 18, 14, 2, 10))
	center.add_child(card)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	card.add_child(root_v)

	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root_v.add_child(head)

	var title: Label = Label.new()
	title.text = "南疆舆图 · 出寨远行"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	head.add_child(title)

	var tab_v: Button = Button.new()
	tab_v.text = "切回古月山寨舆图"
	tab_v.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		visible = false
		switch_to_village_map.emit()
	)
	head.add_child(tab_v)

	var close_btn: Button = Button.new()
	close_btn.text = "关闭 (M)"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		visible = false
		closed.emit()
	)
	head.add_child(close_btn)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("99e9ce"))
	root_v.add_child(_status_lbl)

	var body_h: HBoxContainer = HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 14)
	root_v.add_child(body_h)

	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.04, 0.08, 0.07, 1.0), UiTheme.BORDER_BRONZE, 4, 4, 1, 6))
	body_h.add_child(map_frame)

	_map_canvas = Control.new()
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.clip_contents = true
	_map_canvas.draw.connect(_draw_map_canvas)
	map_frame.add_child(_map_canvas)

	var right_card: PanelContainer = PanelContainer.new()
	right_card.custom_minimum_size = Vector2(360, 0)
	right_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.09, 0.96), UiTheme.BORDER_BRONZE_DIM, 14, 12, 1, 8))
	body_h.add_child(right_card)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_card.add_child(rv)

	_preview_tex = TextureRect.new()
	_preview_tex.custom_minimum_size = Vector2(330, 128)
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rv.add_child(_preview_tex)

	_loc_title = Label.new()
	_loc_title.add_theme_font_size_override("font_size", 20)
	_loc_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	rv.add_child(_loc_title)

	_loc_desc = Label.new()
	_loc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loc_desc.add_theme_font_size_override("font_size", 13)
	_loc_desc.add_theme_color_override("font_color", Color("e8e0cc"))
	rv.add_child(_loc_desc)

	_route_lbl = Label.new()
	_route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route_lbl.add_theme_font_size_override("font_size", 13)
	_route_lbl.add_theme_color_override("font_color", Color("99e9ce"))
	rv.add_child(_route_lbl)

	_travel_btn = _make_action_btn("沿最短路线赶往此处", true)
	_travel_btn.pressed.connect(_on_travel_pressed)
	rv.add_child(_travel_btn)

	_explore_btn = _make_action_btn("在此地探索采集（耗 1 日）", false)
	_explore_btn.pressed.connect(_on_explore_pressed)
	rv.add_child(_explore_btn)

	_beast_btn = _make_action_btn("迎战周边兽潮（3D 实战历练）", false)
	_beast_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		var ch_id: String = _exp.suggested_chapter_id() if _exp != null else "ch_qingmao"
		visible = false
		beast_tide_requested.emit(ch_id)
	)
	rv.add_child(_beast_btn)

	_return_btn = _make_action_btn("返回古月山寨（步入 2.5D 村落）", false)
	_return_btn.pressed.connect(_on_return_home_pressed)
	rv.add_child(_return_btn)

	_log_lbl = Label.new()
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_lbl.add_theme_font_size_override("font_size", 12)
	_log_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	rv.add_child(_log_lbl)


func _make_action_btn(txt: String, highlight: bool) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 36)
	var border: Color = UiTheme.BORDER_GOLD if highlight else UiTheme.BORDER_BRONZE
	b.add_theme_stylebox_override("normal", UiTheme.make_panel_style(Color(0.10, 0.20, 0.17, 0.96), border, 12, 6, 1, 6))
	b.add_theme_stylebox_override("hover", UiTheme.make_panel_style(Color(0.16, 0.30, 0.26, 0.98), UiTheme.BORDER_GOLD, 12, 6, 2, 6))
	return b


func _rebuild_nodes() -> void:
	for c: Node in _map_canvas.get_children():
		c.queue_free()
	_node_btns.clear()
	if _exp == null or _exp.tables == null:
		return
	for lid: String in _exp.get_location_ids():
		var loc: LocationDef = _exp.tables.get_location(lid)
		if loc == null:
			continue
		var disc: bool = _exp.is_discovered(lid)
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(106, 34)
		b.anchor_left = clampf(loc.map_pos.x, 0.08, 0.90)
		b.anchor_top = clampf(loc.map_pos.y, 0.08, 0.90)
		b.anchor_right = b.anchor_left
		b.anchor_bottom = b.anchor_top
		b.offset_left = -53.0
		b.offset_top = -17.0
		b.offset_right = 53.0
		b.offset_bottom = 17.0
		var tag: String = "【当前】" if lid == _exp.current_location_id else ""
		b.text = (tag + loc.name) if disc else "？？？"
		b.disabled = not disc
		var captured_id: String = lid
		b.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			_selected_id = captured_id
			_refresh_detail()
		)
		_map_canvas.add_child(b)
		_node_btns[lid] = b
	_map_canvas.queue_redraw()


func _draw_map_canvas() -> void:
	var sz: Vector2 = _map_canvas.size
	if sz.x <= 4.0 or sz.y <= 4.0:
		return
	_map_canvas.draw_texture_rect(MAP_BG, Rect2(Vector2.ZERO, sz), false, Color(0.85, 0.92, 0.88, 0.92))
	if _exp == null or _exp.tables == null:
		return
	var route: Dictionary = _exp.plan_route(_selected_id)
	var route_stops: Array = route.get("stops", []) as Array
	for lid: String in _exp.get_location_ids():
		if not _exp.is_discovered(lid):
			continue
		var loc: LocationDef = _exp.tables.get_location(lid)
		var p1: Vector2 = Vector2(clampf(loc.map_pos.x, 0.08, 0.90) * sz.x, clampf(loc.map_pos.y, 0.08, 0.90) * sz.y)
		for edge: LocationDef.EdgeDef in loc.neighbors:
			if not _exp.is_discovered(edge.location_id) or lid > edge.location_id:
				continue
			var dst: LocationDef = _exp.tables.get_location(edge.location_id)
			if dst == null:
				continue
			var p2: Vector2 = Vector2(clampf(dst.map_pos.x, 0.08, 0.90) * sz.x, clampf(dst.map_pos.y, 0.08, 0.90) * sz.y)
			_map_canvas.draw_line(p1, p2, Color("ab916388"), 2.5, true)
	if route_stops.size() >= 2:
		for i: int in range(route_stops.size() - 1):
			var a: LocationDef = _exp.tables.get_location(str(route_stops[i]))
			var b: LocationDef = _exp.tables.get_location(str(route_stops[i + 1]))
			if a != null and b != null:
				var p1: Vector2 = Vector2(clampf(a.map_pos.x, 0.08, 0.90) * sz.x, clampf(a.map_pos.y, 0.08, 0.90) * sz.y)
				var p2: Vector2 = Vector2(clampf(b.map_pos.x, 0.08, 0.90) * sz.x, clampf(b.map_pos.y, 0.08, 0.90) * sz.y)
				_map_canvas.draw_line(p1, p2, Color("ffda8e"), 4.2, true)


func _refresh_detail() -> void:
	if _exp == null or _exp.tables == null:
		return
	var cur_loc: LocationDef = _exp.tables.get_location(_exp.current_location_id)
	var sel_loc: LocationDef = _exp.tables.get_location(_selected_id)
	var day_now: int = _walk.practice.day if _walk != null else 1
	var stones_now: int = _walk.stones if _walk != null else 0
	_status_lbl.text = "当前所在：%s  |  第 %d 日  |  元石 %d  |  已探南疆地点 %d / %d" % [
		cur_loc.name if cur_loc != null else _exp.current_location_id,
		day_now,
		stones_now,
		_exp.discovered_locations.size(),
		_exp.tables.locations.size(),
	]

	for lid: String in _node_btns:
		var btn: Button = _node_btns[lid] as Button
		var loc: LocationDef = _exp.tables.get_location(lid)
		var disc: bool = _exp.is_discovered(lid)
		btn.disabled = not disc
		btn.text = (("● " if lid == _exp.current_location_id else "") + loc.name) if disc else "？？？"
		var is_sel: bool = lid == _selected_id
		var is_cur: bool = lid == _exp.current_location_id
		var border: Color = UiTheme.BORDER_GOLD if is_sel else (Color("99e9ce") if is_cur else UiTheme.BORDER_BRONZE_DIM)
		var bg: Color = Color(0.18, 0.34, 0.28, 0.96) if is_sel else Color(0.08, 0.16, 0.14, 0.92)
		btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(bg, border, 8, 4, 2 if is_sel else 1, 6))

	if sel_loc != null:
		var img_path: String = "res://assets/art/local_maps/%s.png" % sel_loc.id
		_preview_tex.texture = load(img_path) as Texture2D if ResourceLoader.exists(img_path) else MAP_BG
		_loc_title.text = "%s（危度 %d）" % [sel_loc.name, sel_loc.danger_level]
		_loc_desc.text = sel_loc.description
		var route: Dictionary = _exp.plan_route(_selected_id)
		if _selected_id == _exp.current_location_id:
			_route_lbl.text = "当前正身处此地。"
			_travel_btn.disabled = true
			_travel_btn.text = "已身处此地"
		elif bool(route["ok"]):
			var names: Array[String] = []
			for sid: Variant in route["stops"] as Array:
				var ld: LocationDef = _exp.tables.get_location(str(sid))
				names.append(ld.name if ld != null else str(sid))
			_route_lbl.text = "最短路线：%s（共 %d 日）" % [" → ".join(names), int(route["total_days"])]
			_travel_btn.disabled = false
			_travel_btn.text = "赶往 %s（耗 %d 日）" % [sel_loc.name, int(route["total_days"])]
		else:
			_route_lbl.text = "该地尚未探明道路。"
			_travel_btn.disabled = true
			_travel_btn.text = "路线未明"

	_explore_btn.disabled = _exp.current_location_id == VillageExpedition.HOME_ID
	_beast_btn.disabled = _walk == null or not _walk.passed()
	_return_btn.text = "回到 2.5D 古月山寨" if _exp.current_location_id == VillageExpedition.HOME_ID else "折返古月山寨"

	var lines: Array[String] = _exp.expedition_log.slice(maxi(0, _exp.expedition_log.size() - 4))
	_log_lbl.text = "远行手记：\n" + ("\n".join(lines) if not lines.is_empty() else "可由南寨门出山，探访冷溪滩、废窑坡、碎石墟等南疆诸地。")
	_map_canvas.queue_redraw()


func _on_travel_pressed() -> void:
	AudioManager.play("ui_click")
	var res: Dictionary = _exp.travel_to(_selected_id, _walk)
	state_changed.emit(str(res.get("message", "")))
	_refresh_detail()


func _on_explore_pressed() -> void:
	AudioManager.play("pickup_xp")
	var res: Dictionary = _exp.explore_here(_walk, GameState.meta)
	if bool(res.get("found_secret", false)):
		SaveManager.save_meta(GameState.meta)
		_rebuild_nodes()
	state_changed.emit(str(res.get("message", "")))
	_refresh_detail()


func _on_return_home_pressed() -> void:
	AudioManager.play("ui_click")
	if _exp.current_location_id != VillageExpedition.HOME_ID:
		var res: Dictionary = _exp.travel_to(VillageExpedition.HOME_ID, _walk)
		state_changed.emit(str(res.get("message", "")))
	visible = false
	closed.emit()
