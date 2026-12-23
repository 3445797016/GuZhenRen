class_name TitleOverlay
extends ColorRect
## 标题菜单覆盖层：新游戏（可选种子）、继续与设置（音量/文字速度）。

signal new_game_requested(seed_value: int)
signal continue_requested()

var _seed_input: LineEdit = null
var _continue_btn: Button = null
var _settings_box: VBoxContainer = null
var _error_label: Label = null


func _init() -> void:
	color = Color(0.09, 0.10, 0.12, 0.98)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(360, 260)
	center.add_child(box)

	var title: Label = Label.new()
	title.text = UiTexts.GAME_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var sub: Label = Label.new()
	sub.text = UiTexts.SUBTITLE
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var seed_row: HBoxContainer = HBoxContainer.new()
	box.add_child(seed_row)
	var seed_lbl: Label = Label.new()
	seed_lbl.text = UiTexts.LABEL_SEED
	seed_row.add_child(seed_lbl)
	_seed_input = LineEdit.new()
	_seed_input.text = "20261223"
	_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_row.add_child(_seed_input)

	var new_btn: Button = Button.new()
	new_btn.text = UiTexts.BTN_NEW_GAME
	new_btn.pressed.connect(func() -> void:
		var val: int = _seed_input.text.strip_edges().to_int()
		new_game_requested.emit(val if val != 0 else 20261223)
	)
	box.add_child(new_btn)

	_continue_btn = Button.new()
	_continue_btn.text = UiTexts.BTN_CONTINUE
	_continue_btn.pressed.connect(func() -> void: continue_requested.emit())
	box.add_child(_continue_btn)

	var set_btn: Button = Button.new()
	set_btn.text = UiTexts.BTN_SETTINGS
	set_btn.pressed.connect(func() -> void: _settings_box.visible = not _settings_box.visible)
	box.add_child(set_btn)

	_settings_box = VBoxContainer.new()
	_settings_box.visible = false
	box.add_child(_settings_box)
	var vol_lbl: Label = Label.new()
	vol_lbl.text = UiTexts.LABEL_VOLUME
	_settings_box.add_child(vol_lbl)
	var vol_slider: HSlider = HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = GameState.master_volume
	vol_slider.value_changed.connect(func(v: float) -> void: GameState.master_volume = v)
	_settings_box.add_child(vol_slider)

	var spd_lbl: Label = Label.new()
	spd_lbl.text = UiTexts.LABEL_TEXT_SPEED
	_settings_box.add_child(spd_lbl)
	var spd_slider: HSlider = HSlider.new()
	spd_slider.min_value = 0.5
	spd_slider.max_value = 3.0
	spd_slider.step = 0.25
	spd_slider.value = GameState.text_speed
	spd_slider.value_changed.connect(func(v: float) -> void: GameState.text_speed = v)
	_settings_box.add_child(spd_slider)

	_error_label = Label.new()
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_error_label)


## 刷新「继续」按钮可用状态。
func refresh_save_state(has_save: bool, error_text: String = "") -> void:
	_continue_btn.disabled = not has_save
	_error_label.text = error_text
