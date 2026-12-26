class_name Battle3D
extends Node3D
## 真 2.5D 透视肉鸽割草战斗场景（Node3D 倾斜相机 + 3D 滚动地面 + Billboard 纸片人 + 2D 投影血条/飘字）。
## 100% 复用 core/survivors/* 纯逻辑、ObjectPool、BattleDamageTextNode、SurvivorHud 与 AudioManager。

signal exit_requested()

const CAMERA_FOV: float = 40.0
const CAMERA_PITCH_DEG: float = -56.0
const CAMERA_DIST: float = 10.6
const CAMERA_OFFSET: Vector3 = Vector3(0.0, 8.7878, 5.9275) # sin(56°)*10.6, cos(56°)*10.6
const XP_MAGNET_RANGE: float = 115.0
const XP_PICKUP_RANGE: float = 24.0
const LOBBY_3D_SCENE_PATH: String = "res://scenes/render3d/lobby_3d.tscn"

var _session: SurvivorSession = SurvivorSession.new()
var _rng: RngService = RngService.new()
var _dps_tracker: RangeDpsTracker = RangeDpsTracker.new()
var _tables: DataTables = null
var _sdata: SurvivorDataLoader = null
var _chapter_def: ChapterDef = null
var _chapter_id: String = "ch_qingmao"
var _mode: String = "normal"
var _map_title: String = "青茅山 · 竹海狼潮"
var _chapter_reward_stones: int = 80
var _hint_text: String = ""

var _arena: BattleArena3D = null
var _player_root: Node3D = null
var _player_sprite: Sprite3D = null
var _player_aim_marker: MeshInstance3D = null
var _player_logic_pos: Vector2 = Vector2.ZERO
var _camera: Camera3D = null

var _enemy_layer: Node3D = null
var _proj_layer: Node3D = null
var _orb_layer: Node3D = null
var _overlay_layer: CanvasLayer = null
var _hp_overlay: BattleHpOverlay2D = null
var _text_layer: Node2D = null
var _hud: SurvivorHud = null

var _enemy_pool: ObjectPool = ObjectPool.new()
var _proj_pool: ObjectPool = ObjectPool.new()
var _orb_pool: ObjectPool = ObjectPool.new()
var _text_pool: ObjectPool = ObjectPool.new()
var _text_anchors: Dictionary = {} # instance_id -> {world: Vector3, rise_px: float}

const SPAWN_EXPAND_MIN_M: float = 1.0
const SPAWN_EXPAND_MAX_M: float = 1.75

var _spawn_radius_min: float = SurvivorRules.SPAWN_RADIUS_MIN
var _spawn_radius_max: float = SurvivorRules.SPAWN_RADIUS_MAX
var _frustum_radius_m: float = 0.0
var _frustum_quad_m: PackedVector2Array = PackedVector2Array()

var _is_paused: bool = false
var _is_leveling: bool = false
var _is_moving: bool = false
var _last_move_dir: Vector2 = Vector2.RIGHT
var _walk_clock: float = 0.0
var _player_frames: Array[Texture2D] = []
var _player_frame_idx: int = 0
var _player_anim_t: float = 0.0
var _player_foot_half_h: float = 0.68
var _hud_refresh_acc: float = 0.0
var _lifesteal_heal_acc: float = 0.0
var _range_clock: float = 0.0
var _shake_timer: float = 0.0
var _shake_power: float = 0.0
var _shake_duration: float = 0.2
var _range_ctrl: RangeTarget3DController = RangeTarget3DController.new()
var _range_dummy_node: BattleEnemy3D = null
var _opening_pack_pending: bool = false


func _ready() -> void:
	_ensure_data_loaded()
	_build_environment()
	_build_scene_tree()
	_init_pools()
	_refresh_spawn_radii()
	var flow: SurvivorFlow = GameState.survivor_flow
	var start_ch: String = flow.active_chapter_id if not flow.active_chapter_id.is_empty() else "ch_qingmao"
	var start_mode: String = flow.active_mode if not flow.active_mode.is_empty() else "normal"
	var start_gu: String = flow.selected_main_gu_id if not flow.selected_main_gu_id.is_empty() else GameState.meta.default_main_gu_id
	start_battle(start_ch, start_mode, start_gu)


func _exit_tree() -> void:
	_text_anchors.clear()
	_enemy_pool.dispose_all()
	_proj_pool.dispose_all()
	_orb_pool.dispose_all()
	_text_pool.dispose_all()
	if _arena != null:
		_arena.clear_rings()


