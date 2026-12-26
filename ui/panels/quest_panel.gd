class_name QuestPanel
extends PanelContainer
## 任务中心面板：支持世界任务、角色任务、活动任务三页签切换、追踪与分支抉择（不锁自由探索）。

signal closed()
signal target_requested()
signal action_performed(message: String)

var _world: WorldState = null
var _active_category: String = "world"
var _selected_id: String = ""
var _list_box: VBoxContainer = null
var _title_label: Label = null
var _detail_label: RichTextLabel = null
var _choices_box: VBoxContainer = null
var _tab_buttons: Dictionary = {}


func _init() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	var root: VBoxContainer = VBoxContainer.new()
	root.custom_minimum_size = Vector2(760, 440)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)
	var title: Label = Label.new()
	title.text = "任务中心（与自由探索并行）"
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = UiTexts.BTN_CLOSE
	close_btn.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_btn)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	for pair: Array in [
		["world", "世界任务（主线）"],
		["character", "角色任务（分支）"],
		["activity", "活动任务（预留）"],
	]:
		var cat: String = str(pair[0])
		var btn: Button = Button.new()
		btn.text = str(pair[1])
		btn.toggle_mode = true
		btn.button_pressed = (cat == _active_category)
		btn.pressed.connect(func() -> void:
			_active_category = cat
			_selected_id = ""
			_update_tabs()
			refresh(_world)
		)
		tabs.add_child(btn)
		_tab_buttons[cat] = btn

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var list_scroll: ScrollContainer = ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(280, 0)
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(list_scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_list_box)

	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 6)
	body.add_child(right_vbox)

	_title_label = Label.new()
	_title_label.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(_title_label)

	_detail_label = RichTextLabel.new()
	_detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(_detail_label)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 6)
	right_vbox.add_child(_choices_box)


func _update_tabs() -> void:
	for k: Variant in _tab_buttons.keys():
		var btn: Button = _tab_buttons[k] as Button
		btn.button_pressed = (str(k) == _active_category)


## 从地图打开任务中心时，直接展示当前追踪任务所属页签和详情。
func focus_tracked(world: WorldState) -> void:
	var tracked: Dictionary = QuestService.get_tracked_summary(world)
	_active_category = str(tracked.get("category", "world"))
	_selected_id = str(tracked.get("id", ""))
	_update_tabs()


## 刷新任务列表与右侧详情。
func refresh(world: WorldState) -> void:
	_world = world
	if world == null:
		return
	for c: Node in _list_box.get_children():
		c.queue_free()
	var quests: Array[Dictionary] = QuestService.get_quests_by_category(_active_category)
	if _selected_id.is_empty() and not quests.is_empty():
		_selected_id = str(quests[0].get("id", ""))
	var tracked_id: String = str(QuestService.get_tracked_summary(world).get("id", ""))
	for q: Dictionary in quests:
		var qid: String = str(q.get("id", ""))
		var st: String = QuestService.get_status(world, q)
		var tag: String = "已完成"
		if st == "active":
			tag = "进行中"
		elif st == "available":
			tag = "可接取"
		elif st == "locked":
			tag = "未解锁"
		var star: String = "★ " if qid == tracked_id else ""
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s[%s] %s" % [star, tag, str(q.get("name", qid))]
		if st == "completed":
			btn.modulate = Color(0.65, 0.72, 0.65)
		elif st == "locked":
			btn.modulate = Color(0.65, 0.65, 0.70)
		var qid_copy: String = qid
		btn.pressed.connect(func() -> void:
			_selected_id = qid_copy
			_refresh_detail()
		)
		_list_box.add_child(btn)
	_refresh_detail()


func _refresh_detail() -> void:
	for c: Node in _choices_box.get_children():
		c.queue_free()
	if _world == null or _selected_id.is_empty():
		_title_label.text = "请选择任务查看详情"
		_detail_label.text = ""
		return
	var q: Dictionary = QuestService.get_quest(_selected_id)
	if q.is_empty():
		_title_label.text = "任务未找到"
		_detail_label.text = ""
		return
	var st: String = QuestService.get_status(_world, q)
	_title_label.text = "%s（%s）" % [str(q.get("name", _selected_id)), str(q.get("chapter", ""))]
	var lines: Array[String] = [
		"地点提示：%s" % str(q.get("location_hint", "自由探索")),
		"",
		str(q.get("summary", "")),
	]
	if st == "active" or st == "available":
		var route: TravelRoute = TravelRoute.plan(_world, str(q.get("target_location_id", "")))
		lines.insert(1, UiTexts.format_route(route, _world.ctx.tables, str(q.get("route_note", ""))))
		if route.stops.size() > 1:
			lines.insert(2, UiTexts.ROUTE_OPTIONAL)
	if st == "locked":
		var pr: Dictionary = QuestService.check_prereqs(_world, q)
		lines.append("")
		lines.append("【解锁条件】%s" % str(pr.get("reason", "")))
	elif st == "completed":
		lines.append("")
		lines.append("【状态】已完成此剧情节点。")
	_detail_label.text = "\n".join(lines)

	if st == "available" or st == "active":
		var row: HBoxContainer = HBoxContainer.new()
		var tracked: Dictionary = QuestService.get_tracked_summary(_world)
		var is_tracked: bool = _selected_id == str(tracked.get("id", ""))
		if st == "available":
			var acc_btn: Button = Button.new()
			acc_btn.text = "接取并追踪"
			acc_btn.pressed.connect(func() -> void:
				var r: Dictionary = QuestService.accept_quest(_world, _selected_id)
				action_performed.emit("已接取并追踪：%s" % str(r.get("quest_name", _selected_id)) if bool(r["ok"]) else str(r["reason"]))
			)
			row.add_child(acc_btn)
		elif not is_tracked:
			var trk_btn: Button = Button.new()
			trk_btn.text = "设为当前追踪"
			trk_btn.pressed.connect(func() -> void:
				QuestService.set_tracked(_world, _selected_id)
				action_performed.emit("已切换追踪：%s" % str(q.get("name", _selected_id)))
			)
			row.add_child(trk_btn)
		if is_tracked and _world.is_location_discovered(str(q.get("target_location_id", ""))):
			var locate: Button = Button.new()
			locate.text = UiTexts.BTN_SHOW_TARGET
			locate.pressed.connect(func() -> void: target_requested.emit())
			row.add_child(locate)
		if row.get_child_count() > 0:
			_choices_box.add_child(row)
		else:
			row.free()

		var raw_choices: Variant = q.get("choices", [])
		if raw_choices is Array:
			for c_v: Variant in (raw_choices as Array):
				if not (c_v is Dictionary):
					continue
				var ch: Dictionary = c_v as Dictionary
				var cid: String = str(ch.get("id", ""))
				var btn: Button = Button.new()
				btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
				btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				btn.text = "▶ %s" % str(ch.get("label", cid))
				var req_st: int = int(ch.get("requires_stones", 0))
				if req_st > 0 and _world.player.spirit_stones < req_st:
					btn.disabled = true
					btn.text += "（元石不足）"
				var qid_copy: String = _selected_id
				var cid_copy: String = cid
				btn.pressed.connect(func() -> void:
					var res: Dictionary = QuestService.resolve_choice(_world, qid_copy, cid_copy)
					action_performed.emit(str(res.get("result_text", res.get("reason", ""))))
				)
				_choices_box.add_child(btn)
