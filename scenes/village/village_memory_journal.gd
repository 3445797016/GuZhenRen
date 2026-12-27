class_name VillageMemoryJournal
extends Control
## 前世卷宗弹窗（统一入口）：整合五百年血道前世记忆库、本世剧情回放与春秋蝉跨世轮回。

signal closed
signal replay_requested(milestone_id: String)
signal rebirth_confirmed

var _story: VillageStory = null
var _walk: VillageWalk = null
var _tab: int = 0
var _confirm_rebirth: bool = false

var _tab_btns: Array[Button] = []
var _summary_lbl: Label = null
var _content_box: VBoxContainer = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


## 打开前世卷宗并刷新记忆、本世进展与轮回状态。
func open(story: VillageStory, walk: VillageWalk, initial_tab: int = 0) -> void:
	_story = story
	_walk = walk
	_tab = clampi(initial_tab, 0, 2)
	_confirm_rebirth = false
	visible = true
	_refresh()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.05, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(920, 580)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.09, 0.98), UiTheme.BORDER_GOLD, 22, 18, 2, 10))
	center.add_child(card)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	card.add_child(root_v)

	var head: HBoxContainer = HBoxContainer.new()
	root_v.add_child(head)
	var title: Label = Label.new()
	title.text = "前世卷宗 · 五百年记忆与春秋蝉"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	head.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = "关闭 (K)"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		visible = false
		closed.emit()
	)
	head.add_child(close_btn)

	_summary_lbl = Label.new()
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.add_theme_font_size_override("font_size", 13)
	_summary_lbl.add_theme_color_override("font_color", Color("99e9ce"))
	root_v.add_child(_summary_lbl)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root_v.add_child(tabs)
	var labels: Array[String] = ["五百年记忆库", "本世剧情回放", "春秋蝉 · 轮回重开"]
	for i: int in labels.size():
		var tb: Button = Button.new()
		tb.text = labels[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 36)
		var captured: int = i
		tb.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			_tab = captured
			_confirm_rebirth = false
			_refresh()
		)
		tabs.add_child(tb)
		_tab_btns.append(tb)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)


func _refresh() -> void:
	for i: int in _tab_btns.size():
		var active: bool = i == _tab
		var border: Color = UiTheme.BORDER_GOLD if active else UiTheme.BORDER_BRONZE_DIM
		var bg: Color = Color(0.14, 0.26, 0.22, 0.98) if active else Color(0.07, 0.13, 0.12, 0.92)
		_tab_btns[i].add_theme_stylebox_override("normal", UiTheme.make_panel_style(bg, border, 10, 6, 2 if active else 1, 6))

	var hdr: Dictionary = _story.get_origin_header() if _story != null else {}
	var life_no: int = (_walk.rebirth_count + 1) if _walk != null else 1
	var day_no: int = _walk.practice.day if _walk != null else 1
	var seen_cnt: int = _walk.seen.size() if _walk != null else 0
	_summary_lbl.text = "%s  |  第 %d 世 · 第 %d 日 · 山寨足迹 %d 处 · 元石 %d" % [
		str(hdr.get("title", "前世六转血道蛊仙")),
		life_no,
		day_no,
		seen_cnt,
		_walk.stones if _walk != null else 0,
	]

	for c: Node in _content_box.get_children():
		c.queue_free()

	match _tab:
		0: _render_memory_archive(hdr)
		1: _render_story_replay()
		2: _render_rebirth_tab()


func _render_memory_archive(hdr: Dictionary) -> void:
	_add_card("前世履历", str(hdr.get("summary", "")))
	if _story == null:
		return
	for chap: Dictionary in _story.get_knowledge_archive():
		var lines: Array[String] = []
		for entry: Variant in chap.get("entries", []) as Array:
			lines.append("• " + str(entry))
		_add_card(str(chap.get("category", "")), "\n".join(lines))
	var card_lines: Array[String] = []
	for mc: Dictionary in _story.get_memory_cards():
		card_lines.append("【D%d】%s（前提：%s）" % [int(mc.get("day", 0)), str(mc.get("summary", "")), str(mc.get("premise", ""))])
	if not card_lines.is_empty():
		_add_card("关键节点先知卡（%d 条）" % card_lines.size(), "\n".join(card_lines))


