class_name SurvivorLobby
extends Node2D
## 青茅山古月山寨营地大厅（2.5D Y-Sort 庭院，自由移动 + 触发区交互 + 试炼之门）。

const COURTYARD_RECT: Rect2 = Rect2(-540, -320, 1080, 640)
const PLAYER_SPEED: float = 240.0
const BATTLE_SCENE_PATH: String = "res://scenes/battle/survivor_battle.tscn"
const LOBBY_3D_PATH: String = "res://scenes/render3d/lobby_3d.tscn"
const VILLAGE_SCENE_PATH: String = "res://scenes/village/guyue.tscn"
const QINGMAO_SCENE_PATH: String = "res://scenes/qingmao/qingmao.tscn"
const MAIN_SCENE_PATH: String = "res://ui/main.tscn"

var _tables: DataTables = null
var _sdata: SurvivorDataLoader = null

var _entity_layer: Node2D = null
var _player: BattlePlayerNode = null
var _camera: Camera2D = null
var _facilities: Array[LobbyFacilityNode] = []
var _nearest_facility: LobbyFacilityNode = null

var _hud_layer: CanvasLayer = null
var _root: Control = null
var _stones_lbl: Label = null
var _interact_btn: Button = null
var _joystick: TouchJoystick = null
var _minimap: LobbyMinimap = null
var _mode_panel: ModeSelectPanel = null
var _codex_panel: GuCodexPanel = null
var _info_modals: LobbyInfoModals = null
var _last_dir: Vector2 = Vector2.UP


func _ready() -> void:
	_ensure_data()
	GameState.survivor_flow.enter_lobby()
	_build_world()
	_build_hud()
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _is_any_modal_open():
		if event.is_action_pressed("ui_cancel"):
			_mode_panel.visible = false
			_codex_panel.visible = false
			_info_modals.hide_all()
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_E):
		if _nearest_facility != null:
			_interact_with(_nearest_facility)


func _process(delta: float) -> void:
	if _is_any_modal_open():
		return
	var dt: float = minf(delta, 0.05)
	var move_vec: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_vec.x += 1.0
	if _joystick != null and _joystick.get_vector().length_squared() > 0.01:
		move_vec += _joystick.get_vector()
	if move_vec.length_squared() > 1.0:
		move_vec = move_vec.normalized()
	if move_vec.length_squared() > 0.001:
		_last_dir = move_vec.normalized()

	var p: Vector2 = _player.position + move_vec * PLAYER_SPEED * dt
	p.x = clampf(p.x, COURTYARD_RECT.position.x + 28.0, COURTYARD_RECT.end.x - 28.0)
	p.y = clampf(p.y, COURTYARD_RECT.position.y + 32.0, COURTYARD_RECT.end.y - 24.0)
	var travel_px: Vector2 = p - _player.position
	_player.position = p
	_player.update_visual(_last_dir, 0.0, dt, travel_px)
	_camera.position = p.lerp(Vector2.ZERO, 0.45)

	_update_nearest_facility()
	_update_minimap()


func _update_nearest_facility() -> void:
	var best: LobbyFacilityNode = null
	var best_d2: float = INF
	for f: LobbyFacilityNode in _facilities:
		var d2: float = _player.position.distance_squared_to(f.position)
		if d2 <= f.trigger_radius * f.trigger_radius and d2 < best_d2:
			best = f
			best_d2 = d2
	_nearest_facility = best
	for f: LobbyFacilityNode in _facilities:
		f.set_highlighted(f == _nearest_facility)
	if _nearest_facility != null:
		_interact_btn.text = "交互 · %s" % _nearest_facility.display_name
		_interact_btn.visible = true
	else:
		_interact_btn.visible = false


