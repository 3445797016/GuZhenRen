class_name GuCodexPanel
extends ColorRect
## 完整「蛊虫图鉴」面板：顶部汇总、类型/标签/流派三维筛选、78 只蛊列表与右侧 1~4 转动态预览。

signal closed()
signal main_gu_equipped(gu_id: String)
signal range_test_requested(gu_id: String)

var _tables: DataTables = null
var _chapters: Array[ChapterDef] = []

var _role_filter: String = "all"
var _tag_filter: String = "all"
var _path_filter: String = "all"
var _search_text: String = ""
var _selected_gu_id: String = "lunar_blade_gu"

var _summary_lbl: Label = null
var _role_box: HFlowContainer = null
var _tag_box: HFlowContainer = null
var _path_box: HFlowContainer = null
var _search_edit: LineEdit = null
var _list_box: VBoxContainer = null
var _detail: GuCodexDetail = null

var _role_btns: Dictionary = {}
var _tag_btns: Dictionary = {}
var _path_btns: Dictionary = {}


func _ready() -> void:
	color = Color(0.02, 0.05, 0.04, 0.84)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func open(tables: DataTables, sdata: SurvivorDataLoader) -> void:
	_tables = tables
	_chapters = sdata.get_sorted_chapters() if sdata != null else []
	_rebuild_dynamic_filters()
	_refresh_summary()
	_refresh_list()
	visible = true


func reset_filters() -> void:
	_role_filter = "all"
	_tag_filter = "all"
	_path_filter = "all"
	_search_text = ""
	if _search_edit != null:
		_search_edit.text = ""
	_refresh_filter_button_colors()
	_refresh_list()


func _refresh_summary() -> void:
	var unlocked: int = GuCodexFilter.count_unlocked(_tables, GameState.meta)
	var total: int = _tables.gu.size() if _tables != null else 0
	var cur_id: String = GameState.meta.default_main_gu_id
	var cur_def: GuDef = _tables.get_gu(cur_id) if _tables != null else null
	var cur_name: String = cur_def.name if cur_def != null else cur_id
	_summary_lbl.text = "已解锁 %d / %d  |  当前默认主攻：%s  |  元石：%d" % [unlocked, total, cur_name, GameState.meta.meta_stones]


func _refresh_list() -> void:
	for c: Node in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	var items: Array[GuDef] = GuCodexFilter.filter_gu(_tables, GameState.meta, _role_filter, _tag_filter, _path_filter, _search_text)
	if items.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "无符合条件的蛊虫\n可尝试重置筛选条件。"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_list_box.add_child(empty_lbl)
		_detail.show_gu(null, _tables, _chapters)
		return

	var selected_def: GuDef = null
	for g: GuDef in items:
		if g.id == _selected_gu_id:
			selected_def = g
		var unlocked: bool = GameState.meta.is_gu_unlocked(g.id)
		var is_eq: bool = GameState.meta.default_main_gu_id == g.id
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 38)
		var state_tag: String = "[已装配]" if is_eq else ("[已解锁]" if unlocked else "[锁]")
		var role_tag: String = GuCodexFilter.get_role_label(g.get_effective_role())
		var pdef: PathDef = _tables.get_path(g.path_id) if _tables != null else null
		var pname: String = pdef.name if pdef != null else g.path_id
		btn.text = "%s %s  (%s·%s)" % [state_tag, g.name, pname, role_tag]
		if g.id == _selected_gu_id:
			btn.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
		elif unlocked:
			btn.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
		else:
			btn.add_theme_color_override("font_color", UiTheme.TEXT_DISABLED)
		var captured: GuDef = g
		btn.pressed.connect(func() -> void:
			_selected_gu_id = captured.id
			_refresh_list()
		)
		_list_box.add_child(btn)

	if selected_def == null:
		selected_def = items[0]
		_selected_gu_id = selected_def.id
	_detail.show_gu(selected_def, _tables, _chapters, true)


func _rebuild_dynamic_filters() -> void:
	_clear_and_build(_role_box, _role_btns)
	for rkey: String in GuCodexFilter.ROLE_ORDER:
		var b: Button = _make_chip(GuCodexFilter.get_role_label(rkey))
		var rk: String = rkey
		b.pressed.connect(func() -> void:
			_role_filter = rk
			_refresh_filter_button_colors()
			_refresh_list()
		)
		_role_box.add_child(b)
		_role_btns[rkey] = b

	_clear_and_build(_tag_box, _tag_btns)
	var all_tag: Button = _make_chip("全部")
	all_tag.pressed.connect(func() -> void:
		_tag_filter = "all"
		_refresh_filter_button_colors()
		_refresh_list()
	)
	_tag_box.add_child(all_tag)
	_tag_btns["all"] = all_tag
	for td: Dictionary in GuCodexFilter.collect_tag_counts(_tables):
		var tname: String = str(td["tag"])
		var b: Button = _make_chip("%s(%d)" % [tname, int(td["count"])])
		b.pressed.connect(func() -> void:
			_tag_filter = tname
			_refresh_filter_button_colors()
			_refresh_list()
		)
		_tag_box.add_child(b)
		_tag_btns[tname] = b

	_clear_and_build(_path_box, _path_btns)
	var all_path: Button = _make_chip("全部")
	all_path.pressed.connect(func() -> void:
		_path_filter = "all"
		_refresh_filter_button_colors()
		_refresh_list()
	)
	_path_box.add_child(all_path)
	_path_btns["all"] = all_path
	for pd: Dictionary in GuCodexFilter.collect_path_counts(_tables):
		var pid: String = str(pd["path_id"])
		var b: Button = _make_chip("%s(%d)" % [str(pd["name"]), int(pd["count"])])
		b.pressed.connect(func() -> void:
			_path_filter = pid
			_refresh_filter_button_colors()
			_refresh_list()
		)
		_path_box.add_child(b)
		_path_btns[pid] = b

	_refresh_filter_button_colors()


