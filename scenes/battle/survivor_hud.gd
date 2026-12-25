class_name SurvivorHud
extends CanvasLayer
## 割草战斗 HUD 与暂停/升级/结算弹窗（仅负责展示与信号转发）。

signal pause_pressed()
signal resume_pressed()
signal restart_pressed()
signal exit_pressed()
signal aim_toggled()
signal dmg_text_toggled(enabled: bool)
signal level_up_selected(choice: Dictionary)

var joystick: TouchJoystick = null

var _root: Control = null
var _hp_bar: ProgressBar = null
var _hp_lbl: Label = null
var _ess_bar: ProgressBar = null
var _ess_lbl: Label = null
var _map_lbl: Label = null

var _wave_lbl: Label = null
var _xp_bar: ProgressBar = null
var _xp_lbl: Label = null
var _hint_lbl: Label = null

var _aim_btn: Button = null
var _gu_box: HBoxContainer = null

var _pause_overlay: ColorRect = null
var _pause_aim_chk: CheckBox = null
var _pause_dmg_chk: CheckBox = null

var _level_overlay: ColorRect = null
var _level_cards_box: HBoxContainer = null

var _result_overlay: ColorRect = null
var _result_title: Label = null
var _result_body: Label = null


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.build_theme()
	add_child(_root)

	_build_top_left()
	_build_top_center()
	_build_top_right()
	_build_bottom_controls()
	_build_pause_modal()
	_build_level_up_modal()
	_build_result_modal()


func _build_top_left() -> void:
	var card: PanelContainer = PanelContainer.new()
	card.position = Vector2(12, 10)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL_TRANSLUCENT, UiTheme.BORDER_BRONZE, 10, 8, 1, 6))
	_root.add_child(card)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var avatar: PanelContainer = PanelContainer.new()
	avatar.custom_minimum_size = Vector2(52, 52)
	avatar.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.11, 0.25, 0.20, 1.0), UiTheme.BORDER_GOLD, 0, 0, 2, 26))
	hbox.add_child(avatar)
	var av_lbl: Label = Label.new()
	av_lbl.text = "源"
	av_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av_lbl.add_theme_font_size_override("font_size", 24)
	av_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	avatar.add_child(av_lbl)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)

	var name_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(name_row)
	var name_lbl: Label = Label.new()
	name_lbl.text = GameState.HERO_NAME
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	name_row.add_child(name_lbl)
	_map_lbl = Label.new()
	_map_lbl.text = "· 青茅山"
	_map_lbl.add_theme_font_size_override("font_size", 12)
	_map_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	name_row.add_child(_map_lbl)

	var hp_parts: Dictionary = UiTheme.make_stat_bar(UiTheme.BAR_HP_FILL, UiTheme.BAR_HP_BG, Vector2(180, 18))
	_hp_bar = hp_parts["bar"] as ProgressBar
	_hp_lbl = hp_parts["label"] as Label
	vbox.add_child(_hp_bar)

	var ess_parts: Dictionary = UiTheme.make_stat_bar(UiTheme.BAR_ESS_FILL, UiTheme.BAR_ESS_BG, Vector2(180, 14))
	_ess_bar = ess_parts["bar"] as ProgressBar
	_ess_lbl = ess_parts["label"] as Label
	vbox.add_child(_ess_bar)


func _build_top_center() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -210.0
	panel.offset_right = 210.0
	panel.offset_top = 10.0
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL_TRANSLUCENT, UiTheme.BORDER_BRONZE_DIM, 14, 7, 1, 6))
	_root.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	_wave_lbl = Label.new()
	_wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_lbl.add_theme_font_size_override("font_size", 14)
	_wave_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	_wave_lbl.text = "第 1 波  |  00:30  |  击杀 0  |  Lv.1"
	vbox.add_child(_wave_lbl)

	var xp_parts: Dictionary = UiTheme.make_stat_bar(Color(0.28, 0.72, 0.56, 1.0), Color(0.06, 0.12, 0.10, 1.0), Vector2(360, 14))
	_xp_bar = xp_parts["bar"] as ProgressBar
	_xp_lbl = xp_parts["label"] as Label
	vbox.add_child(_xp_bar)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	_hint_lbl.text = "WASD / 方向键 / 摇杆移动 · 收集玉珠升级三选一"
	vbox.add_child(_hint_lbl)


func _build_top_right() -> void:
	var btn: Button = Button.new()
	btn.text = "暂停 (ESC)"
	btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn.offset_right = -14.0
	btn.offset_left = -112.0
	btn.offset_top = 12.0
	btn.offset_bottom = 48.0
	btn.pressed.connect(func() -> void: pause_pressed.emit())
	_root.add_child(btn)


