class_name NodeMapView
extends Control
## 水墨节点地图视图：总览舆图与局部详图双层切换，圆形印记节点、金色虚线商道与古风罗盘。

signal location_selected(location_id: String)
signal travel_requested(location_id: String)
signal quick_action_requested(action_id: String)

const MAP_BG_PATH: String = "res://assets/art/map_bg.png"
const SEAL_SIZE: float = 42.0
const LABEL_WIDTH: float = 122.0

var _buttons: Dictionary = {}
var _labels: Dictionary = {}
var _edges: Array[Dictionary] = []
var _world: WorldState = null
var _bg_tex: Texture2D = null
var _local_map: LocalMapView = null
var _hint_label: Label = null
var _route: TravelRoute = TravelRoute.new()
var _target_pin: String = ""


func _ready() -> void:
	clip_contents = true
	if ResourceLoader.exists(MAP_BG_PATH):
		_bg_tex = load(MAP_BG_PATH) as Texture2D
	_ensure_overlays()
	resized.connect(_on_resized)


func _ensure_overlays() -> void:
	if _hint_label == null:
		_hint_label = Label.new()
		_hint_label.text = UiTexts.MAP_HINT
		_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hint_label.add_theme_font_size_override("font_size", 12)
		_hint_label.add_theme_color_override("font_color", UiTheme.MAP_NODE_CUR_TEXT)
		_hint_label.add_theme_stylebox_override("normal", _make_caption_pill())
		_hint_label.position = Vector2(12.0, 10.0)
		add_child(_hint_label)
	if _local_map == null:
		_local_map = LocalMapView.new()
		_local_map.set_anchors_preset(Control.PRESET_FULL_RECT)
		_local_map.back_requested.connect(close_local_map)
		_local_map.travel_requested.connect(func(loc_id: String) -> void: travel_requested.emit(loc_id))
		_local_map.quick_action_requested.connect(func(act_id: String) -> void: quick_action_requested.emit(act_id))
		add_child(_local_map)


func _unhandled_input(event: InputEvent) -> void:
	if is_showing_detail() and event.is_action_pressed("ui_cancel"):
		close_local_map()
		get_viewport().set_input_as_handled()


func _on_resized() -> void:
	_layout_buttons()
	queue_redraw()


## 打开指定地点的局部详图视图。
func open_local_map(loc_id: String) -> bool:
	_ensure_overlays()
	if _world == null:
		return false
	if not _local_map.open_location(_world, loc_id):
		return false
	if not _target_pin.is_empty() and not _route.stops.is_empty() and loc_id == _route.stops.back():
		_local_map.select_landmark_by_id(_target_pin)
	_set_overview_nodes_visible(false)
	_hint_label.visible = false
	_local_map.move_to_front()
	queue_redraw()
	return true


## 返回南疆/古月山寨总览舆图。
func close_local_map() -> void:
	if _local_map != null:
		_local_map.visible = false
	_set_overview_nodes_visible(true)
	if _hint_label != null:
		_hint_label.visible = true
	queue_redraw()


func is_showing_detail() -> bool:
	return _local_map != null and _local_map.visible


func get_detail_location_id() -> String:
	return _local_map.get_location_id() if _local_map != null else ""


func get_local_map_view() -> LocalMapView:
	_ensure_overlays()
	return _local_map


func get_node_button(loc_id: String) -> Button:
	return _buttons.get(loc_id, null) as Button


func _set_overview_nodes_visible(show_nodes: bool) -> void:
	for loc_id_v: Variant in _buttons.keys():
		var lid: String = str(loc_id_v)
		var disc: bool = _world != null and _world.is_location_discovered(lid)
		(_buttons[lid] as Button).visible = show_nodes and disc
		if _labels.has(lid):
			(_labels[lid] as Label).visible = show_nodes and disc


