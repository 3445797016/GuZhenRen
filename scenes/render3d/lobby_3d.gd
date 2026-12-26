class_name Lobby3D
extends Node3D
## 青茅山古月山寨 3D 透视营地大厅（Node3D 倾斜相机 + 抬高石砖庭院 + 2D Billboard 纸片人角色）。
## 复用全部既有 UI 面板（ModeSelectPanel / GuCodexPanel / LobbyInfoModals / LobbyMinimap / TouchJoystick）与纯逻辑状态。

const COURTYARD_RECT: Rect2 = Rect2(-540, -320, 1080, 640)
const PLAYER_SPEED: float = 240.0
const CAMERA_FOV: float = 42.0
const CAMERA_PITCH_DEG: float = -52.0
const CAMERA_DIST: float = 12.2
const CAMERA_OFFSET: Vector3 = Vector3(0.0, 9.61, 7.51) # sin(52°)*12.2, cos(52°)*12.2

## R2 已完成：试炼之门与图鉴试蛊靶场跳转 3D 透视战斗场景（原 2D 大厅仍走 survivor_battle.tscn）。
const BATTLE_SCENE_PATH: String = "res://scenes/render3d/battle_3d.tscn"
const LOBBY_2D_PATH: String = "res://scenes/lobby/survivor_lobby.tscn"
const MAIN_SCENE_PATH: String = "res://ui/main.tscn"

var _tables: DataTables = null
var _sdata: SurvivorDataLoader = null

var _player_root: Node3D = null
var _player_sprite: Sprite3D = null
var _player_aim_marker: MeshInstance3D = null
var _player_logic_pos: Vector2 = Vector2(0, 75)
var _last_dir: Vector2 = Vector2.UP
var _walk_clock: float = 0.0
var _player_frames: Array[Texture2D] = []
var _player_frame_idx: int = 0
var _player_anim_t: float = 0.0
var _player_foot_half_h: float = 0.78

var _camera: Camera3D = null
var _cam_target_logic: Vector2 = Vector2(0, 20)
var _facilities: Array[LobbyFacility3D] = []
var _nearest_facility: LobbyFacility3D = null

var _hud_layer: CanvasLayer = null
var _root: Control = null
var _label_layer: Control = null
var _facility_tags: Dictionary = {} # facility_id -> PanelContainer
var _player_tag: PanelContainer = null

var _stones_lbl: Label = null
var _default_gu_lbl: Label = null
var _interact_btn: Button = null
var _joystick: TouchJoystick = null
var _minimap: LobbyMinimap = null
var _mode_panel: ModeSelectPanel = null
var _codex_panel: GuCodexPanel = null
var _info_modals: LobbyInfoModals = null


func _ready() -> void:
	_ensure_data()
	GameState.survivor_flow.enter_lobby()
	_build_environment()
	_build_world()
	_build_hud()
	_update_nearest_facility()
	_update_projected_labels()
	_update_minimap()
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _is_any_modal_open():
		if event.is_action_pressed("ui_cancel"):
			_mode_panel.visible = false
			_codex_panel.visible = false
			_info_modals.hide_all()
		return
	var is_e: bool = event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_E
	if event.is_action_pressed("ui_accept") or is_e:
		if _nearest_facility != null:
			_interact_with(_nearest_facility)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if not _is_any_modal_open():
		_step_player_movement(dt)
		_update_nearest_facility()
		_update_minimap()
	_update_camera(dt)
	_update_projected_labels()


## 供测试或外部脚本直接定位主角逻辑坐标。
func set_player_logic_pos(pos: Vector2) -> void:
	_player_logic_pos = pos
	if _player_root != null:
		_player_root.position = Render3DCoord.to_world(pos, 0.0)


