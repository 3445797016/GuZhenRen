class_name LocalMapView
extends Control
## 局部详细地图视图：展示手绘局部底图、可点击地标印记、地标介绍卡以及返回总览 / 启程前往操作。

signal back_requested()
signal travel_requested(location_id: String)
signal quick_action_requested(action_id: String)

const DETAILS_PATH: String = "res://data/location_details.json"
const SEAL_SIZE: float = 40.0
const LABEL_WIDTH: float = 114.0

var _details_cache: Dictionary = {}
var _loaded_details: bool = false
var _world: WorldState = null
var _location_id: String = ""
var _bg_tex: Texture2D = null
var _landmarks: Array[Dictionary] = []
var _selected_landmark_id: String = ""
var _pin_buttons: Dictionary = {}
var _pin_labels: Dictionary = {}

var _back_btn: Button = null
var _title_label: Label = null
var _travel_btn: Button = null
var _next_stop: String = ""
var _card_panel: PanelContainer = null
var _card_seal: Label = null
var _card_title: Label = null
var _card_tag: Label = null
var _card_lore: Label = null
var _card_action_btn: Button = null
var _current_action_id: String = ""


func _init() -> void:
	visible = false
	clip_contents = true
	_build_chrome()
	resized.connect(_on_resized)


func _build_chrome() -> void:
	# 顶部导航条：返回总览 + 地名与副标题 + 启程前往按钮
	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_hbox.offset_left = 12.0
	top_hbox.offset_right = -12.0
	top_hbox.offset_top = 10.0
	top_hbox.offset_bottom = 46.0
	top_hbox.add_theme_constant_override("separation", 10)
	add_child(top_hbox)

	_back_btn = Button.new()
	_back_btn.text = "‹ 返回总览"
	_back_btn.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	_back_btn.pressed.connect(func() -> void: back_requested.emit())
	top_hbox.add_child(_back_btn)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 14)
	_title_label.add_theme_color_override("font_color", UiTheme.MAP_NODE_CUR_TEXT)
	_title_label.add_theme_stylebox_override("normal", _make_pill(Color(0.05, 0.08, 0.09, 0.86), UiTheme.BORDER_BRONZE))
	top_hbox.add_child(_title_label)

	_travel_btn = Button.new()
	_travel_btn.pressed.connect(func() -> void:
		if not _next_stop.is_empty() and not _travel_btn.disabled:
			travel_requested.emit(_next_stop)
	)
	top_hbox.add_child(_travel_btn)

	# 底部地标详情与快捷操作卡片
	var card_hbox: HBoxContainer = HBoxContainer.new()
	card_hbox.add_theme_constant_override("separation", 12)
	_card_seal = Label.new()
	_card_seal.custom_minimum_size = Vector2(46, 46)
	_card_seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card_seal.add_theme_font_size_override("font_size", 22)
	_card_seal.add_theme_stylebox_override("normal", _make_circle(Color(0.18, 0.14, 0.08, 1.0), UiTheme.BORDER_GOLD, 2, 23))
	card_hbox.add_child(_card_seal)

	var text_vbox: VBoxContainer = VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.add_theme_constant_override("separation", 3)
	card_hbox.add_child(text_vbox)

	var head_row: HBoxContainer = HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	text_vbox.add_child(head_row)
	_card_title = Label.new()
	_card_title.add_theme_font_size_override("font_size", 15)
	_card_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	head_row.add_child(_card_title)
	_card_tag = Label.new()
	_card_tag.add_theme_font_size_override("font_size", 12)
	_card_tag.add_theme_color_override("font_color", Color(0.56, 0.84, 0.58, 1.0))
	head_row.add_child(_card_tag)

	_card_lore = Label.new()
	_card_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_lore.add_theme_font_size_override("font_size", 12)
	_card_lore.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
	text_vbox.add_child(_card_lore)

	_card_action_btn = Button.new()
	_card_action_btn.custom_minimum_size = Vector2(118, 36)
	_card_action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card_action_btn.pressed.connect(func() -> void:
		if not _current_action_id.is_empty():
			quick_action_requested.emit(_current_action_id)
	)
	card_hbox.add_child(_card_action_btn)

	_card_panel = UiTheme.wrap_panel(card_hbox, 12, 9, Color(0.06, 0.09, 0.10, 0.92), UiTheme.BORDER_GOLD)
	_card_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_card_panel.offset_left = 12.0
	_card_panel.offset_right = -12.0
	_card_panel.offset_top = -94.0
	_card_panel.offset_bottom = -10.0
	_card_panel.visible = false
	add_child(_card_panel)