## 根据当前世界状态刷新节点地图。
func refresh(world: WorldState, route: TravelRoute = null, target_pin: String = "") -> void:
	_ensure_overlays()
	_world = world
	_edges.clear()
	_route = route if route != null else TravelRoute.new()
	_target_pin = target_pin
	_hint_label.text = UiTexts.MAP_HINT
	if world != null and _route.stops.size() > 1:
		_hint_label.text = UiTexts.format_route(_route, world.ctx.tables).replace("\n", "   |   ")
	if world == null:
		return
	var cur_id: String = world.player.location_id
	var cur_loc: LocationDef = world.ctx.tables.get_location(cur_id)
	var neighbor_days: Dictionary = {}
	if cur_loc != null:
		for e: LocationDef.EdgeDef in cur_loc.neighbors:
			neighbor_days[e.location_id] = e.days

	var seen_edges: Dictionary = {}
	for loc: LocationDef in world.ctx.tables.get_all_locations():
		if not _buttons.has(loc.id):
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(SEAL_SIZE, SEAL_SIZE)
			btn.size = Vector2(SEAL_SIZE, SEAL_SIZE)
			btn.add_theme_font_size_override("font_size", 18)
			var loc_id_copy: String = loc.id
			btn.pressed.connect(func() -> void:
				open_local_map(loc_id_copy)
				location_selected.emit(loc_id_copy)
			)
			add_child(btn)
			_buttons[loc.id] = btn

			var cap: Label = Label.new()
			cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cap.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cap.add_theme_font_size_override("font_size", 12)
			cap.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
			cap.add_theme_constant_override("shadow_offset_x", 1)
			cap.add_theme_constant_override("shadow_offset_y", 1)
			cap.add_theme_stylebox_override("normal", _make_caption_pill())
			add_child(cap)
			_labels[loc.id] = cap

		var b: Button = _buttons[loc.id] as Button
		var lbl: Label = _labels[loc.id] as Label
		var discovered: bool = world.is_location_discovered(loc.id)
		var show_now: bool = discovered and not is_showing_detail()
		b.visible = show_now
		lbl.visible = show_now
		if not discovered:
			continue

		var glyph: String = loc.name.substr(0, 1) if not loc.name.is_empty() else "地"
		b.text = glyph
		b.modulate = Color.WHITE
		# 所有已发现地点均可点击进入详细地图；是否在详图内启程则由相邻关系判定。
		b.disabled = false
		if loc.id == cur_id:
			lbl.text = "◆ %s [当前]" % loc.name
			lbl.add_theme_color_override("font_color", UiTheme.MAP_NODE_CUR_TEXT)
			_apply_seal_style(
				b,
				Color(0.24, 0.16, 0.07, 1.0),
				Color(0.32, 0.22, 0.10, 1.0),
				UiTheme.BORDER_GOLD,
				UiTheme.MAP_NODE_CUR_TEXT,
				3,
				UiTheme.MAP_NODE_CUR_TEXT
			)
		elif neighbor_days.has(loc.id):
			lbl.text = "%s (%d天·危%d)" % [loc.name, int(neighbor_days[loc.id]), loc.danger_level]
			lbl.add_theme_color_override("font_color", UiTheme.MAP_NODE_ADJ_TEXT)
			_apply_seal_style(
				b,
				Color(0.08, 0.17, 0.19, 1.0),
				Color(0.14, 0.27, 0.30, 1.0),
				Color(0.49, 0.80, 0.90, 1.0),
				UiTheme.BORDER_GOLD,
				2,
				UiTheme.MAP_NODE_ADJ_TEXT
			)
		else:
			lbl.text = "%s (危%d)" % [loc.name, loc.danger_level]
			lbl.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
			var is_high_danger: bool = loc.danger_level >= 3
			_apply_seal_style(
				b,
				Color(0.14, 0.09, 0.09, 1.0) if is_high_danger else Color(0.09, 0.12, 0.13, 1.0),
				Color(0.22, 0.13, 0.12, 1.0) if is_high_danger else Color(0.16, 0.21, 0.23, 1.0),
				Color(0.75, 0.28, 0.24, 1.0) if is_high_danger else Color(0.56, 0.46, 0.28, 0.9),
				UiTheme.BORDER_GOLD,
				2,
				Color(0.95, 0.72, 0.68, 1.0) if is_high_danger else UiTheme.MAP_NODE_FAR_TEXT
			)

		for edge: LocationDef.EdgeDef in loc.neighbors:
			if not world.is_location_discovered(edge.location_id):
				continue
			var key: String = "%s|%s" % [loc.id, edge.location_id] if loc.id < edge.location_id else "%s|%s" % [edge.location_id, loc.id]
			if seen_edges.has(key):
				continue
			seen_edges[key] = true
			_edges.append({"a": loc.id, "b": edge.location_id})
	if _local_map != null and _local_map.visible:
		_local_map.refresh_state(world)
		_local_map.move_to_front()
	_layout_buttons()
	queue_redraw()


