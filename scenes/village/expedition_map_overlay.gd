class_name VillageExpeditionOverlay
extends Control
## 南疆全境舆图与出寨远行面板：展示青茅三寨→黄龙河→白骨山→商家城→三叉山→义天山全境水墨舆图、境界解锁与奇遇传承。

signal closed
signal switch_to_village_map
signal switch_to_five_map(five_site_id: String)
signal beast_tide_requested(chapter_id: String)
signal state_changed(toast_message: String)

const FALLBACK_BG: Texture2D = preload("res://assets/art/southern_border_map_bg.png")

var _exp: VillageExpedition = null
var _walk: VillageWalk = null
var _selected_id: String = VillageExpedition.HOME_ID
var _bg_tex: Texture2D = FALLBACK_BG

var _map_canvas: Control = null
var _node_btns: Dictionary = {}
var _preview_tex: TextureRect = null
var _loc_title: Label = null
var _loc_meta: Label = null
var _loc_desc: Label = null
var _lore_lbl: Label = null
var _route_lbl: Label = null
var _status_lbl: Label = null
var _travel_btn: Button = null
var _event_btn: Button = null
var _explore_btn: Button = null
var _beast_btn: Button = null
var _return_btn: Button = null
var _log_lbl: Label = null
var _five_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


## 打开南疆全境舆图面板并刷新 16 处节点、最短路线、境界锁与专属奇遇。
func open(expedition: VillageExpedition, walk: VillageWalk, preselect_id: String = "") -> void:
	_exp = expedition
	_walk = walk
	if _exp != null and not preselect_id.is_empty() and not _exp.get_location(preselect_id).is_empty():
		_selected_id = preselect_id
	else:
		_selected_id = _exp.current_location_id if _exp != null else VillageExpedition.HOME_ID
	if _exp != null and ResourceLoader.exists(_exp.map_bg_path):
		_bg_tex = load(_exp.map_bg_path) as Texture2D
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
	card.custom_minimum_size = Vector2(1180, 668)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.11, 0.09, 0.98), UiTheme.BORDER_GOLD, 16, 12, 2, 10))
	center.add_child(card)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	card.add_child(root_v)

	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root_v.add_child(head)

	var title: Label = Label.new()
	title.text = "南疆全境舆图 · 出寨远行"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	head.add_child(title)

	var tab_v: Button = _make_action_btn("切回古月山寨舆图", false)
	tab_v.custom_minimum_size = Vector2(150, 34)
	tab_v.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		visible = false
		switch_to_village_map.emit()
	)
	head.add_child(tab_v)

	_five_btn = _make_action_btn("五域舆图 (Tab)", false)
	_five_btn.custom_minimum_size = Vector2(128, 34)
	_five_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		var fid: String = _exp.get_five_site_id(_selected_id) if _exp != null else ""
		visible = false
		switch_to_five_map.emit(fid)
	)
	head.add_child(_five_btn)

	var close_btn: Button = _make_action_btn("关闭 (M)", false)
	close_btn.custom_minimum_size = Vector2(96, 34)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		visible = false
		closed.emit()
	)
	head.add_child(close_btn)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("99e9ce"))
	root_v.add_child(_status_lbl)

	var body_h: HBoxContainer = HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 12)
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
	right_card.custom_minimum_size = Vector2(362, 0)
	right_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.09, 0.96), UiTheme.BORDER_BRONZE_DIM, 12, 10, 1, 8))
	body_h.add_child(right_card)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right_card.add_child(rv)

	_preview_tex = TextureRect.new()
	_preview_tex.custom_minimum_size = Vector2(336, 134)
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rv.add_child(_preview_tex)

	_loc_title = Label.new()
	_loc_title.add_theme_font_size_override("font_size", 19)
	_loc_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	rv.add_child(_loc_title)

	_loc_meta = Label.new()
	_loc_meta.add_theme_font_size_override("font_size", 12)
	_loc_meta.add_theme_color_override("font_color", Color("99e9ce"))
	rv.add_child(_loc_meta)

	_loc_desc = Label.new()
	_loc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loc_desc.add_theme_font_size_override("font_size", 12)
	_loc_desc.add_theme_color_override("font_color", Color("ece4d2"))
	rv.add_child(_loc_desc)

	var lore_box: PanelContainer = PanelContainer.new()
	lore_box.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.09, 0.14, 0.11, 0.90), Color("ab916366"), 8, 6, 1, 5))
	rv.add_child(lore_box)
	_lore_lbl = Label.new()
	_lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_lbl.add_theme_font_size_override("font_size", 11)
	_lore_lbl.add_theme_color_override("font_color", Color("e4ca90"))
	lore_box.add_child(_lore_lbl)

	_route_lbl = Label.new()
	_route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route_lbl.add_theme_font_size_override("font_size", 12)
	_route_lbl.add_theme_color_override("font_color", Color("99e9ce"))
	rv.add_child(_route_lbl)

	_travel_btn = _make_action_btn("沿最短路线赶往此处", true)
	_travel_btn.pressed.connect(_on_travel_pressed)
	rv.add_child(_travel_btn)

	_event_btn = _make_action_btn("触发名地奇遇", true)
	_event_btn.pressed.connect(_on_event_pressed)
	rv.add_child(_event_btn)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	rv.add_child(act_row)
	_explore_btn = _make_action_btn("探索采集 (1日)", false)
	_explore_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_explore_btn.pressed.connect(_on_explore_pressed)
	act_row.add_child(_explore_btn)
	_beast_btn = _make_action_btn("周边兽潮历练", false)
	_beast_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_beast_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		var ch_id: String = _exp.suggested_chapter_id() if _exp != null else "ch_qingmao"
		visible = false
		beast_tide_requested.emit(ch_id)
	)
	act_row.add_child(_beast_btn)

	_return_btn = _make_action_btn("返回古月山寨", false)
	_return_btn.pressed.connect(_on_return_home_pressed)
	rv.add_child(_return_btn)

	_log_lbl = Label.new()
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_lbl.add_theme_font_size_override("font_size", 11)
	_log_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	rv.add_child(_log_lbl)


