class_name VillageTitleOverlay
extends Control
## 统一启动标题页：仅保留「继续修行 / 开始新世 / 设置」，彻底消除割裂的多模式入口。

signal continue_requested
signal new_game_requested
signal settings_changed
signal slot_selected(slot: int)
signal restore_backup_requested(slot: int)
signal copy_diag_requested(slot: int)

const TITLE_BG: Texture2D = preload("res://assets/art/title_bg.png")

var _continue_btn: Button = null
var _new_btn: Button = null
var _settings_btn: Button = null
var _status_lbl: Label = null
var _settings_card: PanelContainer = null
var _vol_slider: HSlider = null
var _vol_lbl: Label = null
var _touch_chk: CheckButton = null
var _dmg_chk: CheckButton = null
var _slot_btns: Array[Button] = []
var _restore_btn: Button = null
var _active_slot: int = 0
var _diag_note_lbl: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


## 打开统一标题页并刷新存档状态与设置选项。
func open(has_save: bool, status_text: String = "", active_slot: int = 0, slot_summaries: Array[String] = [], has_backup: bool = false) -> void:
	_active_slot = clampi(active_slot, 0, VillageSaveStore.SLOT_COUNT - 1)
	if _continue_btn != null:
		_continue_btn.visible = has_save
		_continue_btn.disabled = not has_save
	if _status_lbl != null:
		_status_lbl.text = status_text
		_status_lbl.visible = not status_text.is_empty()
	if _settings_card != null:
		_settings_card.visible = false
	for i: int in range(_slot_btns.size()):
		var btn: Button = _slot_btns[i]
		var label: String = slot_summaries[i] if i < slot_summaries.size() else "槽 %d" % (i + 1)
		btn.text = label
		var is_cur: bool = i == _active_slot
		btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(
			Color(0.14, 0.27, 0.22, 0.96) if is_cur else Color(0.07, 0.13, 0.12, 0.92),
			UiTheme.BORDER_GOLD if is_cur else UiTheme.BORDER_BRONZE,
			8, 5, 2 if is_cur else 1, 5
		))
	if _restore_btn != null:
		_restore_btn.disabled = not has_backup
		_restore_btn.visible = has_backup
	if _diag_note_lbl != null:
		_diag_note_lbl.text = ""
	_sync_settings_controls()
	visible = true


## 仅打开设置面板（从游戏中 Esc 菜单呼出）。
func open_settings(has_save: bool, status_text: String = "") -> void:
	open(has_save, status_text, _active_slot)
	if _settings_card != null:
		_settings_card.visible = true


func _build_ui() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.texture = TITLE_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var wash: ColorRect = ColorRect.new()
	wash.color = Color(0.03, 0.07, 0.06, 0.72)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wash)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.alignment = BoxContainer.ALIGNMENT_CENTER
	root_box.add_theme_constant_override("separation", 16)
	center.add_child(root_box)

	var header: PanelContainer = PanelContainer.new()
	header.custom_minimum_size = Vector2(600, 0)
	header.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.09, 0.90), UiTheme.BORDER_GOLD, 28, 20, 2, 10))
	root_box.add_child(header)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 10)
	header.add_child(hv)

	var title: Label = Label.new()
	title.text = "蛊 途 · 蛊真人"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	if ResourceLoader.exists("res://assets/fonts/noto_serif_sc_subset.otf"):
		title.add_theme_font_override("font", load("res://assets/fonts/noto_serif_sc_subset.otf") as Font)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	hv.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "青茅山古月山寨 · 五百年重生 · 养炼、兽潮与南疆远行"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color("99e9ce"))
	hv.add_child(subtitle)

	var slot_row: HBoxContainer = HBoxContainer.new()
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_row.add_theme_constant_override("separation", 8)
	hv.add_child(slot_row)
	_slot_btns.clear()
	for i: int in range(VillageSaveStore.SLOT_COUNT):
		var sb: Button = Button.new()
		sb.text = "槽 %d" % (i + 1)
		sb.custom_minimum_size = Vector2(174, 34)
		sb.add_theme_font_size_override("font_size", 12)
		var slot_idx: int = i
		sb.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			slot_selected.emit(slot_idx)
		)
		slot_row.add_child(sb)
		_slot_btns.append(sb)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	hv.add_child(_status_lbl)

	var btn_box: VBoxContainer = VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 10)
	hv.add_child(btn_box)

	_continue_btn = _make_btn("继续修行", true)
	_continue_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		visible = false
		continue_requested.emit()
	)
	btn_box.add_child(_continue_btn)

	_new_btn = _make_btn("开始新世", false)
	_new_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		visible = false
		new_game_requested.emit()
	)
	btn_box.add_child(_new_btn)

	_settings_btn = _make_btn("设    置", false)
	_settings_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_settings_card.visible = not _settings_card.visible
	)
	btn_box.add_child(_settings_btn)

	_restore_btn = Button.new()
	_restore_btn.text = "恢复该槽位最近备份 (.bak1)"
	_restore_btn.visible = false
	_restore_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_restore_btn.custom_minimum_size = Vector2(260, 32)
	_restore_btn.add_theme_font_size_override("font_size", 13)
	_restore_btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(Color(0.14, 0.12, 0.08, 0.92), UiTheme.BORDER_BRONZE, 10, 4, 1, 5))
	_restore_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		restore_backup_requested.emit(_active_slot)
	)
	btn_box.add_child(_restore_btn)

	_build_settings_card(root_box)