## 启动或重开指定章节、模式与初始主攻蛊的 3D 透视战斗。
func start_battle(chapter_id: String = "ch_qingmao", mode: String = "normal", main_gu_id: String = "lunar_blade_gu") -> void:
	_ensure_data_loaded()
	_chapter_id = chapter_id
	_mode = mode
	_chapter_def = _sdata.get_chapter(chapter_id)
	var wave_ids: Array[String] = []
	if _mode == "range":
		_map_title = "试蛊靶场（3D）"
		_chapter_reward_stones = 0
		wave_ids = ["wave_range_dummy"]
	elif _chapter_def != null:
		var short_name: String = _chapter_def.name.replace("第1章·", "").replace("第2章·", "").replace("第3章·", "")
		_map_title = "%s · %s（3D）" % [short_name, _chapter_def.subtitle.split(" · ")[-1]]
		_chapter_reward_stones = _chapter_def.reward_stones_elite if mode == "elite" else _chapter_def.reward_stones_normal
		wave_ids = _chapter_def.elite_wave_ids if mode == "elite" else (_chapter_def.endless_wave_ids if mode == "endless" else _chapter_def.normal_wave_ids)
	else:
		_map_title = "青茅山 · 试炼（3D）"
		wave_ids = ["wave_qm_n1", "wave_qm_n2", "wave_qm_n3"]

	var base_waves: Array[WaveDef] = []
	for wid: String in wave_ids:
		var wd: WaveDef = _sdata.get_wave(wid)
		if wd != null:
			base_waves.append(wd)
	var wave_list: Array[WaveDef] = SurvivorRules.build_mode_waves(base_waves, mode)

	_clear_pools_and_vfx()
	_rng.reseed(int(Time.get_ticks_usec()) ^ 20261225)
	var auto_aim: bool = bool(GameState.meta.settings.get("auto_aim", true))
	var show_dmg: bool = bool(GameState.meta.settings.get("show_damage_numbers", true))
	var boar_init: int = 1 if (mode == "range" and main_gu_id == "might_white_boar") else 0
	var actual_main: String = "lunar_blade_gu" if main_gu_id == "might_white_boar" else main_gu_id
	_session.setup(chapter_id, mode, wave_list, actual_main, auto_aim, show_dmg)
	if boar_init > 0:
		_session.set_range_loadout(actual_main, 1, boar_init)

	_player_logic_pos = Vector2.ZERO
	_last_move_dir = Vector2.RIGHT
	_is_paused = false
	_is_leveling = false
	_is_moving = false
	_lifesteal_heal_acc = 0.0
	_range_clock = 0.0
	_shake_timer = 0.0
	_range_ctrl.reset()
	_range_dummy_node = null
	_opening_pack_pending = (mode != "range")
	_dps_tracker.reset()
	_sync_player_and_camera(0.0)
	_refresh_spawn_radii()

	_hud.hide_all_modals()
	if _hud.joystick != null:
		_hud.joystick.reset()
	if _mode == "range":
		_hint_text = "靶场模式：右侧切换蛊虫/转数/白豕蛊与移动练习怪"
		_range_ctrl.setup_dummy(_enemy_pool, _sdata)
		_range_dummy_node = _range_ctrl.dummy_node
		_hud.set_range_mode(true, _session.main_gu_id, 1, boar_init)
	else:
		_hint_text = "WASD / 方向键 / 摇杆移动 · 收集玉珠升级三选一"
		_hud.set_range_mode(false)
	_hud.update_hud(_session, _tables, _map_title, _hint_text)
	_update_2d_overlays(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _session.is_finished and not _is_leveling:
		_toggle_pause()


func _process(delta: float) -> void:
	if _is_paused or _is_leveling or _session.is_finished:
		return
	var dt: float = minf(delta, 0.05)
	_session.tick_player_timers(dt)
	_update_player_movement(dt)
	var aim_dir: Vector2 = _resolve_aim_dir()
	_update_player_visual(aim_dir, dt)

	if _mode == "range":
		_range_clock += dt
		_range_ctrl.tick(dt, _enemy_pool, _sdata)
	else:
		if _opening_pack_pending:
			_opening_pack_pending = false
			_spawn_opening_pack()
		_spawn_enemies(dt)

	_fire_weapons(dt, aim_dir)
	_update_projectiles(dt)
	_update_enemies(dt)
	_update_orbs(dt)
	_update_2d_overlays(dt)

	if _mode != "range" and _session.progression.pending_level_ups > 0:
		_open_level_up()
		return
	if _mode != "range" and _mode != "endless" and _session.spawner.all_waves_cleared and int(_enemy_pool.get_stats()["active"]) == 0:
		_finish_battle(true)
		return

	_hud_refresh_acc += dt
	if _hud_refresh_acc >= 0.08:
		_hud_refresh_acc = 0.0
		_hud.update_hud(_session, _tables, _map_title, _hint_text)
		if _mode == "range":
			var gd: GuDef = _tables.get_gu(_session.main_gu_id)
			var cur_r: int = _session.progression.get_gu_rank(_session.main_gu_id)
			_hud.update_range_stats(_dps_tracker.get_snapshot(_range_clock), gd.name if gd != null else _session.main_gu_id, cur_r)


func _set_range_moving_mobs(enabled: bool) -> void:
	_range_ctrl.set_moving_mobs(enabled, _enemy_pool, _sdata)


func _refresh_spawn_radii() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	var aspect: float = vp_size.x / maxf(1.0, vp_size.y)
	_frustum_quad_m = Render3DCoord.compute_frustum_ground_quad(CAMERA_OFFSET, CAMERA_PITCH_DEG, CAMERA_FOV, aspect, 0.0)
	var math_r: float = Render3DCoord.compute_frustum_max_ground_radius(CAMERA_OFFSET, CAMERA_PITCH_DEG, CAMERA_FOV, aspect, 0.0)
	var cam_r: float = Render3DCoord.compute_camera_ground_radius(_camera, vp_size, _player_root.position if _player_root != null else Vector3.ZERO, 0.0)
	_frustum_radius_m = maxf(math_r, cam_r)
	var pair: Vector2 = Render3DCoord.compute_safe_spawn_radii_px(_frustum_radius_m, SurvivorRules.SPAWN_RADIUS_MIN, SurvivorRules.SPAWN_RADIUS_MAX, 80.0)
	_spawn_radius_min = pair.x
	_spawn_radius_max = pair.y


func _update_player_movement(dt: float) -> void:
	var move_vec: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_vec.x += 1.0
	if _hud.joystick != null and _hud.joystick.visible and _hud.joystick.get_vector().length_squared() > 0.01:
		move_vec += _hud.joystick.get_vector()
	if move_vec.length_squared() > 1.0:
		move_vec = move_vec.normalized()
	_is_moving = move_vec.length_squared() > 0.001
	if _is_moving:
		_last_move_dir = move_vec.normalized()
		if _player_sprite != null and absf(move_vec.x) > 0.08:
			_player_sprite.flip_h = move_vec.x < 0.0
	_player_logic_pos += move_vec * _session.move_speed * dt
	_sync_player_and_camera(dt)


func _sync_player_and_camera(dt: float) -> void:
	var wp: Vector3 = Render3DCoord.to_world(_player_logic_pos, 0.0)
	if _player_root != null:
		_player_root.position = wp
	if _camera != null:
		_camera.position = wp + CAMERA_OFFSET
		_camera.rotation_degrees = Vector3(CAMERA_PITCH_DEG, 0.0, 0.0)
		if _shake_timer > 0.0:
			_shake_timer = maxf(0.0, _shake_timer - dt)
			var mag: float = _shake_power * (_shake_timer / maxf(0.05, _shake_duration))
			_camera.h_offset = sin(_shake_timer * 65.0) * mag
			_camera.v_offset = cos(_shake_timer * 79.0) * mag
		else:
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0
	if _arena != null:
		_arena.update_focus(_player_logic_pos)


func _update_player_visual(aim_dir: Vector2, dt: float) -> void:
	_walk_clock += dt
	if _player_sprite != null and not _player_frames.is_empty():
		var has_walk: bool = _player_frames.size() > 1
		if _is_moving and has_walk:
			_player_anim_t += dt * SurvivorAssetLoader.HERO_WALK_FPS
			var next_idx: int = int(floor(_player_anim_t)) % _player_frames.size()
			if next_idx != _player_frame_idx:
				_player_frame_idx = next_idx
				_player_sprite.texture = _player_frames[_player_frame_idx]
			_player_sprite.scale = Vector3.ONE
			_player_sprite.position.y = _player_foot_half_h
		elif _is_moving:
			_player_sprite.scale = Vector3.ONE
			_player_sprite.position.y = _player_foot_half_h + absf(sin(_walk_clock * 10.0)) * 0.04
		else:
			_player_anim_t = 0.0
			if _player_frame_idx != 0:
				_player_frame_idx = 0
				_player_sprite.texture = _player_frames[0]
			var breath: float = 1.0 + sin(_walk_clock * 2.4) * 0.015
			_player_sprite.scale = Vector3(1.0, breath, 1.0)
			_player_sprite.position.y = _player_foot_half_h * breath
		var blink_a: float = 0.42 if (_session.invuln_timer > 0.0 and int(floor(_walk_clock * 16.0)) % 2 == 0) else 1.0
		_player_sprite.modulate = Color(1.0, 1.0, 1.0, blink_a)
	if _player_aim_marker != null:
		_player_aim_marker.position = Vector3(0.0, Render3DCoord.LAYER_RUNE, 0.0)
		_player_aim_marker.rotation.y = atan2(aim_dir.x, aim_dir.y)


func _resolve_aim_dir() -> Vector2:
	if not _session.auto_aim:
		var screen_pos: Vector2 = get_viewport().get_mouse_position() if get_viewport() != null else Vector2.ZERO
		return Render3DCoord.screen_to_logic_aim(_camera, screen_pos, _player_logic_pos, _last_move_dir, 0.0)
	var positions: Array[Vector2] = []
	for n: Node in _enemy_pool.get_active_items():
		var e: BattleEnemy3D = n as BattleEnemy3D
		if e != null and e.alive:
			positions.append(e.logic_pos)
	return SurvivorCombatMath.find_nearest_enemy_dir(_player_logic_pos, positions, 620.0, _last_move_dir)


func _spawn_opening_pack() -> void:
	# 开局立即在透视梯形四边外沿刷出 5 只狼/山猪成群扑入，避免前 10 秒空场
	var ids: Array[String] = [
		"enemy_wild_wolf", "enemy_wild_wolf", "enemy_mountain_boar", "enemy_wild_wolf", "enemy_wild_wolf"
	]
	for i: int in range(ids.size()):
		var edef: EnemyDef = _sdata.get_enemy(ids[i])
		if edef == null:
			continue
		var node: BattleEnemy3D = _enemy_pool.acquire() as BattleEnemy3D
		if node == null:
			continue
		var pos: Vector2
		if _frustum_quad_m.size() == 4:
			pos = Render3DCoord.sample_trapezoid_outer_pos_logic(_frustum_quad_m, _player_logic_pos, 0.35, 0.90, _rng)
		else:
			var ang: float = float(i) * TAU / float(ids.size())
			pos = _player_logic_pos + Vector2(cos(ang), sin(ang)) * 680.0
		node.setup(edef, pos, 1.0, 1.0)


func _spawn_enemies(dt: float) -> void:
	var active_count: int = int(_enemy_pool.get_stats()["active"])
	var reqs: Array[Dictionary] = _session.spawner.tick(
		dt, active_count, _player_logic_pos, _spawn_radius_min, _spawn_radius_max, _rng
	)
	for req: Dictionary in reqs:
		var edef: EnemyDef = _sdata.get_enemy(str(req["enemy_id"]))
		if edef == null:
			continue
		var node: BattleEnemy3D = _enemy_pool.acquire() as BattleEnemy3D
		if node != null:
			var spawn_pos: Vector2 = req["pos"] as Vector2
			if _frustum_quad_m.size() == 4:
				spawn_pos = Render3DCoord.sample_trapezoid_outer_pos_logic(_frustum_quad_m, _player_logic_pos, SPAWN_EXPAND_MIN_M, SPAWN_EXPAND_MAX_M, _rng)
			node.setup(edef, spawn_pos, float(req["hp_scale"]), float(req["speed_scale"]))
			if bool(req.get("is_guaranteed", false)):
				_hint_text = "警兆：%s 逼近！" % edef.name


func _fire_weapons(dt: float, aim_dir: Vector2) -> void:
	for stats: Dictionary in _session.tick_weapons(dt, _tables):
		var gid: String = str(stats["gu_id"])
		if gid == "frost_needle":
			AudioManager.play("cast_ice")
		elif gid == "crimson_blood_moon":
			AudioManager.play("cast_blood")
		else:
			AudioManager.play("cast_moon")
		var count: int = maxi(1, int(stats.get("projectiles", 1)))
		var spread: float = 13.0 if gid == "frost_needle" else 16.0
		for ang: float in SurvivorCombatMath.compute_fan_angles(count, spread):
			var proj: BattleProjectile3D = _proj_pool.acquire() as BattleProjectile3D
			if proj != null:
				proj.setup(stats, _player_logic_pos + aim_dir * 18.0, aim_dir.rotated(ang))


func _update_projectiles(dt: float) -> void:
	var active_enemies: Array[Node] = _enemy_pool.get_active_items()
	for pn: Node in _proj_pool.get_active_items():
		var proj: BattleProjectile3D = pn as BattleProjectile3D
		if proj == null or not proj.alive:
			continue
		if proj.step(dt):
			_proj_pool.release(proj)
			continue
		var pr: float = proj.get_hit_radius()
		for en: Node in active_enemies:
			var e: BattleEnemy3D = en as BattleEnemy3D
			if e == null or not e.alive or proj.hit_ids.has(e.get_instance_id()):
				continue
			var hit_dist: float = pr + e.radius
			if proj.logic_pos.distance_squared_to(e.logic_pos) <= hit_dist * hit_dist:
				proj.hit_ids[e.get_instance_id()] = true
				_resolve_projectile_hit(proj, e)
				if proj.pierce_left <= 0:
					_proj_pool.release(proj)
					break
				proj.pierce_left -= 1


func _resolve_projectile_hit(proj: BattleProjectile3D, e: BattleEnemy3D) -> void:
	var kb: Vector2 = SurvivorCombatMath.compute_knockback(proj.direction, proj.knockback, e.knockback_resist)
	var killed: bool = e.apply_hit(proj.damage, kb, proj.slow_ratio, proj.slow_duration, proj.bleed_dps)
	_record_damage(proj.damage)
	var is_crit: bool = proj.damage >= 65
	AudioManager.play("crit_hit" if is_crit else "hit")
	var dmg_col: Color = Color(0.75, 0.94, 1.0) if proj.gu_id == "frost_needle" else (Color(1.0, 0.72, 0.68) if proj.gu_id == "crimson_blood_moon" else Color.WHITE)
	_spawn_damage_text(e.logic_pos, 0.85, str(proj.damage), dmg_col, 19, is_crit)
	if proj.lifesteal_ratio > 0.0:
		_lifesteal_heal_acc += float(proj.damage) * proj.lifesteal_ratio
		if _lifesteal_heal_acc >= 1.0:
			var heal_amt: int = int(floor(_lifesteal_heal_acc))
			_lifesteal_heal_acc -= float(heal_amt)
			var real_h: int = _session.heal_player(heal_amt)
			if real_h > 0:
				_arena.spawn_ring(_player_logic_pos, 46.0, Color(0.32, 0.92, 0.58, 0.85), 0.28)
				_spawn_damage_text(_player_logic_pos, 1.15, "+%d" % real_h, Color(0.42, 0.96, 0.62), 16)
	if proj.area_radius > 0.0:
		_trigger_aoe_splash(proj.logic_pos, proj.area_radius, maxi(1, int(round(float(proj.damage) * 0.45))), proj.gu_id, e.get_instance_id())
	if killed and e != _range_dummy_node:
		_kill_enemy(e)


func _trigger_aoe_splash(center: Vector2, aoe_r: float, splash_dmg: int, gu_id: String, skip_id: int) -> void:
	var col: Color = Color(0.45, 0.88, 1.0, 0.88) if gu_id == "frost_needle" else Color(0.96, 0.24, 0.24, 0.88)
	_arena.spawn_ring(center, aoe_r, col, 0.34)
	var r2: float = aoe_r * aoe_r
	for en: Node in _enemy_pool.get_active_items():
		var other: BattleEnemy3D = en as BattleEnemy3D
		if other == null or not other.alive or other.get_instance_id() == skip_id:
			continue
		if center.distance_squared_to(other.logic_pos) <= r2:
			var dead: bool = other.apply_hit(splash_dmg, Vector2.ZERO, 0.35 if gu_id == "frost_needle" else 0.0, 1.6, 0.0)
			_record_damage(splash_dmg)
			_spawn_damage_text(other.logic_pos, 0.72, str(splash_dmg), col, 15)
			if dead and other != _range_dummy_node:
				_kill_enemy(other)


func _update_enemies(dt: float) -> void:
	var positions: Array[Vector2] = []
	var radii: Array[float] = []
	var enemies: Array[BattleEnemy3D] = []
	for n: Node in _enemy_pool.get_active_items():
		var e: BattleEnemy3D = n as BattleEnemy3D
		if e != null and e.alive:
			enemies.append(e)
			positions.append(e.logic_pos)
			radii.append(e.radius)
	for i: int in range(enemies.size()):
		var e: BattleEnemy3D = enemies[i]
		var bleed_dmg: int = e.tick_status(dt)
		if bleed_dmg > 0:
			_record_damage(bleed_dmg)
			_spawn_damage_text(e.logic_pos, 0.78, str(bleed_dmg), Color(0.95, 0.32, 0.30), 15)
			if e.hp <= 0 and e != _range_dummy_node:
				_kill_enemy(e)
				continue
		if _mode == "range":
			continue
		var to_player: Vector2 = _player_logic_pos - e.logic_pos
		var dist: float = to_player.length()
		var chase_dir: Vector2 = to_player / dist if dist > 0.001 else Vector2.ZERO
		if absf(chase_dir.x) > 0.08:
			e.facing_x = 1.0 if chase_dir.x >= 0.0 else -1.0
		var sep: Vector2 = SurvivorCombatMath.compute_separation(i, e.logic_pos, e.radius, positions, radii, 130.0)
		e.set_logic_pos(e.logic_pos + (chase_dir * e.get_effective_speed() + sep + e.knockback_vel) * dt)
		if dist <= e.radius + 17.0 - 2.0:
			var dmg: int = _session.apply_player_damage(e.contact_damage)
			if dmg > 0:
				_trigger_shake(0.14, 0.22)
				AudioManager.play("player_hurt")
				_spawn_damage_text(_player_logic_pos, 1.25, "-%d" % dmg, Color(1.0, 0.30, 0.28), 22, true)
				_hud.update_hud(_session, _tables, _map_title, _hint_text)
				if _session.is_finished:
					_finish_battle(false)
					return


func _record_damage(dmg: int) -> void:
	_session.damage_dealt += dmg
	if _mode == "range":
		_dps_tracker.record_hit(dmg, _range_clock)


func _kill_enemy(e: BattleEnemy3D) -> void:
	if not e.alive:
		return
	var pos: Vector2 = e.logic_pos
	if e.tier == "boss":
		_trigger_shake(0.22, 0.34)
	elif e.tier == "elite":
		_trigger_shake(0.10, 0.16)
	_enemy_pool.release(e)
	_session.record_kill(e.stone_drop)
	var orb: BattleXpOrb3D = _orb_pool.acquire() as BattleXpOrb3D
	if orb != null:
		orb.setup(pos, e.xp_drop)


func _update_orbs(dt: float) -> void:
	for n: Node in _orb_pool.get_active_items():
		var orb: BattleXpOrb3D = n as BattleXpOrb3D
		if orb == null or not orb.alive:
			continue
		var diff: Vector2 = _player_logic_pos - orb.logic_pos
		var d: float = diff.length()
		if d <= XP_PICKUP_RANGE:
			_session.progression.gain_xp(orb.xp_value)
			AudioManager.play("pickup_xp")
			_orb_pool.release(orb)
		elif d <= XP_MAGNET_RANGE:
			var dir: Vector2 = diff / maxf(1.0, d)
			orb.set_logic_pos(orb.logic_pos + dir * 360.0 * dt, dir)
		else:
			orb.set_logic_pos(orb.logic_pos, Vector2.ZERO)


func _update_2d_overlays(dt: float) -> void:
	if _camera == null:
		return
	# 1. 屏幕投影敌方血条与手动瞄准准星
	if _hp_overlay != null:
		var bars: Array[Dictionary] = []
		for n: Node in _enemy_pool.get_active_items():
			var e: BattleEnemy3D = n as BattleEnemy3D
			if e == null or not e.alive:
				continue
			if e.hp < e.max_hp or e.tier == "boss" or e.tier == "elite":
				var proj: Dictionary = Render3DCoord.project_to_screen(_camera, e.get_hp_bar_world_pos())
				if bool(proj["visible"]):
					bars.append({
						"pos": proj["screen_pos"] as Vector2,
						"w": 54.0 if e.tier == "boss" else (42.0 if e.tier == "elite" else 34.0),
						"h": 7.0 if e.tier == "boss" else 5.0,
						"ratio": float(e.hp) / float(maxi(1, e.max_hp)),
					})
		var mpos: Vector2 = get_viewport().get_mouse_position() if get_viewport() != null else Vector2.ZERO
		_hp_overlay.set_bars(bars, not _session.auto_aim, mpos)

	# 2. 屏幕投影伤害飘字对象池（带 is_position_behind() 保护）
	for n: Node in _text_pool.get_active_items():
		var t: BattleDamageTextNode = n as BattleDamageTextNode
		if t == null or not t.alive:
			continue
		if t.step(dt):
			_text_anchors.erase(t.get_instance_id())
			_text_pool.release(t)
			continue
		var anchor: Dictionary = _text_anchors.get(t.get_instance_id(), {}) as Dictionary
		if anchor.is_empty():
			continue
		var rise: float = float(anchor["rise_px"]) + (72.0 if t.is_crit else 52.0) * dt
		anchor["rise_px"] = rise
		var wp: Vector3 = anchor["world"] as Vector3
		var pr: Dictionary = Render3DCoord.project_to_screen(_camera, wp)
		t.visible = bool(pr["visible"])
		if t.visible:
			t.position = (pr["screen_pos"] as Vector2) + Vector2(0.0, -rise)


func _spawn_damage_text(logic_pos: Vector2, height_y: float, text: String, col: Color = Color.WHITE, font_size: int = 18, is_crit: bool = false) -> void:
	if not _session.show_damage_numbers or _camera == null:
		return
	var t: BattleDamageTextNode = _text_pool.acquire() as BattleDamageTextNode
	if t == null:
		return
	var wp: Vector3 = Render3DCoord.to_world(logic_pos, height_y)
	var pr: Dictionary = Render3DCoord.project_to_screen(_camera, wp)
	t.setup(pr["screen_pos"] as Vector2, text, col, font_size, is_crit)
	t.visible = bool(pr["visible"])
	_text_anchors[t.get_instance_id()] = {"world": wp, "rise_px": 0.0}


func _trigger_shake(power_m: float, duration: float) -> void:
	_shake_power = maxf(_shake_power, power_m)
	_shake_duration = maxf(duration, 0.08)
	_shake_timer = maxf(_shake_timer, duration)


func _open_level_up() -> void:
	_is_leveling = true
	_arena.spawn_ring(_player_logic_pos, 96.0, Color(0.98, 0.84, 0.36, 0.92), 0.52)
	AudioManager.play("level_up")
	_hud.show_level_up_choices(_session.progression.roll_level_up_choices(_tables, _rng, 3))
	_hud.update_hud(_session, _tables, _map_title, "空窍晋升！请选择一项强化")


func _on_level_up_selected(choice: Dictionary) -> void:
	AudioManager.play("ui_click")
	_session.apply_level_up_choice(choice)
	_hud.hide_level_up()
	_is_leveling = false
	_hint_text = "已强化：%s" % str(choice.get("name", ""))
	_hud.update_hud(_session, _tables, _map_title, _hint_text)


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	AudioManager.play("ui_click")
	var show_touch: bool = bool(GameState.meta.settings.get("touch_controls", true))
	_hud.set_pause_visible(_is_paused, _session.auto_aim, _session.show_damage_numbers, show_touch)


func _on_aim_toggled() -> void:
	_session.auto_aim = not _session.auto_aim
	GameState.meta.settings["auto_aim"] = _session.auto_aim
	AudioManager.play("ui_click")
	_hud.update_hud(_session, _tables, _map_title, "已切换为%s瞄准" % ("自动" if _session.auto_aim else "手动（跟随鼠标射线）"))


func _on_dmg_text_toggled(enabled: bool) -> void:
	_session.show_damage_numbers = enabled
	GameState.meta.settings["show_damage_numbers"] = enabled


func _finish_battle(victory: bool) -> void:
	AudioManager.play("victory" if victory else "defeat", 0.0)
	var summary: Dictionary = _session.settle_to_meta(GameState.meta, victory, _chapter_reward_stones, _chapter_def)
	SaveManager.save_meta(GameState.meta)
	_hud.update_hud(_session, _tables, _map_title, "战斗结束")
	_hud.show_result(summary, _tables)


func _on_exit_pressed() -> void:
	exit_requested.emit()
	if get_tree() != null and get_tree().current_scene == self:
		GameState.survivor_flow.enter_lobby()
		get_tree().change_scene_to_file(LOBBY_3D_SCENE_PATH)
	else:
		queue_free()


func _clear_pools_and_vfx() -> void:
	_text_anchors.clear()
	_enemy_pool.release_all()
	_proj_pool.release_all()
	_orb_pool.release_all()
	_text_pool.release_all()
	if _arena != null:
		_arena.clear_rings()


func _build_environment() -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.032, 0.068, 0.058, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.62, 0.55, 1.0)
	env.ambient_light_energy = 0.85
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.048, 0.105, 0.088, 1.0)
	env.fog_depth_begin = 11.0
	env.fog_depth_end = 24.5
	env.fog_density = 0.90
	we.environment = env
	add_child(we)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 24.0, 0.0)
	sun.light_color = Color(0.86, 0.94, 0.90, 1.0)
	sun.light_energy = 1.05
	sun.shadow_enabled = false
	add_child(sun)