func _step_player_movement(dt: float) -> void:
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

	var is_moving: bool = move_vec.length_squared() > 0.001
	if is_moving:
		_last_dir = move_vec.normalized()
		var p: Vector2 = _player_logic_pos + move_vec * PLAYER_SPEED * dt
		p.x = clampf(p.x, COURTYARD_RECT.position.x + 32.0, COURTYARD_RECT.end.x - 32.0)
		p.y = clampf(p.y, COURTYARD_RECT.position.y + 38.0, COURTYARD_RECT.end.y - 28.0)
		_player_logic_pos = p
		if _player_sprite != null and absf(move_vec.x) > 0.08:
			_player_sprite.flip_h = move_vec.x < 0.0

	if _player_root != null:
		_player_root.position = Render3DCoord.to_world(_player_logic_pos, 0.0)
	if _player_sprite != null and not _player_frames.is_empty():
		var has_walk: bool = _player_frames.size() > 1
		if is_moving and has_walk:
			_player_anim_t += dt * SurvivorAssetLoader.HERO_WALK_FPS
			var next_idx: int = int(floor(_player_anim_t)) % _player_frames.size()
			if next_idx != _player_frame_idx:
				_player_frame_idx = next_idx
				_player_sprite.texture = _player_frames[_player_frame_idx]
			_player_sprite.scale = Vector3.ONE
			_player_sprite.position.y = _player_foot_half_h
		elif is_moving:
			_walk_clock += dt * 10.0
			_player_sprite.scale = Vector3.ONE
			_player_sprite.position.y = _player_foot_half_h + absf(sin(_walk_clock)) * 0.04
		else:
			_player_anim_t = 0.0
			if _player_frame_idx != 0:
				_player_frame_idx = 0
				_player_sprite.texture = _player_frames[0]
			_walk_clock += dt * 2.4
			var breath: float = 1.0 + sin(_walk_clock) * 0.015
			_player_sprite.scale = Vector3(1.0, breath, 1.0)
			_player_sprite.position.y = _player_foot_half_h * breath
	if _player_aim_marker != null:
		_player_aim_marker.position = Vector3(0.0, Render3DCoord.LAYER_RUNE, 0.0)
		_player_aim_marker.rotation.y = atan2(_last_dir.x, _last_dir.y)


func _update_camera(dt: float) -> void:
	if _camera == null:
		return
	var desired_logic: Vector2 = _player_logic_pos.lerp(Vector2(0.0, -35.0), 0.52)
	_cam_target_logic = _cam_target_logic.lerp(desired_logic, minf(1.0, dt * 6.0))
	var focus: Vector3 = Render3DCoord.to_world(_cam_target_logic, 0.42)
	_camera.position = focus + CAMERA_OFFSET
	_camera.rotation_degrees = Vector3(CAMERA_PITCH_DEG, 0.0, 0.0)


func _update_nearest_facility() -> void:
	var best: LobbyFacility3D = null
	var best_d2: float = INF
	for f: LobbyFacility3D in _facilities:
		var d2: float = _player_logic_pos.distance_squared_to(f.logic_pos)
		if d2 <= f.trigger_radius * f.trigger_radius and d2 < best_d2:
			best = f
			best_d2 = d2
	_nearest_facility = best
	for f: LobbyFacility3D in _facilities:
		var hl: bool = f == _nearest_facility
		f.set_highlighted(hl)
		var tag: PanelContainer = _facility_tags.get(f.facility_id, null) as PanelContainer
		if tag != null:
			var border: Color = UiTheme.BORDER_GOLD if hl else Color(0.45, 0.42, 0.28, 0.72)
			tag.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.11, 0.09, 0.90), border, 8, 2, 1, 4))
	if _interact_btn != null:
		if _nearest_facility != null:
			_interact_btn.text = "交互 · %s" % _nearest_facility.display_name
			_interact_btn.visible = true
		else:
			_interact_btn.visible = false


func _update_projected_labels() -> void:
	if _camera == null or _label_layer == null:
		return
	var show_tags: bool = not _is_any_modal_open()
	_label_layer.visible = show_tags
	if not show_tags:
		return
	for f: LobbyFacility3D in _facilities:
		var tag: PanelContainer = _facility_tags.get(f.facility_id, null) as PanelContainer
		if tag == null:
			continue
		var proj: Dictionary = Render3DCoord.project_to_screen(_camera, f.get_label_world_pos())
		tag.visible = bool(proj["visible"])
		if tag.visible:
			var sp: Vector2 = proj["screen_pos"] as Vector2
			tag.position = sp - Vector2(tag.size.x * 0.5, tag.size.y * 0.5)
	if _player_tag != null and _player_root != null:
		var pproj: Dictionary = Render3DCoord.project_to_screen(_camera, _player_root.position + Vector3(0.0, 1.78, 0.0))
		_player_tag.visible = bool(pproj["visible"])
		if _player_tag.visible:
			var psp: Vector2 = pproj["screen_pos"] as Vector2
			_player_tag.position = psp - Vector2(_player_tag.size.x * 0.5, _player_tag.size.y * 0.5)


