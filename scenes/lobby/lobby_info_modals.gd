class_name LobbyInfoModals
extends Control
## 营地大厅辅助面板集合：图鉴石碑（Phase 4 预览占位）、道心石碑（存档与设置）、炼蛊台与传功长老占位。

signal closed()
signal settings_changed()
signal render_mode_switch_requested(target_mode: String)
signal village_mode_requested()
signal story_mode_requested()
signal legacy_mode_requested()

var _backdrop: ColorRect = null
var _title_lbl: Label = null
var _body_lbl: Label = null
var _settings_box: VBoxContainer = null
var _vol_slider: HSlider = null
var _aim_chk: CheckBox = null
var _dmg_chk: CheckBox = null
var _touch_chk: CheckBox = null
var _render_btn: Button = null
var _current_render_mode: String = "3d"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func show_simple(title_text: String, body_text: String) -> void:
	_title_lbl.text = title_text
	_body_lbl.text = body_text
	_settings_box.visible = false
	_backdrop.visible = true


func show_heart_stele(chapters: Array[ChapterDef], total_gu_count: int, current_render_mode: String = "") -> void:
	var meta: MetaProgress = GameState.meta
	if not current_render_mode.is_empty():
		_current_render_mode = current_render_mode
	else:
		_current_render_mode = str(meta.settings.get("render_mode", "3d"))
	var cleared_normal: int = 0
	var cleared_elite: int = 0
	var best_endless: int = 0
	for ch: ChapterDef in chapters:
		var p: Dictionary = meta.get_chapter_progress(ch.id)
		if bool(p.get("normal_cleared", false)):
			cleared_normal += 1
		if bool(p.get("elite_cleared", false)):
			cleared_elite += 1
		best_endless = maxi(best_endless, int(p.get("best_endless_sec", 0)))

	_title_lbl.text = "道心石碑 · 进度与设置"
	_body_lbl.text = (
		"永久元石：%d\n" % meta.meta_stones
		+ "已解锁蛊虫：%d / %d\n" % [meta.unlocked_gu_ids.size(), total_gu_count]
		+ "普通试炼通关：%d / %d 章  |  精英通关：%d / %d 章\n" % [cleared_normal, chapters.size(), cleared_elite, chapters.size()]
		+ "无尽最佳存活：%02d:%02d\n" % [best_endless / 60, best_endless % 60]
		+ "当前默认主攻蛊：%s" % meta.default_main_gu_id
	)
	_vol_slider.set_value_no_signal(float(meta.settings.get("master_volume", 0.8)))
	_aim_chk.set_pressed_no_signal(bool(meta.settings.get("auto_aim", true)))
	_dmg_chk.set_pressed_no_signal(bool(meta.settings.get("show_damage_numbers", true)))
	_touch_chk.set_pressed_no_signal(bool(meta.settings.get("touch_controls", true)))
	if _render_btn != null:
		_render_btn.text = "渲染模式：2.5D 透视（点击切换 2D 俯视）" if _current_render_mode == "3d" else "渲染模式：2D 俯视（点击切换 2.5D 透视）"
	_settings_box.visible = true
	_backdrop.visible = true


func hide_all() -> void:
	_backdrop.visible = false


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.02, 0.05, 0.04, 0.76)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(470, 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL, UiTheme.BORDER_BRONZE, 24, 20, 2, 8))
	center.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	box.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 14)
	box.add_child(_body_lbl)

	_settings_box = VBoxContainer.new()
	_settings_box.visible = false
	_settings_box.add_theme_constant_override("separation", 7)
	box.add_child(_settings_box)

	var vl: Label = Label.new()
	vl.text = "主音量（拉动可实时试听程序化音效，0 为静音）："
	vl.add_theme_font_size_override("font_size", 13)
	_settings_box.add_child(vl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_master_volume(v, true)
		AudioManager.play("ui_click", 0.0)
		SaveManager.save_meta(GameState.meta)
		settings_changed.emit()
	)
	_settings_box.add_child(_vol_slider)

	_aim_chk = CheckBox.new()
	_aim_chk.text = "战斗默认自动瞄准最近敌人"
	_aim_chk.toggled.connect(func(on: bool) -> void:
		GameState.meta.settings["auto_aim"] = on
		SaveManager.save_meta(GameState.meta)
		settings_changed.emit()
	)
	_settings_box.add_child(_aim_chk)

	_dmg_chk = CheckBox.new()
	_dmg_chk.text = "显示白色伤害飘字"
	_dmg_chk.toggled.connect(func(on: bool) -> void:
		GameState.meta.settings["show_damage_numbers"] = on
		SaveManager.save_meta(GameState.meta)
		settings_changed.emit()
	)
	_settings_box.add_child(_dmg_chk)

	_touch_chk = CheckBox.new()
	_touch_chk.text = "显示触控虚拟摇杆"
	_touch_chk.toggled.connect(func(on: bool) -> void:
		GameState.meta.settings["touch_controls"] = on
		SaveManager.save_meta(GameState.meta)
		settings_changed.emit()
	)
	_settings_box.add_child(_touch_chk)

	_render_btn = Button.new()
	_render_btn.text = "渲染模式：2.5D 透视（点击切换 2D 俯视）"
	_render_btn.add_theme_font_size_override("font_size", 13)
	_render_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		var target_mode: String = "2d" if _current_render_mode == "3d" else "3d"
		GameState.meta.settings["render_mode"] = target_mode
		SaveManager.save_meta(GameState.meta)
		_backdrop.visible = false
		render_mode_switch_requested.emit(target_mode)
	)
	_settings_box.add_child(_render_btn)

	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	_settings_box.add_child(mode_row)

	var village_btn: Button = Button.new()
	village_btn.text = UiTexts.BTN_MODE_VILLAGE
	village_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	village_btn.add_theme_font_size_override("font_size", 13)
	village_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_backdrop.visible = false
		village_mode_requested.emit()
	)
	mode_row.add_child(village_btn)

	var story_btn: Button = Button.new()
	story_btn.text = UiTexts.BTN_MODE_STORY
	story_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_btn.add_theme_font_size_override("font_size", 13)
	story_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_backdrop.visible = false
		story_mode_requested.emit()
	)
	mode_row.add_child(story_btn)

	var legacy_btn: Button = Button.new()
	legacy_btn.text = UiTexts.BTN_MODE_WORLD
	legacy_btn.add_theme_font_size_override("font_size", 12)
	legacy_btn.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	legacy_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_backdrop.visible = false
		legacy_mode_requested.emit()
	)
	_settings_box.add_child(legacy_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(0, 36)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_backdrop.visible = false
		closed.emit()
	)
	box.add_child(close_btn)