func _render_story_replay() -> void:
	if _story == null:
		return
	var step_now: int = _walk.step if _walk != null else 0
	var total_tasks: int = _walk.world.tasks.size() if _walk != null else 9
	_add_card("本世青茅山主线", "当前进度：%d / %d  |  月刃考核：%s  |  实战胜绩：%d" % [
		step_now,
		total_tasks,
		"已夺魁" if (_walk != null and _walk.passed()) else "未完成",
		_walk.practice.wins if _walk != null else 0,
	])
	for item: Dictionary in _story.list_milestones(_walk):
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var unlocked: bool = bool(item.get("unlocked", false))
		lbl.text = "%s（%s）" % [str(item.get("label", "")), "已解锁 · 可回看原画剧情" if unlocked else "推进主线自动解锁"]
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD if unlocked else UiTheme.TEXT_MUTED)
		row.add_child(lbl)
		var btn: Button = Button.new()
		btn.text = "回看剧情"
		btn.disabled = not unlocked
		var mid: String = str(item.get("id", ""))
		btn.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			visible = false
			replay_requested.emit(mid)
		)
		row.add_child(btn)
		var wrap: PanelContainer = PanelContainer.new()
		wrap.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.07, 0.13, 0.12, 0.94), UiTheme.BORDER_BRONZE_DIM, 14, 10, 1, 6))
		wrap.add_child(row)
		_content_box.add_child(wrap)


func _render_rebirth_tab() -> void:
	var life_no: int = (_walk.rebirth_count + 1) if _walk != null else 1
	_add_card(
		"六转本命仙蛊 · 春秋蝉（当前第 %d 世）" % life_no,
		"自爆空窍、催动春秋蝉逆流光阴长河，重返十五岁开窍大典前夜。\n\n"
		+ "【跨世保留】：五百年记忆库、已探明的古月山寨足迹与南疆秘地、已回放剧情章节、兽潮章节通关与解锁蛊虫、轮回世数。\n"
		+ "【本世重置】：修为重归未开窍、元石归零、空窍凡蛊与主线任务回到春雨之夜起点。"
	)
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	_content_box.add_child(btn_row)
	if not _confirm_rebirth:
		var trig: Button = Button.new()
		trig.text = "催动春秋蝉 · 逆流轮回"
		trig.custom_minimum_size = Vector2(260, 44)
		trig.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			_confirm_rebirth = true
			_refresh()
		)
		btn_row.add_child(trig)
	else:
		var ok_btn: Button = Button.new()
		ok_btn.text = "确认自爆重开 · 开启第 %d 世" % (life_no + 1)
		ok_btn.custom_minimum_size = Vector2(260, 44)
		ok_btn.pressed.connect(func() -> void:
			AudioManager.play("level_up")
			visible = false
			rebirth_confirmed.emit()
		)
		btn_row.add_child(ok_btn)
		var cancel_btn: Button = Button.new()
		cancel_btn.text = "暂缓催动"
		cancel_btn.custom_minimum_size = Vector2(140, 44)
		cancel_btn.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			_confirm_rebirth = false
			_refresh()
		)
		btn_row.add_child(cancel_btn)


func _add_card(heading: String, body_txt: String) -> void:
	var pc: PanelContainer = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.07, 0.13, 0.12, 0.94), UiTheme.BORDER_BRONZE_DIM, 14, 12, 1, 6))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	var h: Label = Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 16)
	h.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	v.add_child(h)
	var b: Label = Label.new()
	b.text = body_txt
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color("e8e0cc"))
	v.add_child(b)
	_content_box.add_child(pc)