func _interact_with(fac: LobbyFacility3D) -> void:
	if _joystick != null:
		_joystick.reset()
	if AudioManager != null:
		AudioManager.play("ui_click")
	match fac.kind:
		"gate":
			GameState.survivor_flow.open_mode_select()
			_mode_panel.open(_sdata, _tables)
		"codex":
			GameState.survivor_flow.open_codex()
			_codex_panel.open(_tables, _sdata)
		"heart":
			_info_modals.show_heart_stele(_sdata.get_sorted_chapters(), _tables.gu.size() if _tables != null else 0, "3d")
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
	var gid: String = GameState.meta.default_main_gu_id
	var gdef: GuDef = _tables.get_gu(gid) if _tables != null else null
	var gname: String = gdef.name if gdef != null else gid
	if _stones_lbl != null:
		_stones_lbl.text = "元石 %d" % GameState.meta.meta_stones
	if _default_gu_lbl != null:
		_default_gu_lbl.text = "古月山寨 · 2.5D  |  主攻：%s" % gname


func _update_minimap() -> void:
	if _minimap == null:
		return
	var list: Array[Dictionary] = []
	for f: LobbyFacility3D in _facilities:
		list.append({"pos": f.logic_pos, "kind": f.kind, "name": f.display_name})
	_minimap.update_state(_player_logic_pos, list, COURTYARD_RECT)


func _is_any_modal_open() -> bool:
	return (
		(_mode_panel != null and _mode_panel.visible)
		or (_codex_panel != null and _codex_panel.visible)
		or (_info_modals != null and _info_modals._backdrop.visible)
	)


func _build_environment() -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.032, 0.068, 0.058, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.60, 0.53, 1.0)
	env.ambient_light_energy = 0.78
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.052, 0.112, 0.095, 1.0)
	env.fog_depth_begin = 11.5
	env.fog_depth_end = 28.0
	env.fog_density = 0.85
	we.environment = env
	add_child(we)

	# 主方向光（无实时阴影，保证 gl_compatibility 稳定高性能）
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	sun.light_color = Color(0.86, 0.94, 0.90, 1.0)
	sun.light_energy = 1.05
	sun.shadow_enabled = false
	add_child(sun)


func _build_world() -> void:
	add_child(LobbyCourtyard3D.new())

	var defs: Array[Array] = [
		["gate", "试炼之门", "gate", Vector2(0, -210), 115.0],
		["codex", "图鉴石碑", "codex", Vector2(-310, -85), 95.0],
		["heart", "道心石碑", "heart", Vector2(310, -85), 95.0],
		["alchemy", "炼蛊台", "alchemy", Vector2(-280, 145), 95.0],
		["npc", "传功长老", "npc", Vector2(280, 145), 95.0],
	]
	for d: Array in defs:
		var node: LobbyFacility3D = LobbyFacility3D.new()
		add_child(node)
		node.setup(str(d[0]), str(d[1]), str(d[2]), d[3] as Vector2, float(d[4]))
		_facilities.append(node)

	_build_player()

	_camera = Camera3D.new()
	_camera.name = "LobbyCamera3D"
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = CAMERA_FOV
	_camera.near = 0.1
	_camera.far = 80.0
	_camera.current = true
	_cam_target_logic = _player_logic_pos.lerp(Vector2(0.0, -35.0), 0.52)
	_camera.position = Render3DCoord.to_world(_cam_target_logic, 0.42) + CAMERA_OFFSET
	_camera.rotation_degrees = Vector3(CAMERA_PITCH_DEG, 0.0, 0.0)
	add_child(_camera)