## 加载并缓存全部局部详图配置。
func load_details(force_reload: bool = false) -> Dictionary:
	if _loaded_details and not force_reload:
		return _details_cache
	_details_cache = {}
	if FileAccess.file_exists(DETAILS_PATH):
		var raw: String = FileAccess.get_file_as_string(DETAILS_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			_details_cache = parsed as Dictionary
	_loaded_details = true
	return _details_cache


## 打开指定地点的局部详细地图。
func open_location(world: WorldState, loc_id: String) -> bool:
	load_details()
	if world == null or not world.is_location_discovered(loc_id) or not _details_cache.has(loc_id):
		return false
	_world = world
	_location_id = loc_id
	var loc: LocationDef = world.ctx.tables.get_location(loc_id)
	var cfg: Dictionary = _details_cache[loc_id] as Dictionary
	var bg_path: String = str(cfg.get("bg_path", ""))
	_bg_tex = load(bg_path) as Texture2D if (not bg_path.is_empty() and ResourceLoader.exists(bg_path)) else null

	var subtitle: String = str(cfg.get("subtitle", ""))
	var loc_name: String = loc.name if loc != null else loc_id
	var danger: int = loc.danger_level if loc != null else 0
	_title_label.text = "%s（危%d） · 详图  |  %s" % [loc_name, danger, subtitle]

	_update_travel_button()
	_rebuild_landmarks(cfg.get("landmarks", []) as Array)
	visible = true
	_layout_landmarks()
	queue_redraw()
	return true


## 在世界状态变化后同步当前详图的启程按钮与快捷操作状态。
func refresh_state(world: WorldState) -> void:
	_world = world
	if not visible or _location_id.is_empty():
		return
	_update_travel_button()
	if not _selected_landmark_id.is_empty():
		for lm: Dictionary in _landmarks:
			if str(lm.get("id", "")) == _selected_landmark_id:
				_select_landmark(lm)
				break


func get_location_id() -> String:
	return _location_id


func get_landmark_count() -> int:
	return _landmarks.size()


func select_landmark_by_id(landmark_id: String) -> bool:
	for lm: Dictionary in _landmarks:
		if str(lm.get("id", "")) == landmark_id:
			_select_landmark(lm)
			return true
	return false


func _update_travel_button() -> void:
	if _world == null or _location_id.is_empty():
		return
	var route: TravelRoute = TravelRoute.plan(_world, _location_id)
	_next_stop = ""
	_travel_btn.disabled = true
	_travel_btn.tooltip_text = UiTexts.format_route(route, _world.ctx.tables)
	if route.stops.is_empty():
		_travel_btn.text = UiTexts.ROUTE_NONE
		_travel_btn.add_theme_color_override("font_disabled_color", UiTheme.TEXT_MUTED)
	elif route.stops.size() == 1:
		_travel_btn.text = "◆ 当前所在"
		_travel_btn.add_theme_color_override("font_disabled_color", UiTheme.MAP_NODE_CUR_TEXT)
	else:
		_next_stop = route.stops[1]
		if _next_stop == _location_id:
			_travel_btn.text = UiTexts.BTN_DIRECT % route.next_days
		else:
			var name_next: String = _world.ctx.tables.get_location(_next_stop).name
			_travel_btn.text = UiTexts.BTN_FIRST_LEG % [name_next, route.next_days, route.total_days]
		_travel_btn.disabled = not _world.player.alive or _world.active_combat != null or not _world.pending_events.is_empty() or _world.victory_reached
		_travel_btn.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)


func _rebuild_landmarks(raw_list: Array) -> void:
	for btn_v: Variant in _pin_buttons.values():
		(btn_v as Node).queue_free()
	for lbl_v: Variant in _pin_labels.values():
		(lbl_v as Node).queue_free()
	_pin_buttons.clear()
	_pin_labels.clear()
	_landmarks.clear()
	_selected_landmark_id = ""
	_card_panel.visible = false

	for item_v: Variant in raw_list:
		if not (item_v is Dictionary):
			continue
		var lm: Dictionary = item_v as Dictionary
		var lid: String = str(lm.get("id", ""))
		if lid.is_empty():
			continue
		_landmarks.append(lm)

		var btn: Button = Button.new()
		btn.text = str(lm.get("glyph", "点"))
		btn.custom_minimum_size = Vector2(SEAL_SIZE, SEAL_SIZE)
		btn.size = Vector2(SEAL_SIZE, SEAL_SIZE)
		btn.add_theme_font_size_override("font_size", 17)
		var col: Color = Color.html(str(lm.get("color_hex", "#E2BD6B")))
		var r: int = int(SEAL_SIZE * 0.5)
		var norm: StyleBoxFlat = _make_circle(Color(0.06, 0.10, 0.11, 0.94), col, 2, r)
		var hov: StyleBoxFlat = _make_circle(Color(0.14, 0.21, 0.20, 0.98), UiTheme.BORDER_GOLD, 3, r)
		btn.add_theme_stylebox_override("normal", norm)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", hov)
		btn.add_theme_stylebox_override("focus", hov)
		btn.add_theme_color_override("font_color", col)
		btn.add_theme_color_override("font_hover_color", UiTheme.MAP_NODE_CUR_TEXT)
		var lm_copy: Dictionary = lm
		btn.pressed.connect(func() -> void: _select_landmark(lm_copy))
		add_child(btn)
		_pin_buttons[lid] = btn

		var lbl: Label = Label.new()
		lbl.text = str(lm.get("name", lid))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
		lbl.add_theme_stylebox_override("normal", _make_pill(Color(0.05, 0.08, 0.09, 0.86), Color(col.r, col.g, col.b, 0.65)))
		add_child(lbl)
		_pin_labels[lid] = lbl

	# 默认高亮展示第一个地标介绍卡，确保进入详图即有丰富信息
	if not _landmarks.is_empty():
		_select_landmark(_landmarks[0])