func _interact_with(fac: LobbyFacilityNode) -> void:
	if _joystick != null:
		_joystick.reset()
	match fac.kind:
		"gate":
			GameState.survivor_flow.open_mode_select()
			_mode_panel.open(_sdata, _tables)
		"codex":
			GameState.survivor_flow.open_codex()
			_codex_panel.open(_tables, _sdata)
		"heart":
			_info_modals.show_heart_stele(_sdata.get_sorted_chapters(), _tables.gu.size() if _tables != null else 0, "2d")
		"alchemy":
			_info_modals.show_simple(
				"炼蛊台（功能预留）",
				"青石丹炉余烬微温。\n后续版本可在此消耗元石或材料升炼蛊虫、解锁高转蛊方与本命强化。"
			)
		"npc":
			var ndef: NpcDef = _tables.get_npc("npc_cen_shoushan") if _tables != null else null
			var npc_title: String = ("%s · %s" % [ndef.name, ndef.title]) if ndef != null else "传功长老"
			var npc_desc: String = ndef.description if ndef != null else "山寨宿老，静观后辈试炼。"
			_info_modals.show_simple(
				npc_title,
				"%s\n\n「青茅山雾涌，兽潮将至。去试炼之门磨砺你的月光蛊、霜针虫与血月蛊吧；若想先测威力，亦可进入试蛊靶场。」" % npc_desc
			)


func _on_launch_mode(chapter_id: String, mode: String, main_gu_id: String) -> void:
	GameState.survivor_flow.start_run(mode, chapter_id, main_gu_id)
	if get_tree() != null and get_tree().current_scene == self:
		get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func _refresh_hud() -> void:
	if _stones_lbl != null:
		var gid: String = GameState.meta.default_main_gu_id
		var gdef: GuDef = _tables.get_gu(gid) if _tables != null else null
		var gname: String = gdef.name if gdef != null else gid
		_stones_lbl.text = "元石：%d  |  默认主攻：%s" % [GameState.meta.meta_stones, gname]


func _update_minimap() -> void:
	var list: Array[Dictionary] = []
	for f: LobbyFacilityNode in _facilities:
		list.append({"pos": f.position, "kind": f.kind, "name": f.display_name})
	_minimap.update_state(_player.position, list, COURTYARD_RECT)


func _is_any_modal_open() -> bool:
	return (
		(_mode_panel != null and _mode_panel.visible)
		or (_codex_panel != null and _codex_panel.visible)
		or (_info_modals != null and _info_modals._backdrop.visible)
	)