func _make_caption_pill() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.09, 0.84)
	sb.border_color = Color(0.56, 0.46, 0.28, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 2.0
	return sb


func _apply_seal_style(
	btn: Button,
	bg: Color,
	hover_bg: Color,
	border: Color,
	hover_border: Color,
	border_w: int,
	text_color: Color
) -> void:
	var r: int = int(SEAL_SIZE * 0.5)
	var norm_sb: StyleBoxFlat = _make_circle_style(bg, border, border_w, r)
	var hover_sb: StyleBoxFlat = _make_circle_style(hover_bg, hover_border, border_w + 1, r)
	var press_sb: StyleBoxFlat = _make_circle_style(bg.darkened(0.2), hover_border, border_w, r)
	btn.add_theme_stylebox_override("normal", norm_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)
	btn.add_theme_stylebox_override("disabled", norm_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", UiTheme.TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", UiTheme.TEXT_GOLD)
	btn.add_theme_color_override("font_disabled_color", text_color)


func _make_circle_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	return sb


func _layout_buttons() -> void:
	if _world == null:
		return
	var pad_x: float = 54.0
	var pad_y: float = 34.0
	var usable_w: float = maxf(100.0, size.x - pad_x * 2.0)
	var usable_h: float = maxf(100.0, size.y - pad_y * 2.0)
	for loc: LocationDef in _world.ctx.tables.get_all_locations():
		if not _buttons.has(loc.id):
			continue
		var btn: Button = _buttons[loc.id] as Button
		var lbl: Label = _labels[loc.id] as Label
		btn.size = Vector2(SEAL_SIZE, SEAL_SIZE)
		var cx: float = pad_x + loc.map_pos.x * usable_w
		var cy: float = pad_y + loc.map_pos.y * usable_h
		var px: float = clampf(cx - SEAL_SIZE * 0.5, 8.0, maxf(8.0, size.x - SEAL_SIZE - 8.0))
		var py: float = clampf(cy - SEAL_SIZE * 0.5, 8.0, maxf(8.0, size.y - SEAL_SIZE - 26.0))
		btn.position = Vector2(px, py)
		var lcx: float = btn.position.x + SEAL_SIZE * 0.5
		lbl.size = Vector2(LABEL_WIDTH, 20.0)
		lbl.position = Vector2(
			clampf(lcx - LABEL_WIDTH * 0.5, 4.0, maxf(4.0, size.x - LABEL_WIDTH - 4.0)),
			btn.position.y + SEAL_SIZE + 4.0
		)


func _draw() -> void:
	if is_showing_detail():
		return
	var bg_rect: Rect2 = Rect2(Vector2.ZERO, size)
	if _bg_tex != null:
		_draw_bg_cover(bg_rect)
	else:
		draw_rect(bg_rect, UiTheme.BG_INK)
	# 细微暗角与古铜双边框
	draw_rect(bg_rect.grow(-0.5), UiTheme.BORDER_BRONZE, false, 1.5)
	draw_rect(bg_rect.grow(-4.0), Color(0.89, 0.74, 0.42, 0.25), false, 1.0)
	_draw_compass_rose(Vector2(44.0, size.y - 44.0), 26.0)
	if _world == null:
		return
	# 虚线商道与阴影连线
	for edge: Dictionary in _edges:
		var a_id: String = str(edge["a"])
		var b_id: String = str(edge["b"])
		if not _buttons.has(a_id) or not _buttons.has(b_id):
			continue
		var ba: Button = _buttons[a_id] as Button
		var bb: Button = _buttons[b_id] as Button
		var pa: Vector2 = ba.position + ba.size * 0.5
		var pb: Vector2 = bb.position + bb.size * 0.5
		var is_adj: bool = a_id == _world.player.location_id or b_id == _world.player.location_id
		draw_line(pa, pb, Color(0.02, 0.03, 0.04, 0.72), 4.5 if is_adj else 3.0, true)
		var line_color: Color = Color(0.93, 0.80, 0.45, 0.96) if is_adj else Color(0.82, 0.68, 0.36, 0.55)
		draw_dashed_line(pa, pb, line_color, 2.2 if is_adj else 1.5, 7.0, true)
	_draw_route()
	# 当前所在地点同心金晕（画在圆形印记下方）
	var cur_id: String = _world.player.location_id
	if _buttons.has(cur_id):
		var cur_btn: Button = _buttons[cur_id] as Button
		if cur_btn.visible:
			var center: Vector2 = cur_btn.position + cur_btn.size * 0.5
			draw_circle(center, 34.0, Color(0.93, 0.76, 0.34, 0.16))
			draw_arc(center, 30.0, 0.0, TAU, 40, Color(0.93, 0.76, 0.34, 0.58), 1.6, true)
			draw_arc(center, 38.0, 0.0, TAU, 40, Color(0.93, 0.76, 0.34, 0.28), 1.1, true)


# 青玉色实线及箭头指示方向，终点以金色外圈标出。
func _draw_route() -> void:
	for i: int in range(1, _route.stops.size()):
		var start: Vector2 = get_node_button(_route.stops[i - 1]).get_rect().get_center()
		var end: Vector2 = get_node_button(_route.stops[i]).get_rect().get_center()
		var mid: Vector2 = start.lerp(end, 0.5)
		# 避开附近印记下方的地名牌，优先向较低的端点偏移。
		for label: Label in _labels.values():
			if label.visible and label.get_rect().grow(10.0).has_point(mid):
				mid = start.lerp(end, 0.7 if end.y > start.y else 0.3)
				break
		var dir: Vector2 = start.direction_to(end)
		var jade: Color = Color("91f4ce")
		draw_line(start, end, UiTheme.BG_INK, 7.0, true)
		draw_line(start, end, jade, 3.0, true)
		var wing: Vector2 = dir.orthogonal() * 6.0
		draw_colored_polygon(PackedVector2Array([mid + dir * 9.0, mid - dir * 5.0 + wing, mid - dir * 5.0 - wing]), jade)
		var ring: Color = UiTheme.TEXT_GOLD if i == _route.stops.size() - 1 else jade
		draw_arc(end, SEAL_SIZE * 0.5 + 4.0, 0.0, TAU, 48, ring, 2.5, true)


func _draw_compass_rose(center: Vector2, r: float) -> void:
	if size.x < 220.0 or size.y < 160.0:
		return
	draw_circle(center, r + 4.0, Color(0.06, 0.09, 0.10, 0.68))
	draw_arc(center, r + 4.0, 0.0, TAU, 32, Color(0.84, 0.68, 0.36, 0.72), 1.3, true)
	draw_line(center + Vector2(0, -r), center + Vector2(0, r), Color(0.84, 0.68, 0.36, 0.55), 1.0, true)
	draw_line(center + Vector2(-r, 0), center + Vector2(r, 0), Color(0.84, 0.68, 0.36, 0.55), 1.0, true)
	var north_tri: PackedVector2Array = PackedVector2Array([
		center + Vector2(0, -r + 1.0),
		center + Vector2(4.0, 0.0),
		center + Vector2(-4.0, 0.0),
	])
	var south_tri: PackedVector2Array = PackedVector2Array([
		center + Vector2(0, r - 1.0),
		center + Vector2(4.0, 0.0),
		center + Vector2(-4.0, 0.0),
	])
	draw_colored_polygon(north_tri, Color(0.82, 0.28, 0.22, 0.90))
	draw_colored_polygon(south_tri, Color(0.28, 0.56, 0.48, 0.85))


func _draw_bg_cover(target: Rect2) -> void:
	var tex_size: Vector2 = _bg_tex.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0 or target.size.x <= 0.0 or target.size.y <= 0.0:
		draw_rect(target, UiTheme.BG_INK)
		return
	var target_ratio: float = target.size.x / target.size.y
	var tex_ratio: float = tex_size.x / tex_size.y
	var src: Rect2
	if target_ratio > tex_ratio:
		var crop_h: float = tex_size.x / target_ratio
		src = Rect2(0.0, (tex_size.y - crop_h) * 0.5, tex_size.x, crop_h)
	else:
		var crop_w: float = tex_size.y * target_ratio
		src = Rect2((tex_size.x - crop_w) * 0.5, 0.0, crop_w, tex_size.y)
	draw_texture_rect_region(_bg_tex, target, src)
