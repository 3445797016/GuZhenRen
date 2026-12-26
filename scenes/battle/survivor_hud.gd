class_name SurvivorHud
extends CanvasLayer
## 割草战斗 HUD（委托 SurvivorModals 管理弹窗、SurvivorRangePanel 管理靶场面板）。

signal pause_pressed()
signal resume_pressed()
signal restart_pressed()
signal exit_pressed()
signal aim_toggled()
signal dmg_text_toggled(enabled: bool)
signal touch_toggled(enabled: bool)
signal level_up_selected(choice: Dictionary)
signal range_loadout_changed(main_gu_id: String, tier_rank: int, boar_rank: int)
signal range_mobs_toggled(enabled: bool)
signal range_reset_pressed()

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
var _low_hp_vignette: LowHpVignette = null
var _modals: SurvivorModals = null
var _range_panel: SurvivorRangePanel = null


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.build_theme()
	add_child(_root)

	_low_hp_vignette = LowHpVignette.new()
	_root.add_child(_low_hp_vignette)

	_build_top_left()
	_build_top_center()
	_build_top_right()
	_build_bottom_controls()
	_build_range_panel()

	_modals = SurvivorModals.new()
	_modals.resume_pressed.connect(func() -> void: resume_pressed.emit())
	_modals.restart_pressed.connect(func() -> void: restart_pressed.emit())
	_modals.exit_pressed.connect(func() -> void: exit_pressed.emit())
	_modals.aim_toggled.connect(func() -> void: aim_toggled.emit())
	_modals.dmg_text_toggled.connect(func(on: bool) -> void: dmg_text_toggled.emit(on))
	_modals.touch_toggled.connect(func(on: bool) -> void:
		set_joystick_visible(on)
		touch_toggled.emit(on)
	)
	_modals.level_up_selected.connect(func(ch: Dictionary) -> void: level_up_selected.emit(ch))
	_root.add_child(_modals)


func set_joystick_visible(visible_on: bool) -> void:
	if joystick != null:
		joystick.visible = visible_on
		if not visible_on:
			joystick.reset()


func set_range_mode(enabled: bool, main_gu_id: String = "lunar_blade_gu", tier_rank: int = 1, boar_rank: int = 0) -> void:
	if _range_panel != null:
		_range_panel.visible = enabled
		if enabled:
			_range_panel.sync_selection(main_gu_id, tier_rank, boar_rank)


func update_range_stats(snapshot: Dictionary, gu_name: String, tier_rank: int) -> void:
	if _range_panel != null and _range_panel.visible:
		_range_panel.update_stats(snapshot, gu_name, tier_rank)


func update_hud(session: SurvivorSession, tables: DataTables, map_title: String, hint_text: String = "") -> void:
	if _map_lbl != null:
		_map_lbl.text = "· %s" % map_title
	_hp_bar.max_value = maxi(1, session.max_hp)
	_hp_bar.value = session.hp
	_hp_lbl.text = "气血 %d / %d" % [session.hp, session.max_hp]
	if _low_hp_vignette != null:
		var ratio: float = float(session.hp) / float(maxi(1, session.max_hp))
		_low_hp_vignette.set_hp_ratio(1.0 if session.mode == "range" else ratio)

	_ess_bar.max_value = maxi(1, session.max_essence)
	_ess_bar.value = int(round(session.essence))
	_ess_lbl.text = "真元 %d%%" % int(round(session.essence / float(maxi(1, session.max_essence)) * 100.0))

	if session.mode == "range":
		_wave_lbl.text = "试蛊靶场  |  随时切换蛊虫与转数  |  不死模式"
	elif session.mode == "endless":
		var el: int = int(round(session.spawner.total_elapsed))
		_wave_lbl.text = "无尽 第%d轮·%d波  |  %02d:%02d  |  击杀 %d  |  元石 %d" % [
			session.spawner.loop_count + 1, session.spawner.get_display_wave_number(), el / 60, el % 60, session.kills, session.stones_earned
		]
	else:
		var rem: int = int(ceil(session.spawner.get_wave_time_remaining()))
		var tag: String = "[精英] " if session.mode == "elite" else ""
		_wave_lbl.text = "%s第 %d 波  |  %02d:%02d  |  击杀 %d  |  元石 %d" % [
			tag, session.spawner.get_display_wave_number(), rem / 60, rem % 60, session.kills, session.stones_earned
		]

	_xp_bar.max_value = maxi(1, session.progression.xp_to_next)
	_xp_bar.value = session.progression.xp
	_xp_lbl.text = "Lv.%d  (%d / %d)" % [session.progression.level, session.progression.xp, session.progression.xp_to_next]

	if not hint_text.is_empty():
		_hint_lbl.text = hint_text

	_aim_btn.text = "瞄准：自动" if session.auto_aim else "瞄准：手动"

	for c: Node in _gu_box.get_children():
		_gu_box.remove_child(c)
		c.free()
	for gid: String in SurvivorProgression.MVP_GU_POOL:
		var r: int = session.progression.get_gu_rank(gid)
		if r <= 0:
			continue
		var gdef: GuDef = tables.get_gu(gid) if tables != null else null
		var pill: PanelContainer = PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.08, 0.16, 0.14, 0.92), UiTheme.BORDER_GOLD, 9, 4, 1, 5))
		var lbl: Label = Label.new()
		lbl.text = "%s %d转" % [gdef.name if gdef != null else gid, r]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
		pill.add_child(lbl)
		_gu_box.add_child(pill)


