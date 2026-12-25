class_name GuCodexDetail
extends PanelContainer
## 蛊虫图鉴右侧详情区：基础信息、1~4 转切换与动态演示画布、4 档数值对比、设为默认主攻与前往靶场。

signal equip_main_requested(gu_id: String)
signal range_test_requested(gu_id: String)

var _tables: DataTables = null
var _chapters: Array[ChapterDef] = []
var _current_gu: GuDef = null
var _selected_rank: int = 1

var _icon_rect: TextureRect = null
var _icon_badge: PanelContainer = null
var _icon_glyph: Label = null
var _title_lbl: Label = null
var _meta_lbl: Label = null
var _desc_lbl: Label = null
var _unlock_lbl: Label = null
var _rank_btns: Dictionary = {}
var _preview: GuTierPreview = null
var _strip_lbl: Label = null
var _stat_lbl: Label = null
var _equip_btn: Button = null
var _range_btn: Button = null


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.06, 0.11, 0.09, 0.96), UiTheme.BORDER_BRONZE_DIM, 16, 14, 1, 6))
	_build_ui()


func show_gu(gu_def: GuDef, tables: DataTables, chapters: Array[ChapterDef], keep_rank: bool = false) -> void:
	_tables = tables
	_chapters = chapters
	_current_gu = gu_def
	if not keep_rank:
		_selected_rank = 1
	if gu_def == null:
		_title_lbl.text = "未选中蛊虫"
		_meta_lbl.text = ""
		_desc_lbl.text = "请调整筛选条件，或从左侧列表选择一只蛊虫查看详情。"
		_unlock_lbl.text = ""
		_strip_lbl.text = ""
		_stat_lbl.text = ""
		_equip_btn.disabled = true
		_range_btn.visible = false
		_preview.setup_preview(null, 1)
		return

	_update_icon(gu_def)
	var pdef: PathDef = tables.get_path(gu_def.path_id) if tables != null else null
	var pname: String = pdef.name if pdef != null else gu_def.path_id
	var role_txt: String = GuCodexFilter.get_role_label(gu_def.get_effective_role())
	var curated_txt: String = "精配实装" if not gu_def.tier_stats.is_empty() else "图鉴预览"
	var tags_txt: String = " / ".join(gu_def.get_effective_gallery_tags())
	_title_lbl.text = gu_def.name
	_meta_lbl.text = "%s  ·  %s  ·  %s  ·  标签：%s" % [pname, role_txt, curated_txt, tags_txt]
	_desc_lbl.text = gu_def.description if not gu_def.description.is_empty() else "南疆流传的奇异蛊虫。"
	_unlock_lbl.text = "获取 / 解锁：%s" % GuCodexFilter.get_unlock_text(gu_def, GameState.meta, _chapters)

	_select_rank(_selected_rank)
	_refresh_action_buttons()


func _select_rank(rank_num: int) -> void:
	_selected_rank = clampi(rank_num, 1, 4)
	for r_v: Variant in _rank_btns.keys():
		var b: Button = _rank_btns[r_v] as Button
		b.add_theme_color_override("font_color", UiTheme.TEXT_GOLD if int(r_v) == _selected_rank else UiTheme.TEXT_IVORY)
	if _current_gu == null:
		return
	_preview.setup_preview(_current_gu, _selected_rank)
	var parts: Array[String] = []
	for r: int in range(1, 5):
		var st: Dictionary = _current_gu.get_tier_stat(r)
		parts.append("%d转(伤%d/弹%d)" % [r, int(st.get("damage", 0)), int(st.get("projectiles", 0))])
	_strip_lbl.text = "四档速览：" + "  |  ".join(parts)

	var cur: Dictionary = _current_gu.get_tier_stat(_selected_rank)
	var src_hint: String = "" if not _current_gu.tier_stats.is_empty() else "（图鉴预览估算）"
	_stat_lbl.text = (
		"【%d转参数】%s  伤害：%d  |  冷却：%.2fs  |  射程：%.0f  |  弹道：%d  |  穿透：%d  |  范围：%.0f\n说明：%s" % [
			_selected_rank,
			src_hint,
			int(cur.get("damage", 0)),
			float(cur.get("cooldown", 0.0)),
			float(cur.get("range", 0.0)),
			int(cur.get("projectiles", 0)),
			int(cur.get("pierce", 0)),
			float(cur.get("area_radius", 0.0)),
			str(cur.get("note", "基础效果")),
		]
	)