func _build_scene_tree() -> void:
	_arena = BattleArena3D.new()
	add_child(_arena)
	_orb_layer = Node3D.new()
	add_child(_orb_layer)
	_enemy_layer = Node3D.new()
	add_child(_enemy_layer)
	_proj_layer = Node3D.new()
	add_child(_proj_layer)

	_build_player()

	_camera = Camera3D.new()
	_camera.name = "BattleCamera3D"
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = CAMERA_FOV
	_camera.near = 0.1
	_camera.far = 70.0
	_camera.current = true
	_camera.position = CAMERA_OFFSET
	_camera.rotation_degrees = Vector3(CAMERA_PITCH_DEG, 0.0, 0.0)
	add_child(_camera)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 5
	add_child(_overlay_layer)
	_hp_overlay = BattleHpOverlay2D.new()
	_overlay_layer.add_child(_hp_overlay)
	_text_layer = Node2D.new()
	_overlay_layer.add_child(_text_layer)

	_hud = SurvivorHud.new()
	_hud.pause_pressed.connect(_toggle_pause)
	_hud.resume_pressed.connect(_toggle_pause)
	_hud.restart_pressed.connect(func() -> void: start_battle(_chapter_id, _mode, _session.main_gu_id))
	_hud.exit_pressed.connect(_on_exit_pressed)
	_hud.aim_toggled.connect(_on_aim_toggled)
	_hud.dmg_text_toggled.connect(_on_dmg_text_toggled)
	_hud.touch_toggled.connect(func(on: bool) -> void:
		GameState.meta.settings["touch_controls"] = on
		SaveManager.save_meta(GameState.meta)
	)
	_hud.level_up_selected.connect(_on_level_up_selected)
	_hud.range_loadout_changed.connect(func(gid: String, r: int, br: int) -> void:
		AudioManager.play("ui_click")
		_session.set_range_loadout(gid, r, br)
		_hud.update_hud(_session, _tables, _map_title, "已切换靶场配装")
	)
	_hud.range_mobs_toggled.connect(_set_range_moving_mobs)
	_hud.range_reset_pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		_dps_tracker.reset()
	)
	add_child(_hud)
	_hud.set_joystick_visible(bool(GameState.meta.settings.get("touch_controls", true)))