func set_pause_visible(show_modal: bool, auto_aim: bool, show_dmg: bool, show_touch: bool = true) -> void:
	_modals.set_pause_visible(show_modal, auto_aim, show_dmg, show_touch)


func show_level_up_choices(choices: Array[Dictionary]) -> void:
	_modals.show_level_up_choices(choices)


func hide_level_up() -> void:
	_modals.hide_level_up()


func show_result(summary: Dictionary, tables: DataTables = null) -> void:
	_modals.show_result(summary, tables)


func hide_all_modals() -> void:
	_modals.hide_all()


func _build_top_left() -> void:
	var card: PanelContainer = PanelContainer.new()
	card.position = Vector2(12, 10)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.035, 0.075, 0.066, 0.95), UiTheme.BORDER_BRONZE, 10, 8, 1, 6))
	_root.add_child(card)
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)
	var avatar: PanelContainer = PanelContainer.new()
	avatar.custom_minimum_size = Vector2(54, 54)
	avatar.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	avatar.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.07, 0.14, 0.12, 1.0), UiTheme.BORDER_GOLD, 2, 2, 2, 8))
	hbox.add_child(avatar)
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = SurvivorAssetLoader.get_hero_portrait_texture()
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.custom_minimum_size = Vector2(48, 48)
	avatar.add_child(portrait)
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
	_map_lbl.add_theme_font_size_override("font_size", 12)
	_map_lbl.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
	name_row.add_child(_map_lbl)
	var hp_parts: Dictionary = UiTheme.make_stat_bar(UiTheme.BAR_HP_FILL, UiTheme.BAR_HP_BG, Vector2(186, 18))
	_hp_bar = hp_parts["bar"] as ProgressBar
	_hp_lbl = hp_parts["label"] as Label
	vbox.add_child(_hp_bar)
	var ess_parts: Dictionary = UiTheme.make_stat_bar(UiTheme.BAR_ESS_FILL, UiTheme.BAR_ESS_BG, Vector2(186, 15))
	_ess_bar = ess_parts["bar"] as ProgressBar
	_ess_lbl = ess_parts["label"] as Label
	vbox.add_child(_ess_bar)


func _build_top_center() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -230.0
	panel.offset_right = 230.0
	panel.offset_top = 10.0
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.035, 0.075, 0.066, 0.94), UiTheme.BORDER_BRONZE_DIM, 14, 8, 1, 6))
	_root.add_child(panel)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	panel.add_child(vbox)
	_wave_lbl = Label.new()
	_wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_lbl.add_theme_font_size_override("font_size", 14)
	_wave_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	vbox.add_child(_wave_lbl)
	# 将 Lv / 经验文字独立置于细进度条上方，彻底消除压边框问题
	_xp_lbl = Label.new()
	_xp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_lbl.add_theme_font_size_override("font_size", 11)
	_xp_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 0.84, 0.96))
	vbox.add_child(_xp_lbl)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(400, 10)
	_xp_bar.show_percentage = false
	var xp_bg: StyleBoxFlat = StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.05, 0.11, 0.09, 1.0)
	xp_bg.border_color = Color(0.28, 0.44, 0.36, 0.85)
	xp_bg.set_border_width_all(1)
	xp_bg.set_corner_radius_all(4)
	var xp_fill: StyleBoxFlat = StyleBoxFlat.new()
	xp_fill.bg_color = Color(0.28, 0.78, 0.56, 1.0)
	xp_fill.set_corner_radius_all(3)
	_xp_bar.add_theme_stylebox_override("background", xp_bg)
	_xp_bar.add_theme_stylebox_override("fill", xp_fill)
	vbox.add_child(_xp_bar)
	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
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


func _build_range_panel() -> void:
	_range_panel = SurvivorRangePanel.new()
	_range_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_range_panel.offset_right = -14.0
	_range_panel.offset_left = -266.0
	_range_panel.offset_top = 58.0
	_range_panel.visible = false
	_range_panel.loadout_changed.connect(func(gid: String, r: int, br: int) -> void: range_loadout_changed.emit(gid, r, br))
	_range_panel.moving_mobs_toggled.connect(func(on: bool) -> void: range_mobs_toggled.emit(on))
	_range_panel.reset_stats_pressed.connect(func() -> void: range_reset_pressed.emit())
	_root.add_child(_range_panel)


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
	br_vbox.offset_left = -380.0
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