func _make_action_btn(txt: String, highlight: bool) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", 13)
	var border: Color = UiTheme.BORDER_GOLD if highlight else UiTheme.BORDER_BRONZE
	b.add_theme_stylebox_override("normal", UiTheme.make_panel_style(Color(0.10, 0.20, 0.17, 0.96), border, 10, 5, 1, 6))
	b.add_theme_stylebox_override("hover", UiTheme.make_panel_style(Color(0.16, 0.30, 0.26, 0.98), UiTheme.BORDER_GOLD, 10, 5, 2, 6))
	b.add_theme_stylebox_override("disabled", UiTheme.make_panel_style(Color(0.07, 0.12, 0.11, 0.82), Color("5b655a88"), 10, 5, 1, 6))
	b.add_theme_color_override("font_disabled_color", Color("9aa69d"))
	return b


func _rebuild_nodes() -> void:
	for c: Node in _map_canvas.get_children():
		c.queue_free()
	_node_btns.clear()
	if _exp == null:
		return
	for lid: String in _exp.get_location_ids():
		var loc: Dictionary = _exp.get_location(lid)
		if loc.is_empty():
			continue
		var pos_arr: Array = loc.get("map_pos", [0.5, 0.5]) as Array
		var ax: float = clampf(float(pos_arr[0]), 0.07, 0.92)
		var ay: float = clampf(float(pos_arr[1]), 0.08, 0.92)
		var name_str: String = str(loc.get("name", lid))
		var half_w: float = maxf(38.0, float(name_str.length()) * 8.2 + 16.0)
		var b: Button = Button.new()
		b.anchor_left = ax
		b.anchor_top = ay
		b.anchor_right = ax
		b.anchor_bottom = ay
		b.offset_left = -half_w
		b.offset_top = -14.0
		b.offset_right = half_w
		b.offset_bottom = 14.0
		b.add_theme_font_size_override("font_size", 12)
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
	_map_canvas.draw_texture_rect(_bg_tex, Rect2(Vector2.ZERO, sz), false, Color(0.96, 0.96, 0.93, 0.98))
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color("0a17141a"))
	_map_canvas.draw_rect(Rect2(Vector2(2, 2), sz - Vector2(4, 4)), Color("c9a56788"), false, 1.5)
	if _exp == null:
		return

	# 左上朱红「南疆全境」印章（内缩至画心边框内）。
	var sr: Rect2 = Rect2(26, 24, 42, 42)
	_map_canvas.draw_rect(sr, Color("8e261c28"))
	_map_canvas.draw_rect(sr, Color("b2382bdd"), false, 2.0)
	var f: Font = ThemeDB.fallback_font
	_map_canvas.draw_string(f, sr.position + Vector2(8, 18), "南疆", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("d44637"))
	_map_canvas.draw_string(f, sr.position + Vector2(8, 35), "全境", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("d44637"))

	var cur_rank: int = _walk.practice.rank if _walk != null else 1
	var route: Dictionary = _exp.plan_route(_selected_id, 99)
	var route_stops: Array = route.get("stops", []) as Array

	# 1. 绘制全境商道与山道连线（超过当前境界的区域显示淡墨虚感线）。
	for lid: String in _exp.get_location_ids():
		if not _exp.is_discovered(lid):
			continue
		var loc: Dictionary = _exp.get_location(lid)
		var p1: Vector2 = _node_px(loc, sz)
		var r1: int = int(loc.get("min_rank", 1))
		for raw_edge: Variant in loc.get("neighbors", []) as Array:
			if not raw_edge is Dictionary:
				continue
			var dst_id: String = str((raw_edge as Dictionary).get("location_id", ""))
			if not _exp.is_discovered(dst_id) or lid > dst_id:
				continue
			var dst: Dictionary = _exp.get_location(dst_id)
			if dst.is_empty():
				continue
			var p2: Vector2 = _node_px(dst, sz)
			var r2: int = int(dst.get("min_rank", 1))
			var unlocked_edge: bool = cur_rank >= maxi(r1, r2)
			var col: Color = Color("3e321eb8") if unlocked_edge else Color("3e321e4a")
			_map_canvas.draw_line(p1, p2, col, 3.6 if unlocked_edge else 2.0, true)
			if unlocked_edge:
				_map_canvas.draw_line(p1, p2, Color("d8c59988"), 1.6, true)

	# 2. 高亮选中地点的最短赶路路线与途经天数标。
	if route_stops.size() >= 2:
		var reachable: bool = bool(_exp.can_enter(_selected_id, _walk)["ok"]) and bool(_exp.plan_route(_selected_id, cur_rank)["ok"])
		var line_col: Color = Color("ffda8e") if reachable else Color("e09158cc")
		for i: int in range(route_stops.size() - 1):
			var a: Dictionary = _exp.get_location(str(route_stops[i]))
			var b: Dictionary = _exp.get_location(str(route_stops[i + 1]))
			if not a.is_empty() and not b.is_empty():
				var p1: Vector2 = _node_px(a, sz)
				var p2: Vector2 = _node_px(b, sz)
				_map_canvas.draw_line(p1, p2, Color("10201bcc"), 6.4, true)
				_map_canvas.draw_line(p1, p2, line_col, 3.4, true)