func _refresh_action_buttons() -> void:
	if _current_gu == null:
		_equip_btn.disabled = true
		_range_btn.visible = false
		return
	var meta: MetaProgress = GameState.meta
	if meta.default_main_gu_id == _current_gu.id:
		_equip_btn.text = "已设为默认主攻蛊"
		_equip_btn.disabled = true
	elif GuCodexFilter.can_equip_as_main(_current_gu, meta):
		_equip_btn.text = "设为默认开局主攻"
		_equip_btn.disabled = false
	elif not meta.is_gu_unlocked(_current_gu.id):
		_equip_btn.text = GuCodexFilter.get_unlock_text(_current_gu, meta, _chapters)
		_equip_btn.disabled = true
	else:
		_equip_btn.text = "非主攻蛊，不可设为主攻"
		_equip_btn.disabled = true
	_range_btn.visible = GuCodexFilter.can_test_in_range(_current_gu)


func _update_icon(gu_def: GuDef) -> void:
	var icon_path: String = "res://assets/art/gu_icons/%s.png" % gu_def.id
	if ResourceLoader.exists(icon_path):
		_icon_rect.texture = load(icon_path) as Texture2D
		_icon_rect.visible = true
		_icon_badge.visible = false
	else:
		_icon_rect.visible = false
		_icon_badge.visible = true
		_icon_glyph.text = gu_def.name.substr(0, 1)


func _build_ui() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	add_child(box)

	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)

	_icon_rect = TextureRect.new()
	_icon_rect.custom_minimum_size = Vector2(56, 56)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.visible = false
	head.add_child(_icon_rect)

	_icon_badge = PanelContainer.new()
	_icon_badge.custom_minimum_size = Vector2(56, 56)
	_icon_badge.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.11, 0.24, 0.20, 1.0), UiTheme.BORDER_GOLD, 0, 0, 2, 28))
	head.add_child(_icon_badge)
	_icon_glyph = Label.new()
	_icon_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icon_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_icon_glyph.add_theme_font_size_override("font_size", 24)
	_icon_glyph.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	_icon_badge.add_child(_icon_glyph)

	var info_v: VBoxContainer = VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 3)
	head.add_child(info_v)
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	info_v.add_child(_title_lbl)
	_meta_lbl = Label.new()
	_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meta_lbl.add_theme_font_size_override("font_size", 12)
	_meta_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	info_v.add_child(_meta_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(_desc_lbl)

	_unlock_lbl = Label.new()
	_unlock_lbl.add_theme_font_size_override("font_size", 12)
	_unlock_lbl.add_theme_color_override("font_color", Color(0.62, 0.86, 0.72, 1.0))
	box.add_child(_unlock_lbl)

	var rank_row: HBoxContainer = HBoxContainer.new()
	rank_row.add_theme_constant_override("separation", 8)
	box.add_child(rank_row)
	var rank_names: Array[String] = ["一转", "二转", "三转", "四转"]
	for i: int in range(4):
		var r: int = i + 1
		var b: Button = Button.new()
		b.text = rank_names[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.pressed.connect(func() -> void: _select_rank(r))
		rank_row.add_child(b)
		_rank_btns[r] = b

	_preview = GuTierPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_preview)

	_strip_lbl = Label.new()
	_strip_lbl.add_theme_font_size_override("font_size", 11)
	_strip_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(_strip_lbl)

	_stat_lbl = Label.new()
	_stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stat_lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(_stat_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	box.add_child(btn_row)
	_equip_btn = Button.new()
	_equip_btn.text = "设为默认开局主攻"
	_equip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_btn.custom_minimum_size = Vector2(0, 38)
	_equip_btn.pressed.connect(func() -> void:
		if _current_gu != null:
			equip_main_requested.emit(_current_gu.id)
	)
	btn_row.add_child(_equip_btn)

	_range_btn = Button.new()
	_range_btn.text = "前往试蛊靶场测试"
	_range_btn.custom_minimum_size = Vector2(154, 38)
	_range_btn.pressed.connect(func() -> void:
		if _current_gu != null:
			range_test_requested.emit(_current_gu.id)
	)
	btn_row.add_child(_range_btn)