func _refresh_filter_button_colors() -> void:
	for k: Variant in _role_btns.keys():
		(_role_btns[k] as Button).add_theme_color_override("font_color", UiTheme.TEXT_GOLD if str(k) == _role_filter else UiTheme.TEXT_IVORY)
	for k: Variant in _tag_btns.keys():
		(_tag_btns[k] as Button).add_theme_color_override("font_color", UiTheme.TEXT_GOLD if str(k) == _tag_filter else UiTheme.TEXT_IVORY)
	for k: Variant in _path_btns.keys():
		(_path_btns[k] as Button).add_theme_color_override("font_color", UiTheme.TEXT_GOLD if str(k) == _path_filter else UiTheme.TEXT_IVORY)


func _on_equip_main(gu_id: String) -> void:
	if GameState.meta.set_default_main_gu(gu_id):
		SaveManager.save_meta(GameState.meta)
		_refresh_summary()
		_refresh_list()
		main_gu_equipped.emit(gu_id)


func _clear_and_build(box: Node, dict: Dictionary) -> void:
	dict.clear()
	for c: Node in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _make_chip(text: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 11)
	b.custom_minimum_size = Vector2(0, 24)
	return b


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 16, 12, 2, 8))
	margin.add_child(frame)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	frame.add_child(root_v)

	# 顶部汇总栏
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_v.add_child(head)
	var title: Label = Label.new()
	title.text = "图鉴石碑 · 蛊虫总览"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	head.add_child(title)
	_summary_lbl = Label.new()
	_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_lbl.add_theme_font_size_override("font_size", 13)
	_summary_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	head.add_child(_summary_lbl)
	var close_btn: Button = Button.new()
	close_btn.text = "返回大厅"
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	head.add_child(close_btn)

	# 三维筛选栏
	var filter_card: PanelContainer = PanelContainer.new()
	filter_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.08, 0.94), UiTheme.BORDER_BRONZE_DIM, 10, 8, 1, 5))
	root_v.add_child(filter_card)
	var fv: VBoxContainer = VBoxContainer.new()
	fv.add_theme_constant_override("separation", 5)
	filter_card.add_child(fv)

	var top_f_row: HBoxContainer = HBoxContainer.new()
	top_f_row.add_theme_constant_override("separation", 8)
	fv.add_child(top_f_row)
	top_f_row.add_child(_make_row_label("类型："))
	_role_box = HFlowContainer.new()
	_role_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_f_row.add_child(_role_box)
	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "搜索蛊名/流派"
	_search_edit.custom_minimum_size = Vector2(150, 26)
	_search_edit.text_changed.connect(func(txt: String) -> void:
		_search_text = txt
		_refresh_list()
	)
	top_f_row.add_child(_search_edit)
	var reset_btn: Button = Button.new()
	reset_btn.text = "重置筛选"
	reset_btn.add_theme_font_size_override("font_size", 11)
	reset_btn.pressed.connect(reset_filters)
	top_f_row.add_child(reset_btn)

	var tag_row: HBoxContainer = HBoxContainer.new()
	fv.add_child(tag_row)
	tag_row.add_child(_make_row_label("标签："))
	_tag_box = HFlowContainer.new()
	_tag_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_row.add_child(_tag_box)

	var path_row: HBoxContainer = HBoxContainer.new()
	fv.add_child(path_row)
	path_row.add_child(_make_row_label("流派："))
	_path_box = HFlowContainer.new()
	_path_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_row.add_child(_path_box)

	# 主体左右分栏
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root_v.add_child(body)

	var list_panel: PanelContainer = PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(315, 0)
	list_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.08, 0.94), UiTheme.BORDER_BRONZE_DIM, 8, 8, 1, 6))
	body.add_child(list_panel)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_panel.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_list_box)

	_detail = GuCodexDetail.new()
	_detail.equip_main_requested.connect(_on_equip_main)
	_detail.range_test_requested.connect(func(gid: String) -> void:
		visible = false
		range_test_requested.emit(gid)
	)
	body.add_child(_detail)


func _make_row_label(txt: String) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.custom_minimum_size = Vector2(44, 0)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	return l