func _node_px(loc: Dictionary, sz: Vector2) -> Vector2:
	var pos_arr: Array = loc.get("map_pos", [0.5, 0.5]) as Array
	return Vector2(clampf(float(pos_arr[0]), 0.07, 0.92) * sz.x, clampf(float(pos_arr[1]), 0.08, 0.92) * sz.y)


func _refresh_detail() -> void:
	if _exp == null:
		return
	var cur_loc: Dictionary = _exp.get_location(_exp.current_location_id)
	var sel_loc: Dictionary = _exp.get_location(_selected_id)
	var day_now: int = _walk.practice.day if _walk != null else 1
	var stones_now: int = _walk.stones if _walk != null else 0
	var rank_now: int = _walk.practice.rank if _walk != null else 1
	var realm_str: String = _walk.practice.realm() if _walk != null else "一转初阶"
	_status_lbl.text = "当前：%s  |  %s  |  第 %d 日  |  元石 %d  |  已探南疆 %d / %d（突破二/三/四转解锁北上名山）" % [
		str(cur_loc.get("name", _exp.current_location_id)),
		realm_str,
		day_now,
		stones_now,
		_exp.discovered_locations.size(),
		_exp.get_location_ids().size(),
	]

	for lid: String in _node_btns:
		var btn: Button = _node_btns[lid] as Button
		var loc: Dictionary = _exp.get_location(lid)
		var disc: bool = _exp.is_discovered(lid)
		var min_rank: int = int(loc.get("min_rank", 1))
		var locked_rank: bool = rank_now < min_rank
		var ev: Variant = loc.get("landmark_event", null)
		var has_unclaimed: bool = ev is Dictionary and bool((ev as Dictionary).get("once", false)) and not _exp.is_event_claimed(str((ev as Dictionary).get("id", "")))
		btn.disabled = not disc
		var nm: String = str(loc.get("name", lid))
		if not disc:
			btn.text = "？？？"
		elif lid == _exp.current_location_id:
			btn.text = "● " + nm
		elif locked_rank:
			btn.text = "%s[%d转]" % [nm, min_rank]
		elif has_unclaimed:
			btn.text = "★ " + nm
		else:
			btn.text = nm
		var is_sel: bool = lid == _selected_id
		var is_cur: bool = lid == _exp.current_location_id
		var border: Color = UiTheme.BORDER_GOLD if is_sel else (Color("99e9ce") if is_cur else (Color("c9a56788") if not locked_rank else Color("7c756688")))
		var bg: Color = Color(0.18, 0.34, 0.28, 0.96) if is_sel else (Color(0.10, 0.16, 0.14, 0.90) if not locked_rank else Color(0.12, 0.13, 0.13, 0.86))
		btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(bg, border, 6, 3, 2 if is_sel else 1, 5))
		btn.add_theme_color_override("font_color", UiTheme.TEXT_GOLD if (is_sel or has_unclaimed) else (Color("99e9ce") if is_cur else (Color("f3ead4") if not locked_rank else Color("b4ad9d"))))

	if not sel_loc.is_empty():
		var img_path: String = str(sel_loc.get("preview_art", ""))
		_preview_tex.texture = load(img_path) as Texture2D if ResourceLoader.exists(img_path) else _bg_tex
		var min_r: int = int(sel_loc.get("min_rank", 1))
		_loc_title.text = str(sel_loc.get("name", _selected_id))
		_loc_meta.text = "%s · %s · 危度 %d · %s\n%s" % [
			str(sel_loc.get("region", "南疆")),
			str(sel_loc.get("volume", "")),
			int(sel_loc.get("danger_level", 1)),
			("已开放" if rank_now >= min_r else "需 %d 转解锁" % min_r),
			_exp.get_linked_region_label(_selected_id),
		]
		if _five_btn != null:
			var fid: String = _exp.get_five_site_id(_selected_id)
			_five_btn.text = "五域外景 · 切图" if not fid.is_empty() else "五域舆图 (Tab)"
		_loc_desc.text = str(sel_loc.get("description", ""))
		var hint_txt: String = str(sel_loc.get("lore_hint", ""))
		_lore_lbl.text = "前世记忆：%s" % hint_txt if not hint_txt.is_empty() else "南疆十万大山，步步杀机亦藏机缘。"

		var gate: Dictionary = _exp.can_enter(_selected_id, _walk)
		var route: Dictionary = _exp.plan_route(_selected_id, 99)
		if _selected_id == _exp.current_location_id:
			_route_lbl.text = "当前正身处此地。"
			_travel_btn.disabled = true
			_travel_btn.text = "已身处此地"
		elif not bool(gate["ok"]):
			var names: Array[String] = _stop_names(route.get("stops", []) as Array)
			_route_lbl.text = "前瞻路线：%s（共 %d 日）\n%s" % [" → ".join(names), int(route.get("total_days", 0)), str(gate["reason"])]
			_travel_btn.disabled = true
			_travel_btn.text = "需突破至 %d 转后启程" % min_r
		elif bool(_exp.plan_route(_selected_id, rank_now)["ok"]):
			var ok_route: Dictionary = _exp.plan_route(_selected_id, rank_now)
			var names: Array[String] = _stop_names(ok_route.get("stops", []) as Array)
			_route_lbl.text = "最短路线：%s（共 %d 日）" % [" → ".join(names), int(ok_route["total_days"])]
			_travel_btn.disabled = false
			_travel_btn.text = "赶往 %s（耗 %d 日）" % [str(sel_loc.get("name", "")), int(ok_route["total_days"])]
		else:
			_route_lbl.text = "沿途关卡境界不足，请先提升修为或探明近道。"
			_travel_btn.disabled = true
			_travel_btn.text = "路线受阻"

		# 刷新专属名地奇遇按钮。
		var ev_var: Variant = sel_loc.get("landmark_event", null)
		if ev_var is Dictionary and not (ev_var as Dictionary).is_empty():
			var ev: Dictionary = ev_var as Dictionary
			var eid: String = str(ev.get("id", ""))
			var is_once: bool = bool(ev.get("once", false))
			var claimed: bool = is_once and _exp.is_event_claimed(eid)
			_event_btn.visible = true
			if claimed:
				_event_btn.text = "本世已完成：%s" % str(ev.get("label", ""))
				_event_btn.disabled = true
			elif _selected_id != _exp.current_location_id:
				_event_btn.text = "抵达此地可触发：%s" % str(ev.get("label", ""))
				_event_btn.disabled = true
			else:
				_event_btn.text = str(ev.get("label", "触发奇遇"))
				_event_btn.disabled = false
		else:
			_event_btn.visible = false

	_explore_btn.disabled = _exp.current_location_id == VillageExpedition.HOME_ID
	_beast_btn.disabled = _walk == null or not _walk.passed()
	_return_btn.text = "回到 2.5D 古月山寨" if _exp.current_location_id == VillageExpedition.HOME_ID else "折返古月山寨（步入 2.5D 村落）"

	var lines: Array[String] = _exp.expedition_log.slice(maxi(0, _exp.expedition_log.size() - 3))
	_log_lbl.text = "远行手记：\n" + ("\n".join(lines) if not lines.is_empty() else "一转可游历青茅三寨与周边；二转渡黄龙河闯白骨山与商家城；三转夺三叉山三王传承；四转登义天山。")
	_map_canvas.queue_redraw()


func _stop_names(stops: Array) -> Array[String]:
	var names: Array[String] = []
	for sid: Variant in stops:
		var ld: Dictionary = _exp.get_location(str(sid))
		names.append(str(ld.get("name", str(sid))))
	return names


func _on_travel_pressed() -> void:
	AudioManager.play("ui_click")
	var res: Dictionary = _exp.travel_to(_selected_id, _walk)
	state_changed.emit(str(res.get("message", "")))
	_refresh_detail()


func _on_event_pressed() -> void:
	AudioManager.play("level_up")
	var res: Dictionary = _exp.trigger_landmark_event(_walk, GameState.meta)
	if not str(res.get("unlock_gu_id", "")).is_empty():
		SaveManager.save_meta(GameState.meta)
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