func _select_landmark(lm: Dictionary) -> void:
	_selected_landmark_id = str(lm.get("id", ""))
	var col: Color = Color.html(str(lm.get("color_hex", "#E2BD6B")))
	_card_seal.text = str(lm.get("glyph", "点"))
	_card_seal.add_theme_color_override("font_color", col)
	_card_seal.add_theme_stylebox_override("normal", _make_circle(Color(0.10, 0.14, 0.13, 1.0), col, 2, 23))
	_card_title.text = str(lm.get("name", ""))
	_card_tag.text = str(lm.get("tag", ""))
	_card_lore.text = str(lm.get("lore", ""))

	var act_id: String = str(lm.get("action_id", ""))
	var act_label: String = str(lm.get("action_label", ""))
	var is_here: bool = _world != null and _world.player.location_id == _location_id
	var is_panel_action: bool = act_id in ["open_quests", "open_alchemy", "open_aperture", "open_intel"]
	if act_id.is_empty():
		_card_action_btn.visible = false
		_current_action_id = ""
	else:
		_card_action_btn.visible = true
		_current_action_id = act_id
		if is_here or is_panel_action:
			_card_action_btn.text = act_label
			_card_action_btn.disabled = false
		else:
			_card_action_btn.text = "抵达后可用"
			_card_action_btn.disabled = true
	_card_panel.visible = true
	queue_redraw()


func _on_resized() -> void:
	_layout_landmarks()
	queue_redraw()


func _layout_landmarks() -> void:
	var pad_x: float = 48.0
	var top_pad: float = 58.0
	var bot_pad: float = 118.0
	var uw: float = maxf(120.0, size.x - pad_x * 2.0)
	var uh: float = maxf(100.0, size.y - top_pad - bot_pad)
	for lm: Dictionary in _landmarks:
		var lid: String = str(lm.get("id", ""))
		if not _pin_buttons.has(lid):
			continue
		var pos_arr: Array = lm.get("pos", [0.5, 0.5]) as Array
		var nx: float = float(pos_arr[0]) if pos_arr.size() > 0 else 0.5
		var ny: float = float(pos_arr[1]) if pos_arr.size() > 1 else 0.5
		var cx: float = pad_x + nx * uw
		var cy: float = top_pad + ny * uh
		var btn: Button = _pin_buttons[lid] as Button
		var lbl: Label = _pin_labels[lid] as Label
		btn.size = Vector2(SEAL_SIZE, SEAL_SIZE)
		btn.position = Vector2(
			clampf(cx - SEAL_SIZE * 0.5, 8.0, maxf(8.0, size.x - SEAL_SIZE - 8.0)),
			clampf(cy - SEAL_SIZE * 0.5, top_pad - 6.0, maxf(top_pad - 6.0, size.y - bot_pad - 8.0))
		)
		var lcx: float = btn.position.x + SEAL_SIZE * 0.5
		lbl.size = Vector2(LABEL_WIDTH, 20.0)
		lbl.position = Vector2(
			clampf(lcx - LABEL_WIDTH * 0.5, 4.0, maxf(4.0, size.x - LABEL_WIDTH - 4.0)),
			btn.position.y + SEAL_SIZE + 3.0
		)


func _draw() -> void:
	var bg_rect: Rect2 = Rect2(Vector2.ZERO, size)
	if _bg_tex != null:
		_draw_bg_cover(bg_rect)
	else:
		draw_rect(bg_rect, UiTheme.BG_INK)
	# 顶部与底部微暗渐变，保证标题栏与卡片清晰易读
	draw_rect(Rect2(0.0, 0.0, size.x, 56.0), Color(0.04, 0.06, 0.07, 0.42))
	draw_rect(Rect2(0.0, size.y - 108.0, size.x, 108.0), Color(0.04, 0.06, 0.07, 0.52))
	draw_rect(bg_rect.grow(-0.5), UiTheme.BORDER_GOLD, false, 1.5)
	draw_rect(bg_rect.grow(-4.0), Color(0.89, 0.74, 0.42, 0.28), false, 1.0)
	if not _selected_landmark_id.is_empty() and _pin_buttons.has(_selected_landmark_id):
		var sb: Button = _pin_buttons[_selected_landmark_id] as Button
		var c: Vector2 = sb.position + sb.size * 0.5
		draw_circle(c, 30.0, Color(0.93, 0.76, 0.34, 0.20))
		draw_arc(c, 28.0, 0.0, TAU, 36, Color(0.93, 0.76, 0.34, 0.78), 2.0, true)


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


func _make_pill(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb


func _make_circle(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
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
