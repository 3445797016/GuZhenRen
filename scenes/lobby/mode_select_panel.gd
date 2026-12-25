class_name ModeSelectPanel
extends ColorRect
## 试炼之门「选择玩法」面板：章节页签、普通/精英试炼、无尽选蛊子弹窗与试蛊靶场入口。

signal launch_requested(chapter_id: String, mode: String, main_gu_id: String)
signal closed()

var _sdata: SurvivorDataLoader = null
var _tables: DataTables = null
var _chapters: Array[ChapterDef] = []
var _selected_chapter: ChapterDef = null

var _tabs_box: HBoxContainer = null
var _detail_title: Label = null
var _detail_body: Label = null
var _normal_btn: Button = null
var _elite_btn: Button = null

var _endless_modal: ColorRect = null
var _endless_grid: VBoxContainer = null


func _ready() -> void:
	color = Color(0.02, 0.05, 0.04, 0.78)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func open(sdata: SurvivorDataLoader, tables: DataTables) -> void:
	_sdata = sdata
	_tables = tables
	_chapters = _sdata.get_sorted_chapters() if _sdata != null else []
	_rebuild_tabs()
	if not _chapters.is_empty():
		_select_chapter(_chapters[0])
	_endless_modal.visible = false
	visible = true


func _build_ui() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 460)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 24, 20, 2, 8))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var head: HBoxContainer = HBoxContainer.new()
	box.add_child(head)
	var title: Label = Label.new()
	title.text = "试炼之门 · 选择玩法"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	head.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = "关闭"
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	head.add_child(close_btn)

	_tabs_box = HBoxContainer.new()
	_tabs_box.add_theme_constant_override("separation", 8)
	box.add_child(_tabs_box)

	var detail_card: PanelContainer = PanelContainer.new()
	detail_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.06, 0.11, 0.09, 0.94), UiTheme.BORDER_BRONZE_DIM, 16, 14, 1, 6))
	box.add_child(detail_card)
	var dv: VBoxContainer = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	detail_card.add_child(dv)
	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 19)
	_detail_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	dv.add_child(_detail_title)
	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_font_size_override("font_size", 14)
	dv.add_child(_detail_body)

	var main_row: HBoxContainer = HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 12)
	dv.add_child(main_row)
	_normal_btn = Button.new()
	_normal_btn.text = "普通试炼"
	_normal_btn.custom_minimum_size = Vector2(0, 42)
	_normal_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_normal_btn.pressed.connect(func() -> void: _launch_mode("normal", GameState.meta.default_main_gu_id))
	main_row.add_child(_normal_btn)

	_elite_btn = Button.new()
	_elite_btn.text = "精英试炼（高危高赏）"
	_elite_btn.custom_minimum_size = Vector2(0, 42)
	_elite_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_elite_btn.pressed.connect(func() -> void: _launch_mode("elite", GameState.meta.default_main_gu_id))
	main_row.add_child(_elite_btn)

	var extra_row: HBoxContainer = HBoxContainer.new()
	extra_row.add_theme_constant_override("separation", 12)
	box.add_child(extra_row)

	extra_row.add_child(_make_extra_card("无尽生存", "先选开局主攻蛊，波次循环递增挑战极限存活。", "选择开局蛊", _open_endless_picker))
	extra_row.add_child(_make_extra_card("试蛊靶场", "高血量固定木桩 + 移动练习怪，实时统计 5s DPS。", "进入靶场", func() -> void: _launch_mode("range", GameState.meta.default_main_gu_id)))

	_build_endless_modal()


func _make_extra_card(title_txt: String, desc_txt: String, btn_txt: String, callback: Callable) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.08, 0.15, 0.13, 0.96), UiTheme.BORDER_BRONZE, 14, 12, 1, 6))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	var t: Label = Label.new()
	t.text = title_txt
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	v.add_child(t)
	var d: Label = Label.new()
	d.text = desc_txt
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	v.add_child(d)
	var b: Button = Button.new()
	b.text = btn_txt
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(callback)
	v.add_child(b)
	return pc