func _build_bottom_controls() -> void:
	joystick = TouchJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 20.0
	joystick.offset_right = 166.0
	joystick.offset_top = -166.0
	joystick.offset_bottom = -20.0
	_root.add_child(joystick)

	var br_vbox: VBoxContainer = VBoxContainer.new()
	br_vbox.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br_vbox.offset_right = -16.0
	br_vbox.offset_left = -360.0
	br_vbox.offset_top = -110.0
	br_vbox.offset_bottom = -16.0
	br_vbox.alignment = BoxContainer.ALIGNMENT_END
	br_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br_vbox.add_theme_constant_override("separation", 8)
	_root.add_child(br_vbox)

	_gu_box = HBoxContainer.new()
	_gu_box.alignment = BoxContainer.ALIGNMENT_END
	_gu_box.add_theme_constant_override("separation", 6)
	_gu_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br_vbox.add_child(_gu_box)

	var aim_row: HBoxContainer = HBoxContainer.new()
	aim_row.alignment = BoxContainer.ALIGNMENT_END
	aim_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br_vbox.add_child(aim_row)

	_aim_btn = Button.new()
	_aim_btn.text = "瞄准：自动"
	_aim_btn.custom_minimum_size = Vector2(128, 38)
	_aim_btn.pressed.connect(func() -> void: aim_toggled.emit())
	aim_row.add_child(_aim_btn)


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

	for pair: Array in [
		["继续游戏", func() -> void: resume_pressed.emit()],
		["重新开始", func() -> void: restart_pressed.emit()],
		["返回主界面", func() -> void: exit_pressed.emit()],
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
	var card: PanelContainer = _make_center_card(_result_overlay, 380)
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
	exit_btn.text = "返回主界面"
	exit_btn.custom_minimum_size = Vector2(0, 38)
	exit_btn.pressed.connect(func() -> void: exit_pressed.emit())
	box.add_child(exit_btn)


func update_hud(session: SurvivorSession, tables: DataTables, map_title: String, hint_text: String = "") -> void:
	if _map_lbl != null:
		_map_lbl.text = "· %s" % map_title
	_hp_bar.max_value = maxi(1, session.max_hp)
	_hp_bar.value = session.hp
	_hp_lbl.text = "气血 %d / %d" % [session.hp, session.max_hp]

	_ess_bar.max_value = maxi(1, session.max_essence)
	_ess_bar.value = int(round(session.essence))
	_ess_lbl.text = "真元 %d%%" % int(round(session.essence / float(maxi(1, session.max_essence)) * 100.0))

	var rem: int = int(ceil(session.spawner.get_wave_time_remaining()))
	var mm: int = rem / 60
	var ss: int = rem % 60
	_wave_lbl.text = "第 %d 波  |  %02d:%02d  |  击杀 %d  |  元石 %d" % [
		session.spawner.get_display_wave_number(), mm, ss, session.kills, session.stones_earned
	]

	_xp_bar.max_value = maxi(1, session.progression.xp_to_next)
	_xp_bar.value = session.progression.xp
	_xp_lbl.text = "Lv.%d  (%d / %d)" % [session.progression.level, session.progression.xp, session.progression.xp_to_next]

	if not hint_text.is_empty():
		_hint_lbl.text = hint_text

	_aim_btn.text = "瞄准：自动" if session.auto_aim else "瞄准：手动"

	for c: Node in _gu_box.get_children():
		c.queue_free()
	for gid: String in SurvivorProgression.MVP_GU_POOL:
		var r: int = session.progression.get_gu_rank(gid)
		if r <= 0:
			continue
		var gdef: GuDef = tables.get_gu(gid) if tables != null else null
		var gname: String = gdef.name if gdef != null else gid
		var pill: PanelContainer = PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.08, 0.16, 0.14, 0.92), UiTheme.BORDER_GOLD, 9, 4, 1, 5))
		var lbl: Label = Label.new()
		lbl.text = "%s %d转" % [gname, r]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
		pill.add_child(lbl)
		_gu_box.add_child(pill)


func set_pause_visible(show_modal: bool, auto_aim: bool, show_dmg: bool) -> void:
	_pause_overlay.visible = false
	_pause_aim_chk.set_pressed_no_signal(auto_aim)
	_pause_dmg_chk.set_pressed_no_signal(show_dmg)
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


func show_result(summary: Dictionary) -> void:
	var vic: bool = bool(summary.get("victory", false))
	_result_title.text = "试炼凯旋" if vic else "身死道消"
	_result_title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD if vic else Color(0.95, 0.35, 0.32, 1.0))
	var sec: int = int(round(float(summary.get("elapsed_sec", 0.0))))
	_result_body.text = (
		"存活时间：%02d:%02d\n" % [sec / 60, sec % 60]
		+ "到达波次：第 %d 波  |  等级：Lv.%d\n" % [int(summary.get("wave_reached", 1)), int(summary.get("level_reached", 1))]
		+ "累计击杀：%d  |  总伤害：%d\n" % [int(summary.get("kills", 0)), int(summary.get("damage_dealt", 0))]
		+ "本局获得元石：+%d（已写入永久存档）" % int(summary.get("stones_earned", 0))
	)
	_result_overlay.visible = true


func hide_all_modals() -> void:
	_pause_overlay.visible = false
	_level_overlay.visible = false
	_result_overlay.visible = false


func _make_backdrop() -> ColorRect:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.04, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.visible = false
	_root.add_child(bg)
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