func _build_world() -> void:
	add_child(LobbyCourtyardBg.new())
	_entity_layer = Node2D.new()
	_entity_layer.y_sort_enabled = true
	add_child(_entity_layer)

	var defs: Array[Array] = [
		["gate", "试炼之门", "gate", Vector2(0, -210), 115.0],
		["codex", "图鉴石碑", "codex", Vector2(-310, -85), 95.0],
		["heart", "道心石碑", "heart", Vector2(310, -85), 95.0],
		["alchemy", "炼蛊台", "alchemy", Vector2(-280, 145), 95.0],
		["npc", "传功长老", "npc", Vector2(280, 145), 95.0],
	]
	for d: Array in defs:
		var node: LobbyFacilityNode = LobbyFacilityNode.new()
		_entity_layer.add_child(node)
		node.setup(str(d[0]), str(d[1]), str(d[2]), d[3] as Vector2, float(d[4]))
		_facilities.append(node)

	_player = BattlePlayerNode.new()
	_player.position = Vector2(0, 75)
	_entity_layer.add_child(_player)

	_camera = Camera2D.new()
	_camera.enabled = true
	_camera.position = _player.position
	add_child(_camera)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.build_theme()
	_hud_layer.add_child(_root)

	# 顶部栏：头像、名字、永久元石、设置、返回标题
	var top_card: PanelContainer = PanelContainer.new()
	top_card.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_card.offset_left = 12.0
	top_card.offset_right = -12.0
	top_card.offset_top = 10.0
	top_card.offset_bottom = 58.0
	top_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_PANEL_TRANSLUCENT, UiTheme.BORDER_BRONZE, 12, 6, 1, 6))
	_root.add_child(top_card)
	var tb: HBoxContainer = HBoxContainer.new()
	tb.add_theme_constant_override("separation", 12)
	top_card.add_child(tb)

	var av: Label = Label.new()
	av.text = "【源】 %s · 青茅山古月山寨" % GameState.HERO_NAME
	av.add_theme_font_size_override("font_size", 16)
	av.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	tb.add_child(av)

	_stones_lbl = Label.new()
	_stones_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stones_lbl.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
	tb.add_child(_stones_lbl)

	var sw3d_btn: Button = Button.new()
	sw3d_btn.text = "2.5D 透视大厅"
	sw3d_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		GameState.meta.settings["render_mode"] = "3d"
		SaveManager.save_meta(GameState.meta)
		if get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(LOBBY_3D_PATH)
	)
	tb.add_child(sw3d_btn)

	var set_btn: Button = Button.new()
	set_btn.text = "道心 / 设置"
	set_btn.pressed.connect(func() -> void: _info_modals.show_heart_stele(_sdata.get_sorted_chapters(), _tables.gu.size() if _tables != null else 0, "2d"))
	tb.add_child(set_btn)

	var back_btn: Button = Button.new()
	back_btn.text = UiTexts.BTN_BACK_VILLAGE
	back_btn.pressed.connect(func() -> void:
		if get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(VILLAGE_SCENE_PATH)
	)
	tb.add_child(back_btn)

	# 右上小地图
	_minimap = LobbyMinimap.new()
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.offset_right = -14.0
	_minimap.offset_left = -190.0
	_minimap.offset_top = 68.0
	_minimap.offset_bottom = 182.0
	_root.add_child(_minimap)

	# 顶部操作提示
	var hint: Label = Label.new()
	hint.text = "WASD / 方向键 / 摇杆走动 · 靠近设施按 E / 空格 或点右下按钮交互"
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -250.0
	hint.offset_right = 250.0
	hint.offset_top = -36.0
	hint.offset_bottom = -12.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	_root.add_child(hint)

	# 左下摇杆
	_joystick = TouchJoystick.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 28.0
	_joystick.offset_right = 174.0
	_joystick.offset_top = -174.0
	_joystick.offset_bottom = -28.0
	_root.add_child(_joystick)

	# 右下情境交互按钮
	_interact_btn = Button.new()
	_interact_btn.visible = false
	_interact_btn.custom_minimum_size = Vector2(180, 48)
	_interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_btn.offset_right = -20.0
	_interact_btn.offset_left = -210.0
	_interact_btn.offset_top = -78.0
	_interact_btn.offset_bottom = -24.0
	_interact_btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(Color(0.14, 0.25, 0.19, 0.96), UiTheme.BORDER_GOLD, 12, 8, 2, 6))
	_interact_btn.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	_interact_btn.pressed.connect(func() -> void:
		if _nearest_facility != null:
			_interact_with(_nearest_facility)
	)
	_root.add_child(_interact_btn)

	_mode_panel = ModeSelectPanel.new()
	_mode_panel.launch_requested.connect(_on_launch_mode)
	_mode_panel.closed.connect(func() -> void: GameState.survivor_flow.enter_lobby())
	_root.add_child(_mode_panel)

	_codex_panel = GuCodexPanel.new()
	_codex_panel.main_gu_equipped.connect(func(_gid: String) -> void: _refresh_hud())
	_codex_panel.range_test_requested.connect(func(gid: String) -> void: _on_launch_mode("ch_qingmao", "range", gid))
	_codex_panel.closed.connect(func() -> void:
		GameState.survivor_flow.enter_lobby()
		_refresh_hud()
	)
	_root.add_child(_codex_panel)

	_info_modals = LobbyInfoModals.new()
	_info_modals.settings_changed.connect(func() -> void:
		_refresh_hud()
		if _joystick != null:
			_joystick.visible = bool(GameState.meta.settings.get("touch_controls", true))
	)
	_info_modals.render_mode_switch_requested.connect(func(target_mode: String) -> void:
		if target_mode == "3d" and get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(LOBBY_3D_PATH)
	)
	_info_modals.village_mode_requested.connect(func() -> void:
		if get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(VILLAGE_SCENE_PATH)
	)
	_info_modals.story_mode_requested.connect(func() -> void:
		if get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(QINGMAO_SCENE_PATH)
	)
	_info_modals.legacy_mode_requested.connect(func() -> void:
		if get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(MAIN_SCENE_PATH)
	)
	_info_modals.closed.connect(func() -> void: GameState.survivor_flow.enter_lobby())
	_root.add_child(_info_modals)
	if _joystick != null:
		_joystick.visible = bool(GameState.meta.settings.get("touch_controls", true))


func _ensure_data() -> void:
	_tables = DataDB.get_tables()
	if _tables == null or _tables.gu.is_empty():
		_tables = DataLoader.new().load_from_dir("res://data").tables
	_sdata = GameState.survivor_data
	if _sdata == null or _sdata.chapters.is_empty():
		_sdata = SurvivorDataLoader.new()
		_sdata.load_from_dir("res://data", _tables)