func _rebuild_tabs() -> void:
	for c: Node in _tabs_box.get_children():
		c.queue_free()
	for ch: ChapterDef in _chapters:
		var unlocked: bool = SurvivorRules.is_chapter_unlocked(ch, GameState.meta)
		var btn: Button = Button.new()
		btn.text = ch.name if unlocked else ("%s（未解锁）" % ch.name)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 36)
		var captured: ChapterDef = ch
		btn.pressed.connect(func() -> void: _select_chapter(captured))
		_tabs_box.add_child(btn)


func _select_chapter(ch: ChapterDef) -> void:
	_selected_chapter = ch
	var unlocked: bool = SurvivorRules.is_chapter_unlocked(ch, GameState.meta)
	var prog: Dictionary = GameState.meta.get_chapter_progress(ch.id)
	var unlock_names: Array[String] = []
	for gid: String in ch.unlock_gu_on_clear:
		var gd: GuDef = _tables.get_gu(gid) if _tables != null else null
		unlock_names.append(gd.name if gd != null else gid)
	var status: String = "已解锁" if unlocked else ("需先通关前置章节（%s）" % ch.unlock_chapter_id)
	var clear_txt: String = "普通：%s  |  精英：%s  |  无尽最佳：%ds" % [
		"已通关" if bool(prog.get("normal_cleared", false)) else "未通关",
		"已通关" if bool(prog.get("elite_cleared", false)) else "未通关",
		int(prog.get("best_endless_sec", 0)),
	]
	_detail_title.text = "%s · %s" % [ch.name, ch.subtitle]
	_detail_body.text = (
		"%s\n\n推荐修为：%d转  |  状态：%s\n" % [ch.description, ch.recommended_rank, status]
		+ "通关奖励：普通 +%d 元石  |  精英 +%d 元石\n" % [ch.reward_stones_normal, ch.reward_stones_elite]
		+ "首通解锁蛊虫：%s\n%s" % ["、".join(unlock_names) if not unlock_names.is_empty() else "无", clear_txt]
	)
	_normal_btn.disabled = not unlocked
	_elite_btn.disabled = not unlocked


func _build_endless_modal() -> void:
	_endless_modal = ColorRect.new()
	_endless_modal.color = Color(0.01, 0.03, 0.03, 0.82)
	_endless_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_endless_modal.visible = false
	add_child(_endless_modal)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_endless_modal.add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 20, 18, 2, 8))
	center.add_child(card)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var title: Label = Label.new()
	title.text = "无尽生存 · 选择开局主攻蛊"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	v.add_child(title)
	_endless_grid = VBoxContainer.new()
	_endless_grid.add_theme_constant_override("separation", 8)
	v.add_child(_endless_grid)
	var cancel_btn: Button = Button.new()
	cancel_btn.text = "返回"
	cancel_btn.pressed.connect(func() -> void: _endless_modal.visible = false)
	v.add_child(cancel_btn)


func _open_endless_picker() -> void:
	if _selected_chapter == null or not SurvivorRules.is_chapter_unlocked(_selected_chapter, GameState.meta):
		return
	for c: Node in _endless_grid.get_children():
		c.queue_free()
	for gid: String in SurvivorRules.ENDLESS_CANDIDATE_GU_IDS:
		var gd: GuDef = _tables.get_gu(gid) if _tables != null else null
		var ok: bool = SurvivorRules.can_select_endless_gu(gid, GameState.meta, _tables)
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0, 38)
		var gname: String = gd.name if gd != null else gid
		if ok:
			b.text = "%s（已解锁 · 点击出发）" % gname
			b.pressed.connect(func() -> void:
				_endless_modal.visible = false
				_launch_mode("endless", gid)
			)
		else:
			var hint: String = SurvivorRules.get_gu_unlock_hint(gid, _chapters)
			b.text = "%s（未解锁 · %s）" % [gname, hint]
			b.disabled = true
		_endless_grid.add_child(b)
	_endless_modal.visible = true


func _launch_mode(mode: String, gu_id: String) -> void:
	var cid: String = _selected_chapter.id if _selected_chapter != null else "ch_qingmao"
	visible = false
	launch_requested.emit(cid, mode, gu_id)
