class_name VillageStoryOverlay
extends Control
## 山寨内嵌剧情演出弹窗：直接展示 qingmao.png / academy.png 原画四格、原著对白与分支推演。

signal finished(milestone_id: String)

const SHEETS: Array[Texture2D] = [
	preload("res://assets/art/qingmao.png"),
	preload("res://assets/art/academy.png"),
]

var _story: VillageStory = null
var _milestone_id: String = ""
var _queue: Array[Dictionary] = []
var _index: int = 0
var _deduce_page: Dictionary = {}

var _art_view: TextureRect = null
var _area_lbl: Label = null
var _title_lbl: Label = null
var _body_lbl: Label = null
var _hint_lbl: Label = null
var _choices_box: VBoxContainer = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


## 打开指定山寨里程碑的插画剧情（如序幕、开窍、舅父分家、花酒影壁、春秋蝉苏醒）。
func open_milestone(story: VillageStory, milestone_id: String) -> bool:
	_story = story
	_milestone_id = milestone_id
	_deduce_page = {}
	_queue = story.get_milestone_pages(milestone_id) if story != null else []
	_index = 0
	if _queue.is_empty():
		return false
	visible = true
	_render_current()
	return true


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.05, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(980, 560)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.09, 0.98), UiTheme.BORDER_GOLD, 22, 18, 2, 10))
	center.add_child(card)

	var root_h: HBoxContainer = HBoxContainer.new()
	root_h.add_theme_constant_override("separation", 20)
	card.add_child(root_h)

	var left_frame: PanelContainer = PanelContainer.new()
	left_frame.custom_minimum_size = Vector2(460, 510)
	left_frame.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.03, 0.06, 0.06, 1.0), UiTheme.BORDER_BRONZE, 6, 6, 1, 6))
	root_h.add_child(left_frame)

	_art_view = TextureRect.new()
	_art_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.add_child(_art_view)

	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	root_h.add_child(right_v)

	var top_row: HBoxContainer = HBoxContainer.new()
	right_v.add_child(top_row)
	_area_lbl = Label.new()
	_area_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_area_lbl.add_theme_font_size_override("font_size", 14)
	_area_lbl.add_theme_color_override("font_color", Color("99e9ce"))
	top_row.add_child(_area_lbl)
	var skip_btn: Button = Button.new()
	skip_btn.text = "跳过剧情"
	skip_btn.pressed.connect(_close)
	top_row.add_child(skip_btn)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	right_v.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("font_size", 16)
	_body_lbl.add_theme_color_override("font_color", Color("fff6d9"))
	right_v.add_child(_body_lbl)

	var hint_panel: PanelContainer = PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.08, 0.14, 0.12, 0.94), UiTheme.BORDER_BRONZE_DIM, 12, 10, 1, 6))
	right_v.add_child(hint_panel)
	_hint_lbl = Label.new()
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color("d8c499"))
	hint_panel.add_child(_hint_lbl)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 8)
	right_v.add_child(_choices_box)


func _render_current() -> void:
	var page: Dictionary = _deduce_page if not _deduce_page.is_empty() else _queue[_index]
	var art_idx: int = clampi(int(page.get("art", 0)), 0, 7)
	var sheet: Texture2D = SHEETS[art_idx >> 2]
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sheet
	var cell: Vector2 = sheet.get_size() * 0.5
	var origin: Vector2 = cell * Vector2(art_idx % 2, (art_idx >> 1) % 2)
	atlas.region = Rect2(origin, cell).grow(-2.0)
	_art_view.texture = atlas

	_area_lbl.text = str(page.get("area", "青茅山 · 古月山寨"))
	_title_lbl.text = str(page.get("title", ""))
	_body_lbl.text = str(page.get("body", ""))
	var hint_text: String = str(page.get("hint", ""))
	_hint_lbl.text = "前世直觉：%s" % hint_text if not hint_text.is_empty() else ""

	for c: Node in _choices_box.get_children():
		c.queue_free()

	if bool(page.get("fail", false)):
		var retry: Button = _make_choice_btn("回溯刚才的抉择（重选）", true)
		retry.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			_deduce_page = {}
			_render_current()
		)
		_choices_box.add_child(retry)
		return

	var raw_choices: Array = page.get("choices", []) as Array
	if raw_choices.size() > 1 and _story != null:
		for raw_c: Variant in raw_choices:
			if not raw_c is Dictionary:
				continue
			var choice: Dictionary = raw_c as Dictionary
			var target_id: String = str(choice.get("to", ""))
			var target_page: Dictionary = _story.get_page(target_id)
			var is_fail: bool = bool(target_page.get("fail", false))
			var btn: Button = _make_choice_btn(str(choice.get("text", "继续")), not is_fail)
			btn.pressed.connect(func() -> void:
				AudioManager.play("ui_click")
				if is_fail:
					_deduce_page = target_page
					_render_current()
				else:
					_advance()
			)
			_choices_box.add_child(btn)
		return

	var label_txt: String = "继续"
	if not raw_choices.is_empty() and raw_choices[0] is Dictionary:
		label_txt = str((raw_choices[0] as Dictionary).get("text", "继续"))
	elif _index >= _queue.size() - 1:
		label_txt = "收拢心神，返回山寨"
	var next_btn: Button = _make_choice_btn(label_txt, true)
	next_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_advance()
	)
	_choices_box.add_child(next_btn)


func _make_choice_btn(text_val: String, highlight: bool) -> Button:
	var b: Button = Button.new()
	b.text = text_val
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 15)
	var border: Color = UiTheme.BORDER_GOLD if highlight else UiTheme.BORDER_BRONZE
	b.add_theme_stylebox_override("normal", UiTheme.make_panel_style(Color(0.09, 0.17, 0.15, 0.96), border, 14, 8, 1, 6))
	b.add_theme_stylebox_override("hover", UiTheme.make_panel_style(Color(0.16, 0.29, 0.25, 0.98), UiTheme.BORDER_GOLD, 14, 8, 2, 6))
	return b


func _advance() -> void:
	_deduce_page = {}
	_index += 1
	if _index >= _queue.size():
		_close()
	else:
		_render_current()


func _close() -> void:
	visible = false
	finished.emit(_milestone_id)
