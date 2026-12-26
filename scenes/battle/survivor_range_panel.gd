class_name SurvivorRangePanel
extends PanelContainer
## 试蛊靶场专用控制与实时 DPS 统计面板（右侧悬浮）。

signal loadout_changed(main_gu_id: String, tier_rank: int, boar_rank: int)
signal moving_mobs_toggled(enabled: bool)
signal reset_stats_pressed()

var _stats_lbl: Label = null
var _gu_buttons: Dictionary = {}
var _rank_buttons: Dictionary = {}
var _boar_chk: CheckBox = null
var _mobs_chk: CheckBox = null

var _selected_gu: String = "lunar_blade_gu"
var _selected_rank: int = 1
var _boar_enabled: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(246, 0)
	add_theme_stylebox_override(
		"panel",
		UiTheme.make_panel_style(UiTheme.BG_PANEL_TRANSLUCENT, UiTheme.BORDER_GOLD, 12, 10, 1, 6)
	)
	_build_ui()


func sync_selection(main_gu_id: String, tier_rank: int, boar_rank: int) -> void:
	_selected_gu = main_gu_id
	_selected_rank = clampi(tier_rank, 1, 4)
	_boar_enabled = boar_rank > 0
	if _boar_chk != null:
		_boar_chk.set_pressed_no_signal(_boar_enabled)
	_refresh_button_styles()


func update_stats(snapshot: Dictionary, gu_name: String, tier_rank: int) -> void:
	if _stats_lbl == null:
		return
	_stats_lbl.text = (
		"当前：%s · %d转\n" % [gu_name, tier_rank]
		+ "实时 DPS（5s）：%.1f\n" % float(snapshot.get("dps", 0.0))
		+ "累计总伤害：%d\n" % int(snapshot.get("total_damage", 0))
		+ "命中次数：%d\n" % int(snapshot.get("hit_count", 0))
		+ "单次最高：%d" % int(snapshot.get("max_hit", 0))
	)


func _build_ui() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	add_child(box)

	var title: Label = Label.new()
	title.text = "试蛊靶场 · 实时统计"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	box.add_child(title)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 13)
	_stats_lbl.text = "当前：月光蛊 · 1转\n实时 DPS（5s）：0.0\n累计总伤害：0\n命中次数：0\n单次最高：0"
	box.add_child(_stats_lbl)

	var gu_title: Label = Label.new()
	gu_title.text = "切换主攻蛊："
	gu_title.add_theme_font_size_override("font_size", 12)
	gu_title.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(gu_title)

	var gu_row: HBoxContainer = HBoxContainer.new()
	gu_row.add_theme_constant_override("separation", 5)
	box.add_child(gu_row)
	for pair: Array in [
		["lunar_blade_gu", "月光蛊"],
		["frost_needle", "霜针虫"],
		["crimson_blood_moon", "血月蛊"],
	]:
		var gid: String = str(pair[0])
		var b: Button = Button.new()
		b.text = str(pair[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			_selected_gu = gid
			_refresh_button_styles()
			loadout_changed.emit(_selected_gu, _selected_rank, _selected_rank if _boar_enabled else 0)
		)
		gu_row.add_child(b)
		_gu_buttons[gid] = b

	var r_title: Label = Label.new()
	r_title.text = "切换转数："
	r_title.add_theme_font_size_override("font_size", 12)
	r_title.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(r_title)

	var r_row: HBoxContainer = HBoxContainer.new()
	r_row.add_theme_constant_override("separation", 5)
	box.add_child(r_row)
	for r: int in range(1, 5):
		var b: Button = Button.new()
		b.text = "%d转" % r
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			_selected_rank = r
			_refresh_button_styles()
			loadout_changed.emit(_selected_gu, _selected_rank, _selected_rank if _boar_enabled else 0)
		)
		r_row.add_child(b)
		_rank_buttons[r] = b

	_boar_chk = CheckBox.new()
	_boar_chk.text = "开启白豕蛊被动（同转数）"
	_boar_chk.toggled.connect(func(on: bool) -> void:
		_boar_enabled = on
		loadout_changed.emit(_selected_gu, _selected_rank, _selected_rank if _boar_enabled else 0)
	)
	box.add_child(_boar_chk)

	_mobs_chk = CheckBox.new()
	_mobs_chk.text = "刷新移动练习怪（不攻击）"
	_mobs_chk.toggled.connect(func(on: bool) -> void: moving_mobs_toggled.emit(on))
	box.add_child(_mobs_chk)

	var reset_btn: Button = Button.new()
	reset_btn.text = "重置统计数据"
	reset_btn.custom_minimum_size = Vector2(0, 32)
	reset_btn.pressed.connect(func() -> void: reset_stats_pressed.emit())
	box.add_child(reset_btn)

	_refresh_button_styles()


func _refresh_button_styles() -> void:
	for k: Variant in _gu_buttons.keys():
		var b: Button = _gu_buttons[k] as Button
		b.add_theme_color_override("font_color", UiTheme.TEXT_GOLD if str(k) == _selected_gu else UiTheme.TEXT_IVORY)
	for k: Variant in _rank_buttons.keys():
		var b: Button = _rank_buttons[k] as Button
		b.add_theme_color_override("font_color", UiTheme.TEXT_GOLD if int(k) == _selected_rank else UiTheme.TEXT_IVORY)
