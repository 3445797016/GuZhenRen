class_name SurvivorModals
extends Control
## 割草战斗弹窗集合子组件：暂停菜单、升级 3 选 1 强化、死亡/结算弹窗。

signal resume_pressed()
signal restart_pressed()
signal exit_pressed()
signal aim_toggled()
signal dmg_text_toggled(enabled: bool)
signal touch_toggled(enabled: bool)
signal level_up_selected(choice: Dictionary)

var _pause_overlay: ColorRect = null
var _pause_aim_chk: CheckBox = null
var _pause_dmg_chk: CheckBox = null
var _pause_touch_chk: CheckBox = null

var _level_overlay: ColorRect = null
var _level_cards_box: HBoxContainer = null

var _result_overlay: ColorRect = null
var _result_title: Label = null
var _result_body: Label = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_pause_modal()
	_build_level_up_modal()
	_build_result_modal()


func set_pause_visible(show_modal: bool, auto_aim: bool, show_dmg: bool, show_touch: bool = true) -> void:
	_pause_overlay.visible = false
	_pause_aim_chk.set_pressed_no_signal(auto_aim)
	_pause_dmg_chk.set_pressed_no_signal(show_dmg)
	_pause_touch_chk.set_pressed_no_signal(show_touch)
	_pause_overlay.visible = show_modal


func show_level_up_choices(choices: Array[Dictionary]) -> void:
	for c: Node in _level_cards_box.get_children():
		c.queue_free()
	for ch: Dictionary in choices:
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(204, 175)
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.09, 0.17, 0.14, 0.98), UiTheme.BORDER_GOLD, 12, 12, 2, 6))
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		card.add_child(v)

		var badge: Label = Label.new()
		var kind: String = str(ch.get("kind", ""))
		badge.text = "获取新蛊" if kind == "gu_acquire" else ("升转强化" if kind == "gu_upgrade" else "补给强化")
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 12)
		badge.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		v.add_child(badge)

		var nm: Label = Label.new()
		var to_r: int = int(ch.get("to_rank", 0))
		nm.text = ("%s · %d转" % [str(ch["name"]), to_r]) if to_r > 0 else str(ch["name"])
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 17)
		nm.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
		v.add_child(nm)

		var desc: Label = Label.new()
		desc.text = str(ch.get("desc", ""))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 13)
		v.add_child(desc)

		var pick_btn: Button = Button.new()
		pick_btn.text = "选择"
		pick_btn.custom_minimum_size = Vector2(0, 34)
		var captured: Dictionary = ch.duplicate(true)
		pick_btn.pressed.connect(func() -> void: level_up_selected.emit(captured))
		v.add_child(pick_btn)
		_level_cards_box.add_child(card)
	_level_overlay.visible = true


func hide_level_up() -> void:
	_level_overlay.visible = false


func show_result(summary: Dictionary, tables: DataTables = null) -> void:
	var vic: bool = bool(summary.get("victory", false))
	var mode: String = str(summary.get("mode", "normal"))
	if mode == "endless":
		_result_title.text = "无尽落幕"
		_result_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	else:
		_result_title.text = "试炼凯旋" if vic else "身死道消"
		_result_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD if vic else Color(0.95, 0.35, 0.32, 1.0))

	var sec: int = int(round(float(summary.get("elapsed_sec", 0.0))))
	var unlock_line: String = ""
	var raw_unlocked: Variant = summary.get("newly_unlocked_gu_ids", [])
	if raw_unlocked is Array and not (raw_unlocked as Array).is_empty():
		var names: Array[String] = []
		for gid_v: Variant in (raw_unlocked as Array):
			var gid: String = str(gid_v)
			var gd: GuDef = tables.get_gu(gid) if tables != null else null
			names.append(gd.name if gd != null else gid)
		unlock_line = "\n新解锁蛊虫：%s" % "、".join(names)

	_result_body.text = (
		"存活时间：%02d:%02d\n" % [sec / 60, sec % 60]
		+ "到达波次：第 %d 波  |  等级：Lv.%d\n" % [int(summary.get("wave_reached", 1)), int(summary.get("level_reached", 1))]
		+ "累计击杀：%d  |  总伤害：%d\n" % [int(summary.get("kills", 0)), int(summary.get("damage_dealt", 0))]
		+ "本局获得元石：+%d（已写入永久存档）" % int(summary.get("stones_earned", 0))
		+ unlock_line
	)
	_result_overlay.visible = true


func hide_all() -> void:
	_pause_overlay.visible = false
	_level_overlay.visible = false
	_result_overlay.visible = false


func _build_pause_modal() -> void:
	_pause_overlay = _make_backdrop()
	var card: PanelContainer = _make_center_card(_pause_overlay, 320)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "已暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	box.add_child(title)

	_pause_aim_chk = CheckBox.new()
	_pause_aim_chk.text = "自动瞄准最近敌人"
	_pause_aim_chk.toggled.connect(func(_on: bool) -> void:
		if _pause_overlay.visible:
			aim_toggled.emit()
	)
	box.add_child(_pause_aim_chk)

	_pause_dmg_chk = CheckBox.new()
	_pause_dmg_chk.text = "显示白色伤害飘字"
	_pause_dmg_chk.toggled.connect(func(on: bool) -> void: dmg_text_toggled.emit(on))
	box.add_child(_pause_dmg_chk)

	_pause_touch_chk = CheckBox.new()
	_pause_touch_chk.text = "显示触控虚拟摇杆"
	_pause_touch_chk.toggled.connect(func(on: bool) -> void: touch_toggled.emit(on))
	box.add_child(_pause_touch_chk)

	for pair: Array in [
		["继续游戏", func() -> void: resume_pressed.emit()],
		["重新开始", func() -> void: restart_pressed.emit()],
		["返回营地大厅", func() -> void: exit_pressed.emit()],
	]:
		var b: Button = Button.new()
		b.text = str(pair[0])
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(pair[1] as Callable)
		box.add_child(b)


func _build_level_up_modal() -> void:
	_level_overlay = _make_backdrop()
	var card: PanelContainer = _make_center_card(_level_overlay, 700)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var title: Label = Label.new()
	title.text = "空窍晋升 · 择一强化"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	box.add_child(title)

	_level_cards_box = HBoxContainer.new()
	_level_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_level_cards_box.add_theme_constant_override("separation", 12)
	box.add_child(_level_cards_box)


func _build_result_modal() -> void:
	_result_overlay = _make_backdrop()
	var card: PanelContainer = _make_center_card(_result_overlay, 390)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 26)
	_result_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	box.add_child(_result_title)

	_result_body = Label.new()
	_result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_body.add_theme_font_size_override("font_size", 15)
	box.add_child(_result_body)

	var retry_btn: Button = Button.new()
	retry_btn.text = "重新挑战"
	retry_btn.custom_minimum_size = Vector2(0, 40)
	retry_btn.pressed.connect(func() -> void: restart_pressed.emit())
	box.add_child(retry_btn)

	var exit_btn: Button = Button.new()
	exit_btn.text = "返回营地大厅"
	exit_btn.custom_minimum_size = Vector2(0, 38)
	exit_btn.pressed.connect(func() -> void: exit_pressed.emit())
	box.add_child(exit_btn)


func _make_backdrop() -> ColorRect:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.04, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.visible = false
	add_child(bg)
	return bg


func _make_center_card(parent: Node, min_w: int) -> PanelContainer:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(float(min_w), 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL, UiTheme.BORDER_BRONZE, 24, 20, 2, 8))
	center.add_child(card)
	return card