func _build_player() -> void:
	_player_root = Node3D.new()
	_player_root.name = "Player3D"
	add_child(_player_root)

	var sh_mat: StandardMaterial3D = StandardMaterial3D.new()
	sh_mat.albedo_texture = BillboardTextureFactory.get_shadow_ellipse_texture()
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.render_priority = 1
	var sh_mi: MeshInstance3D = MeshInstance3D.new()
	var sh_pm: PlaneMesh = PlaneMesh.new()
	sh_pm.size = Vector2(0.70, 0.42)
	sh_mi.mesh = sh_pm
	sh_mi.material_override = sh_mat
	sh_mi.position = Vector3(0.0, Render3DCoord.LAYER_SHADOW, 0.02)
	_player_root.add_child(sh_mi)

	var aim_mat: StandardMaterial3D = StandardMaterial3D.new()
	aim_mat.albedo_texture = BillboardTextureFactory.get_facing_arc_texture()
	aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_mat.render_priority = 3
	_player_aim_marker = MeshInstance3D.new()
	var apm: PlaneMesh = PlaneMesh.new()
	apm.size = Vector2(1.08, 1.08)
	_player_aim_marker.mesh = apm
	_player_aim_marker.material_override = aim_mat
	_player_aim_marker.position = Vector3(0.0, Render3DCoord.LAYER_RUNE, 0.0)
	_player_root.add_child(_player_aim_marker)

	_player_frames = SurvivorAssetLoader.get_hero_walk_frames()
	_player_frame_idx = 0
	_player_sprite = Sprite3D.new()
	var htex: Texture2D = _player_frames[0]
	_player_sprite.texture = htex
	var hh: float = maxf(1.0, float(htex.get_height())) if htex != null else 160.0
	var target_h_m: float = 1.50 if _player_frames.size() > 1 else 1.38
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


func _init_pools() -> void:
	_enemy_pool.setup(_enemy_layer, func() -> Node: return BattleEnemy3D.new(), 24)
	_proj_pool.setup(_proj_layer, func() -> Node: return BattleProjectile3D.new(), 20)
	_orb_pool.setup(_orb_layer, func() -> Node: return BattleXpOrb3D.new(), 24)
	_text_pool.setup(_text_layer, func() -> Node: return BattleDamageTextNode.new(), 24)


func _ensure_data_loaded() -> void:
	_tables = DataDB.get_tables()
	if _tables == null or _tables.gu.is_empty():
		_tables = DataLoader.new().load_from_dir("res://data").tables
	_sdata = GameState.survivor_data
	if _sdata == null or _sdata.waves.is_empty():
		_sdata = SurvivorDataLoader.new()
		_sdata.load_from_dir("res://data", _tables)