func _build_player() -> void:
	_player_root = Node3D.new()
	_player_root.name = "Player3D"
	_player_root.position = Render3DCoord.to_world(_player_logic_pos, 0.0)
	add_child(_player_root)

	# 脚底椭圆接触投影（y = LAYER_SHADOW）
	var sh_mat: StandardMaterial3D = StandardMaterial3D.new()
	sh_mat.albedo_texture = BillboardTextureFactory.get_shadow_ellipse_texture()
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.render_priority = 1
	var sh_mi: MeshInstance3D = MeshInstance3D.new()
	var sh_pm: PlaneMesh = PlaneMesh.new()
	sh_pm.size = Vector2(0.74, 0.44)
	sh_mi.mesh = sh_pm
	sh_mi.material_override = sh_mat
	sh_mi.position = Vector3(0.0, Render3DCoord.LAYER_SHADOW, 0.02)
	_player_root.add_child(sh_mi)

	# 地面柔和细弧朝向指示（y = LAYER_RUNE，替代突兀黄色尖三角）
	var aim_mat: StandardMaterial3D = StandardMaterial3D.new()
	aim_mat.albedo_texture = BillboardTextureFactory.get_facing_arc_texture()
	aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_mat.render_priority = 3
	_player_aim_marker = MeshInstance3D.new()
	var apm: PlaneMesh = PlaneMesh.new()
	apm.size = Vector2(1.12, 1.12)
	_player_aim_marker.mesh = apm
	_player_aim_marker.material_override = aim_mat
	_player_aim_marker.position = Vector3(0.0, Render3DCoord.LAYER_RUNE, 0.0)
	_player_root.add_child(_player_aim_marker)

	# 2D 纸片人主角（BILLBOARD_FIXED_Y + ALPHA_CUT_DISCARD，优先加载 4 帧行走序列）
	_player_frames = SurvivorAssetLoader.get_hero_walk_frames()
	_player_frame_idx = 0
	_player_sprite = Sprite3D.new()
	var htex: Texture2D = _player_frames[0]
	_player_sprite.texture = htex
	var hh: float = maxf(1.0, float(htex.get_height())) if htex != null else 160.0
	var target_h_m: float = 1.64 if _player_frames.size() > 1 else 1.56
	var px_size: float = target_h_m / hh
	var foot_margin_px: float = (hh * (6.0 / 256.0)) if SurvivorAssetLoader.has_external_texture(SurvivorAssetLoader.FILE_HERO_FANGYUAN) else 0.0
	_player_foot_half_h = (hh * 0.5 - foot_margin_px) * px_size
	_player_sprite.pixel_size = px_size
	_player_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_player_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_player_sprite.alpha_scissor_threshold = 0.48
	_player_sprite.centered = true
	_player_sprite.position = Vector3(0.0, _player_foot_half_h, 0.0)
	_player_sprite.shaded = false
	_player_root.add_child(_player_sprite)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.build_theme()
	_hud_layer.add_child(_root)

	# 屏幕投影名牌层（位于所有弹窗下方）
	_label_layer = Control.new()
	_label_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_label_layer)
	for f: LobbyFacility3D in _facilities:
		var tag: PanelContainer = _make_world_tag(f.display_name, UiTheme.TEXT_IVORY)
		_label_layer.add_child(tag)
		_facility_tags[f.facility_id] = tag
	_player_tag = _make_world_tag(GameState.HERO_NAME, UiTheme.TEXT_GOLD)
	_label_layer.add_child(_player_tag)

	# 左上角紧凑角色卡（完全腾出顶部中央给试炼之门牌坊与铭牌）
	var hero_card: PanelContainer = PanelContainer.new()
	hero_card.position = Vector2(14.0, 12.0)
	hero_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.035, 0.075, 0.066, 0.94), UiTheme.BORDER_BRONZE, 10, 7, 1, 8))
	_root.add_child(hero_card)
	var hb_left: HBoxContainer = HBoxContainer.new()
	hb_left.add_theme_constant_override("separation", 10)
	hero_card.add_child(hb_left)

	var avatar_box: PanelContainer = PanelContainer.new()
	avatar_box.custom_minimum_size = Vector2(46, 46)
	avatar_box.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	avatar_box.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.07, 0.14, 0.12, 1.0), UiTheme.BORDER_GOLD, 2, 2, 2, 8))
	hb_left.add_child(avatar_box)
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = SurvivorAssetLoader.get_hero_portrait_texture()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.custom_minimum_size = Vector2(42, 42)
	avatar_box.add_child(portrait)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_left.add_child(hv)
	var name_lbl: Label = Label.new()
	name_lbl.text = GameState.HERO_NAME
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	hv.add_child(name_lbl)
	_default_gu_lbl = Label.new()
	_default_gu_lbl.add_theme_font_size_override("font_size", 12)
	_default_gu_lbl.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
	hv.add_child(_default_gu_lbl)

	# 右上角紧凑状态与按钮栏（元石胶囊 + 小按钮组）
	var tr_vbox: VBoxContainer = VBoxContainer.new()
	tr_vbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_vbox.offset_right = -14.0
	tr_vbox.offset_left = -356.0
	tr_vbox.offset_top = 12.0
	tr_vbox.offset_bottom = 200.0
	tr_vbox.add_theme_constant_override("separation", 8)
	tr_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tr_vbox)

	var tr_row: HBoxContainer = HBoxContainer.new()
	tr_row.alignment = BoxContainer.ALIGNMENT_END
	tr_row.add_theme_constant_override("separation", 6)
	tr_vbox.add_child(tr_row)

	var stone_pill: PanelContainer = PanelContainer.new()
	stone_pill.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.035, 0.075, 0.066, 0.94), UiTheme.BORDER_GOLD, 10, 5, 1, 6))
	_stones_lbl = Label.new()
	_stones_lbl.add_theme_font_size_override("font_size", 13)
	_stones_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	stone_pill.add_child(_stones_lbl)
	tr_row.add_child(stone_pill)

	var sw2d_btn: Button = Button.new()
	sw2d_btn.text = "2D 俯视"
	sw2d_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		GameState.meta.settings["render_mode"] = "2d"
		SaveManager.save_meta(GameState.meta)
		if get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(LOBBY_2D_PATH)
	)
	tr_row.add_child(sw2d_btn)

	var set_btn: Button = Button.new()
	set_btn.text = "道心·设置"
	set_btn.pressed.connect(func() -> void: _info_modals.show_heart_stele(_sdata.get_sorted_chapters(), _tables.gu.size() if _tables != null else 0, "3d"))
	tr_row.add_child(set_btn)

	var back_btn: Button = Button.new()
	back_btn.text = "返回"
	back_btn.pressed.connect(func() -> void:
		if get_tree() != null:
			get_tree().change_scene_to_file(MAIN_SCENE_PATH)
	)
	tr_row.add_child(back_btn)

	# 右上小地图（右对齐置于按钮栏正下方）
	var mm_wrap: HBoxContainer = HBoxContainer.new()
	mm_wrap.alignment = BoxContainer.ALIGNMENT_END
	mm_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vbox.add_child(mm_wrap)
	_minimap = LobbyMinimap.new()
	mm_wrap.add_child(_minimap)

	var hint: Label = Label.new()
	hint.text = "WASD / 方向键 / 摇杆走动 · 靠近设施按 E / 空格 或点右下按钮交互"
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -280.0
	hint.offset_right = 280.0
	hint.offset_top = -36.0
	hint.offset_bottom = -12.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	_root.add_child(hint)

	# 左下摇杆（增加 28px 左下安全边距，防止底部圆环切边）
	_joystick = TouchJoystick.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 28.0
	_joystick.offset_right = 174.0
	_joystick.offset_top = -174.0
	_joystick.offset_bottom = -28.0
	_root.add_child(_joystick)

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
		if target_mode == "2d" and get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(LOBBY_2D_PATH)
	)
	_info_modals.legacy_mode_requested.connect(func() -> void:
		if get_tree() != null and get_tree().current_scene == self:
			get_tree().change_scene_to_file(MAIN_SCENE_PATH)
	)
	_info_modals.closed.connect(func() -> void: GameState.survivor_flow.enter_lobby())
	_root.add_child(_info_modals)
	if _joystick != null:
		_joystick.visible = bool(GameState.meta.settings.get("touch_controls", true))


func _make_world_tag(text: String, text_col: Color) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.11, 0.09, 0.88), Color(0.45, 0.42, 0.28, 0.72), 8, 2, 1, 4))
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", text_col)
	pc.add_child(lbl)
	return pc


func _ensure_data() -> void:
	_tables = DataDB.get_tables()
	if _tables == null or _tables.gu.is_empty():
		_tables = DataLoader.new().load_from_dir("res://data").tables
	_sdata = GameState.survivor_data
	if _sdata == null or _sdata.chapters.is_empty():
		_sdata = SurvivorDataLoader.new()
		_sdata.load_from_dir("res://data", _tables)