func _make_btn(label_text: String, primary: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(360, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 19 if primary else 17)
	var border: Color = UiTheme.BORDER_GOLD if primary else UiTheme.BORDER_BRONZE
	var bg_col: Color = Color(0.13, 0.25, 0.21, 0.96) if primary else Color(0.08, 0.15, 0.14, 0.94)
	btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(bg_col, border, 16, 8, 2 if primary else 1, 6))
	btn.add_theme_stylebox_override("hover", UiTheme.make_panel_style(Color(0.18, 0.34, 0.29, 0.98), UiTheme.BORDER_GOLD, 16, 8, 2, 6))
	return btn


func _build_settings_card(parent: Control) -> void:
	_settings_card = PanelContainer.new()
	_settings_card.custom_minimum_size = Vector2(600, 0)
	_settings_card.visible = false
	_settings_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.06, 0.11, 0.10, 0.96), UiTheme.BORDER_BRONZE, 20, 14, 1, 8))
	parent.add_child(_settings_card)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_settings_card.add_child(v)

	var vol_row: HBoxContainer = HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	v.add_child(vol_row)
	_vol_lbl = Label.new()
	_vol_lbl.custom_minimum_size = Vector2(130, 0)
	_vol_lbl.add_theme_font_size_override("font_size", 15)
	vol_row.add_child(_vol_lbl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(func(val: float) -> void:
		GameState.meta.settings["master_volume"] = val
		AudioManager.set_master_volume(val)
		_vol_lbl.text = "主音量：%d%%" % int(round(val * 100.0))
		SaveManager.save_meta(GameState.meta)
		settings_changed.emit()
	)
	vol_row.add_child(_vol_slider)

	_touch_chk = CheckButton.new()
	_touch_chk.text = "显示触控虚拟摇杆"
	_touch_chk.toggled.connect(func(on: bool) -> void:
		GameState.meta.settings["village_touch_joystick"] = on
		GameState.meta.settings["touch_controls"] = on
		SaveManager.save_meta(GameState.meta)
		settings_changed.emit()
	)
	v.add_child(_touch_chk)

	_dmg_chk = CheckButton.new()
	_dmg_chk.text = "兽潮战斗显示伤害飘字"
	_dmg_chk.toggled.connect(func(on: bool) -> void:
		GameState.meta.settings["show_damage_numbers"] = on
		SaveManager.save_meta(GameState.meta)
		settings_changed.emit()
	)
	v.add_child(_dmg_chk)

	var diag_row: HBoxContainer = HBoxContainer.new()
	diag_row.add_theme_constant_override("separation", 10)
	v.add_child(diag_row)
	var copy_btn: Button = Button.new()
	copy_btn.text = "复制存档路径与内测诊断摘要"
	copy_btn.custom_minimum_size = Vector2(240, 32)
	copy_btn.add_theme_font_size_override("font_size", 13)
	copy_btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(Color(0.09, 0.17, 0.15, 0.94), UiTheme.BORDER_BRONZE, 10, 4, 1, 5))
	copy_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		copy_diag_requested.emit(_active_slot)
		if _diag_note_lbl != null:
			_diag_note_lbl.text = "已复制至剪贴板"
	)
	diag_row.add_child(copy_btn)
	_diag_note_lbl = Label.new()
	_diag_note_lbl.add_theme_font_size_override("font_size", 13)
	_diag_note_lbl.add_theme_color_override("font_color", Color("99e9ce"))
	diag_row.add_child(_diag_note_lbl)


func _sync_settings_controls() -> void:
	var vol: float = float(GameState.meta.settings.get("master_volume", 0.8))
	if _vol_slider != null:
		_vol_slider.set_value_no_signal(vol)
	if _vol_lbl != null:
		_vol_lbl.text = "主音量：%d%%" % int(round(vol * 100.0))
	if _touch_chk != null:
		_touch_chk.set_pressed_no_signal(bool(GameState.meta.settings.get("village_touch_joystick", DisplayServer.is_touchscreen_available())))
	if _dmg_chk != null:
		_dmg_chk.set_pressed_no_signal(bool(GameState.meta.settings.get("show_damage_numbers", true)))
