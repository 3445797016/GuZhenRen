class_name TitleOverlay
extends ColorRect
## 标题菜单覆盖层：新游戏（可选种子）、继续与设置（音量/文字速度）。

signal new_game_requested(seed_value: int)
signal continue_requested()
signal demo_d135_requested(seed_value: int)
signal survivor_trial_requested()
signal scene_requested(scene_path: String)

const TITLE_BG_PATH: String = "res://assets/art/title_bg.png"
const VILLAGE_SCENE_PATH: String = "res://scenes/village/guyue.tscn"
const STORY_SCENE_PATH: String = "res://scenes/qingmao/qingmao.tscn"

var _seed_input: LineEdit = null
var _continue_btn: Button = null
var _settings_box: VBoxContainer = null
var _error_label: Label = null


func _init() -> void:
	color = UiTheme.BG_DEEP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(TITLE_BG_PATH):
		var bg_tex: TextureRect = TextureRect.new()
		bg_tex.texture = load(TITLE_BG_PATH) as Texture2D
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_tex)

	var scrim: ColorRect = ColorRect.new()
	scrim.color = Color(0.04, 0.05, 0.07, 0.28)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var menu_card: PanelContainer = PanelContainer.new()
	menu_card.add_theme_stylebox_override(
		"panel",
		UiTheme.make_panel_style(UiTheme.BG_PANEL_TRANSLUCENT, UiTheme.BORDER_BRONZE, 36, 28, 2, 8)
	)
	center.add_child(menu_card)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 12)
	menu_card.add_child(box)

	var title: Label = Label.new()
	title.text = UiTexts.GAME_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(title)

	var sub: Label = Label.new()
	sub.text = UiTexts.SUBTITLE
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(sub)

	var divider: ColorRect = ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(UiTheme.BORDER_BRONZE.r, UiTheme.BORDER_BRONZE.g, UiTheme.BORDER_BRONZE.b, 0.65)
	box.add_child(divider)

	var seed_row: HBoxContainer = HBoxContainer.new()
	box.add_child(seed_row)
	var seed_lbl: Label = Label.new()
	seed_lbl.text = UiTexts.LABEL_SEED
	seed_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	seed_row.add_child(seed_lbl)
	_seed_input = LineEdit.new()
	_seed_input.text = "20261223"
	_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_row.add_child(_seed_input)

	var new_btn: Button = Button.new()
	new_btn.text = UiTexts.BTN_NEW_GAME
	new_btn.custom_minimum_size = Vector2(0, 38)
	new_btn.pressed.connect(func() -> void:
		var val: int = _seed_input.text.strip_edges().to_int()
		new_game_requested.emit(val if val != 0 else 20261223)
	)
	box.add_child(new_btn)

	_continue_btn = Button.new()
	_continue_btn.text = UiTexts.BTN_CONTINUE
	_continue_btn.custom_minimum_size = Vector2(0, 38)
	_continue_btn.pressed.connect(func() -> void: continue_requested.emit())
	box.add_child(_continue_btn)

	var demo_btn: Button = Button.new()
	demo_btn.text = "试玩：D135 药庐线"
	demo_btn.custom_minimum_size = Vector2(0, 36)
	demo_btn.pressed.connect(func() -> void:
		var val: int = _seed_input.text.strip_edges().to_int()
		demo_d135_requested.emit(val if val != 0 else 20261223)
	)
	box.add_child(demo_btn)

	var surv_btn: Button = Button.new()
	surv_btn.text = UiTexts.BTN_MODE_TRIAL
	surv_btn.custom_minimum_size = Vector2(0, 38)
	surv_btn.add_theme_stylebox_override(
		"normal",
		UiTheme.make_panel_style(Color(0.14, 0.25, 0.19, 1.0), UiTheme.BORDER_GOLD, 10, 6, 1, 4)
	)
	surv_btn.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	surv_btn.pressed.connect(func() -> void: survivor_trial_requested.emit())
	box.add_child(surv_btn)

	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	box.add_child(mode_row)
	var village_btn: Button = Button.new()
	village_btn.text = UiTexts.BTN_MODE_VILLAGE
	village_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	village_btn.custom_minimum_size = Vector2(0, 34)
	village_btn.pressed.connect(func() -> void: scene_requested.emit(VILLAGE_SCENE_PATH))
	mode_row.add_child(village_btn)
	var story_btn: Button = Button.new()
	story_btn.text = UiTexts.BTN_MODE_STORY
	story_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_btn.custom_minimum_size = Vector2(0, 34)
	story_btn.pressed.connect(func() -> void: scene_requested.emit(STORY_SCENE_PATH))
	mode_row.add_child(story_btn)

	var set_btn: Button = Button.new()
	set_btn.text = UiTexts.BTN_SETTINGS
	set_btn.custom_minimum_size = Vector2(0, 36)
	set_btn.pressed.connect(func() -> void: _settings_box.visible = not _settings_box.visible)
	box.add_child(set_btn)

	var tip_lbl: Label = Label.new()
	tip_lbl.text = "重演此世保留出身资质与前世记忆；新开世界重抽资质。"
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.add_theme_font_size_override("font_size", 12)
	tip_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(tip_lbl)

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

	var beta_chk: CheckBox = CheckBox.new()
	beta_chk.text = "重生先知内测（前世六转血道 · 自带春秋蝉与大量蛊方/主线记忆）"
	beta_chk.button_pressed = GameState.beta_mode
	beta_chk.toggled.connect(func(pressed: bool) -> void: GameState.beta_mode = pressed)
	_settings_box.add_child(beta_chk)

	_error_label = Label.new()
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_error_label)


## 刷新「继续」按钮可用状态。
func refresh_save_state(has_save: bool, error_text: String = "") -> void:
	_continue_btn.disabled = not has_save
	_error_label.text = error_text
