class_name SurvivorBattle
extends Node2D
## 2D/2.5D 俯视角肉鸽割草战斗主场景（支持普通/精英/无尽/试蛊靶场四种模式）。

signal exit_requested()

const XP_MAGNET_RANGE: float = 115.0
const XP_PICKUP_RANGE: float = 24.0
const LOBBY_SCENE_PATH: String = "res://scenes/lobby/survivor_lobby.tscn"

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

var _arena_bg: SurvivorArenaBg = null
var _player_node: BattlePlayerNode = null
var _camera: Camera2D = null
var _hud: SurvivorHud = null
var _enemy_layer: Node2D = null
var _orb_layer: Node2D = null
var _proj_layer: Node2D = null
var _text_layer: Node2D = null
var _vfx_layer: Node2D = null

var _enemy_pool: ObjectPool = ObjectPool.new()
var _proj_pool: ObjectPool = ObjectPool.new()
var _orb_pool: ObjectPool = ObjectPool.new()
var _text_pool: ObjectPool = ObjectPool.new()

var _is_paused: bool = false
var _is_leveling: bool = false
var _last_move_dir: Vector2 = Vector2.RIGHT
var _hud_refresh_acc: float = 0.0
var _lifesteal_heal_acc: float = 0.0
var _range_clock: float = 0.0
var _shake_timer: float = 0.0
var _shake_power: float = 0.0
var _shake_duration: float = 0.2
var _range_ctrl: RangeTargetController = RangeTargetController.new()
var _range_dummy_node: BattleEnemyNode = null
var _opening_pack_pending: bool = false


func _ready() -> void:
	_ensure_data_loaded()
	_build_scene_tree()
	_init_pools()
	var flow: SurvivorFlow = GameState.survivor_flow
	var start_ch: String = flow.active_chapter_id if not flow.active_chapter_id.is_empty() else "ch_qingmao"
	var start_mode: String = flow.active_mode if not flow.active_mode.is_empty() else "normal"
	var start_gu: String = flow.selected_main_gu_id if not flow.selected_main_gu_id.is_empty() else GameState.meta.default_main_gu_id
	start_battle(start_ch, start_mode, start_gu)


func _exit_tree() -> void:
	_enemy_pool.dispose_all()
	_proj_pool.dispose_all()
	_orb_pool.dispose_all()
	_text_pool.dispose_all()


## 启动或重开指定章节、模式与初始主攻蛊的战斗。
func start_battle(chapter_id: String = "ch_qingmao", mode: String = "normal", main_gu_id: String = "lunar_blade_gu") -> void:
	_ensure_data_loaded()
	_chapter_id = chapter_id
	_mode = mode
	_chapter_def = _sdata.get_chapter(chapter_id)
	var wave_ids: Array[String] = []
	if _mode == "range":
		_map_title = "试蛊靶场"
		_chapter_reward_stones = 0
		wave_ids = ["wave_range_dummy"]
	elif _chapter_def != null:
		var short_name: String = _chapter_def.name.replace("第1章·", "").replace("第2章·", "").replace("第3章·", "")
		_map_title = "%s · %s" % [short_name, _chapter_def.subtitle.split(" · ")[-1]]
		_chapter_reward_stones = _chapter_def.reward_stones_elite if mode == "elite" else _chapter_def.reward_stones_normal
		wave_ids = _chapter_def.elite_wave_ids if mode == "elite" else (_chapter_def.endless_wave_ids if mode == "endless" else _chapter_def.normal_wave_ids)
	else:
		_map_title = "青茅山 · 试炼"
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
	_player_node.position = Vector2.ZERO
	_player_node.reset_motion()
	_camera.position = Vector2.ZERO
	_arena_bg.update_focus(Vector2.ZERO)
	_last_move_dir = Vector2.RIGHT
	_is_paused = false
	_is_leveling = false
	_lifesteal_heal_acc = 0.0
	_range_clock = 0.0
	_range_ctrl.reset()
	_range_dummy_node = null
	_opening_pack_pending = (mode != "range")
	_dps_tracker.reset()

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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _session.is_finished and not _is_leveling:
		_toggle_pause()


func _process(delta: float) -> void:
	if _is_paused or _is_leveling or _session.is_finished:
		return
	var dt: float = minf(delta, 0.05)
	_session.tick_player_timers(dt)
	var previous_pos: Vector2 = _player_node.position
	_update_player_movement(dt)
	var aim_dir: Vector2 = _resolve_aim_dir()
	_player_node.update_visual(aim_dir, _session.invuln_timer, dt, _player_node.position - previous_pos)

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
	_update_damage_texts(dt)

	if _mode != "range" and _session.progression.pending_level_ups > 0:
		_open_level_up()
		return
	if _mode != "range" and _mode != "endless" and _session.spawner.all_waves_cleared and _enemy_pool.get_stats()["active"] == 0:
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
	var moving: bool = move_vec.length_squared() > 0.001
	if moving:
		_last_move_dir = move_vec.normalized()
	_player_node.position += move_vec * _session.move_speed * dt
	var shake_off: Vector2 = Vector2.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - dt)
		var mag: float = _shake_power * (_shake_timer / maxf(0.05, _shake_duration))
		shake_off = Vector2(sin(_shake_timer * 65.0) * mag, cos(_shake_timer * 79.0) * mag)
	_camera.position = _player_node.position + shake_off
	_arena_bg.update_focus(_player_node.position, dt)


func _resolve_aim_dir() -> Vector2:
	if not _session.auto_aim:
		var diff: Vector2 = get_global_mouse_position() - _player_node.position
		return diff.normalized() if diff.length_squared() > 4.0 else _last_move_dir
	var positions: Array[Vector2] = []
	for n: Node in _enemy_pool.get_active_items():
		var e: BattleEnemyNode = n as BattleEnemyNode
		if e != null and e.alive:
			positions.append(e.position)
	return SurvivorCombatMath.find_nearest_enemy_dir(_player_node.position, positions, 580.0, _last_move_dir)


func _spawn_opening_pack() -> void:
	# 开局立即在屏幕四边外围刷出 5 只狼/山猪成群扑入，避免前 10 秒空场
	var ids: Array[String] = [
		"enemy_wild_wolf", "enemy_wild_wolf", "enemy_mountain_boar", "enemy_wild_wolf", "enemy_wild_wolf"
	]
	var offsets: Array[Vector2] = [
		Vector2(-680.0, -140.0),
		Vector2(680.0, -120.0),
		Vector2(0.0, -410.0),
		Vector2(-460.0, 400.0),
		Vector2(470.0, 390.0),
	]
	for i: int in range(ids.size()):
		var edef: EnemyDef = _sdata.get_enemy(ids[i])
		if edef == null:
			continue
		var node: BattleEnemyNode = _enemy_pool.acquire() as BattleEnemyNode
		if node != null:
			node.setup(edef, _player_node.position + offsets[i], 1.0, 1.0)


func _spawn_enemies(dt: float) -> void:
	var active_count: int = int(_enemy_pool.get_stats()["active"])
	var reqs: Array[Dictionary] = _session.spawner.tick(
		dt, active_count, _player_node.position, SurvivorRules.SPAWN_RADIUS_MIN, SurvivorRules.SPAWN_RADIUS_MAX, _rng
	)
	for req: Dictionary in reqs:
		var edef: EnemyDef = _sdata.get_enemy(str(req["enemy_id"]))
		if edef == null:
			continue
		var node: BattleEnemyNode = _enemy_pool.acquire() as BattleEnemyNode
		if node != null:
			node.setup(edef, req["pos"] as Vector2, float(req["hp_scale"]), float(req["speed_scale"]))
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
			var proj: BattleProjectileNode = _proj_pool.acquire() as BattleProjectileNode
			if proj != null:
				proj.setup(stats, _player_node.position + aim_dir * 16.0, aim_dir.rotated(ang))


func _update_projectiles(dt: float) -> void:
	var active_enemies: Array[Node] = _enemy_pool.get_active_items()
	for pn: Node in _proj_pool.get_active_items():
		var proj: BattleProjectileNode = pn as BattleProjectileNode
		if proj == null or not proj.alive:
			continue
		if proj.step(dt):
			_proj_pool.release(proj)
			continue
		var pr: float = proj.get_hit_radius()
		for en: Node in active_enemies:
			var e: BattleEnemyNode = en as BattleEnemyNode
			if e == null or not e.alive or proj.hit_ids.has(e.get_instance_id()):
				continue
			var hit_dist: float = pr + e.radius
			if proj.position.distance_squared_to(e.position) <= hit_dist * hit_dist:
				proj.hit_ids[e.get_instance_id()] = true
				_resolve_projectile_hit(proj, e)
				if proj.pierce_left <= 0:
					_proj_pool.release(proj)
					break
				proj.pierce_left -= 1


func _resolve_projectile_hit(proj: BattleProjectileNode, e: BattleEnemyNode) -> void:
	var kb: Vector2 = SurvivorCombatMath.compute_knockback(proj.direction, proj.knockback, e.knockback_resist)
	var killed: bool = e.apply_hit(proj.damage, kb, proj.slow_ratio, proj.slow_duration, proj.bleed_dps)
	_record_damage(proj.damage)
	var is_crit: bool = proj.damage >= 65
	AudioManager.play("crit_hit" if is_crit else "hit")
	var dmg_col: Color = Color(0.75, 0.94, 1.0) if proj.gu_id == "frost_needle" else (Color(1.0, 0.72, 0.68) if proj.gu_id == "crimson_blood_moon" else Color.WHITE)
	_spawn_damage_text(e.position + Vector2(0, -e.radius - 6.0), str(proj.damage), dmg_col, 19, is_crit)
	if proj.lifesteal_ratio > 0.0:
		_lifesteal_heal_acc += float(proj.damage) * proj.lifesteal_ratio
		if _lifesteal_heal_acc >= 1.0:
			var heal_amt: int = int(floor(_lifesteal_heal_acc))
			_lifesteal_heal_acc -= float(heal_amt)
			var real_h: int = _session.heal_player(heal_amt)
			if real_h > 0:
				_player_node.trigger_lifesteal_pulse()
				_spawn_damage_text(_player_node.position + Vector2(0, -24), "+%d" % real_h, Color(0.42, 0.96, 0.62), 16)
	if proj.area_radius > 0.0:
		_trigger_aoe_splash(proj.position, proj.area_radius, maxi(1, int(round(float(proj.damage) * 0.45))), proj.gu_id, e.get_instance_id())
	if killed and e != _range_dummy_node:
		_kill_enemy(e)


func _trigger_aoe_splash(center: Vector2, aoe_r: float, splash_dmg: int, gu_id: String, skip_id: int) -> void:
	var ring: BattleRingVfx = BattleRingVfx.new()
	var col: Color = Color(0.45, 0.88, 1.0, 0.85) if gu_id == "frost_needle" else Color(0.95, 0.24, 0.24, 0.85)
	_vfx_layer.add_child(ring)
	ring.setup(center, aoe_r, col)
	var r2: float = aoe_r * aoe_r
	for en: Node in _enemy_pool.get_active_items():
		var other: BattleEnemyNode = en as BattleEnemyNode
		if other == null or not other.alive or other.get_instance_id() == skip_id:
			continue
		if center.distance_squared_to(other.position) <= r2:
			var dead: bool = other.apply_hit(splash_dmg, Vector2.ZERO, 0.35 if gu_id == "frost_needle" else 0.0, 1.6, 0.0)
			_record_damage(splash_dmg)
			_spawn_damage_text(other.position + Vector2(0, -other.radius), str(splash_dmg), col, 15)
			if dead and other != _range_dummy_node:
				_kill_enemy(other)


func _update_enemies(dt: float) -> void:
	var positions: Array[Vector2] = []
	var radii: Array[float] = []
	var enemies: Array[BattleEnemyNode] = []
	for n: Node in _enemy_pool.get_active_items():
		var e: BattleEnemyNode = n as BattleEnemyNode
		if e != null and e.alive:
			enemies.append(e)
			positions.append(e.position)
			radii.append(e.radius)
	for i: int in range(enemies.size()):
		var e: BattleEnemyNode = enemies[i]
		var bleed_dmg: int = e.tick_status(dt)
		if bleed_dmg > 0:
			_record_damage(bleed_dmg)
			_spawn_damage_text(e.position + Vector2(0, -e.radius), str(bleed_dmg), Color(0.95, 0.32, 0.30), 15)
			if e.hp <= 0 and e != _range_dummy_node:
				_kill_enemy(e)
				continue
		if _mode == "range":
			continue
		var to_player: Vector2 = _player_node.position - e.position
		var dist: float = to_player.length()
		var chase_dir: Vector2 = to_player / dist if dist > 0.001 else Vector2.ZERO
		if absf(chase_dir.x) > 0.08:
			e.facing_x = 1.0 if chase_dir.x >= 0.0 else -1.0
		var sep: Vector2 = SurvivorCombatMath.compute_separation(i, e.position, e.radius, positions, radii, 130.0)
		e.position += (chase_dir * e.get_effective_speed() + sep + e.knockback_vel) * dt
		if dist <= e.radius + _player_node.radius - 2.0:
			var dmg: int = _session.apply_player_damage(e.contact_damage)
			if dmg > 0:
				_trigger_shake(8.5, 0.22)
				AudioManager.play("player_hurt")
				_spawn_damage_text(_player_node.position + Vector2(0, -24), "-%d" % dmg, Color(1.0, 0.30, 0.28), 22, true)
				_hud.update_hud(_session, _tables, _map_title, _hint_text)
				if _session.is_finished:
					_finish_battle(false)
					return


func _record_damage(dmg: int) -> void:
	_session.damage_dealt += dmg
	if _mode == "range":
		_dps_tracker.record_hit(dmg, _range_clock)


func _kill_enemy(e: BattleEnemyNode) -> void:
	if not e.alive:
		return
	var pos: Vector2 = e.position
	if e.tier == "boss":
		_trigger_shake(12.0, 0.34)
	elif e.tier == "elite":
		_trigger_shake(5.5, 0.16)
	_enemy_pool.release(e)
	_session.record_kill(e.stone_drop)
	var orb: BattleXpOrbNode = _orb_pool.acquire() as BattleXpOrbNode
	if orb != null:
		orb.setup(pos, e.xp_drop)


func _update_orbs(dt: float) -> void:
	for n: Node in _orb_pool.get_active_items():
		var orb: BattleXpOrbNode = n as BattleXpOrbNode
		if orb == null or not orb.alive:
			continue
		var diff: Vector2 = _player_node.position - orb.position
		var d: float = diff.length()
		if d <= XP_PICKUP_RANGE:
			_session.progression.gain_xp(orb.xp_value)
			AudioManager.play("pickup_xp")
			_orb_pool.release(orb)
		elif d <= XP_MAGNET_RANGE:
			var dir: Vector2 = diff / maxf(1.0, d)
			orb.set_magnet_dir(dir)
			orb.position += dir * 360.0 * dt
		else:
			orb.set_magnet_dir(Vector2.ZERO)


func _update_damage_texts(dt: float) -> void:
	for n: Node in _text_pool.get_active_items():
		var t: BattleDamageTextNode = n as BattleDamageTextNode
		if t != null and t.alive and t.step(dt):
			_text_pool.release(t)


func _spawn_damage_text(pos: Vector2, text: String, col: Color = Color.WHITE, font_size: int = 18, is_crit: bool = false) -> void:
	if not _session.show_damage_numbers:
		return
	var t: BattleDamageTextNode = _text_pool.acquire() as BattleDamageTextNode
	if t != null:
		t.setup(pos, text, col, font_size, is_crit)


func _trigger_shake(power: float, duration: float) -> void:
	_shake_power = maxf(_shake_power, power)
	_shake_duration = maxf(duration, 0.08)
	_shake_timer = maxf(_shake_timer, duration)


func _open_level_up() -> void:
	_is_leveling = true
	_player_node.trigger_level_up_pulse()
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
	_hud.update_hud(_session, _tables, _map_title, "已切换为%s瞄准" % ("自动" if _session.auto_aim else "手动（跟随鼠标）"))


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
		get_tree().change_scene_to_file(LOBBY_SCENE_PATH)
	else:
		queue_free()


func _clear_pools_and_vfx() -> void:
	_enemy_pool.release_all()
	_proj_pool.release_all()
	_orb_pool.release_all()
	_text_pool.release_all()
	for v: Node in _vfx_layer.get_children():
		v.queue_free()


func _ensure_data_loaded() -> void:
	_tables = DataDB.get_tables()
	if _tables == null or _tables.gu.is_empty():
		_tables = DataLoader.new().load_from_dir("res://data").tables
	_sdata = GameState.survivor_data
	if _sdata == null or _sdata.waves.is_empty():
		_sdata = SurvivorDataLoader.new()
		_sdata.load_from_dir("res://data", _tables)


func _build_scene_tree() -> void:
	_arena_bg = SurvivorArenaBg.new()
	add_child(_arena_bg)
	_orb_layer = Node2D.new()
	add_child(_orb_layer)
	_enemy_layer = Node2D.new()
	_enemy_layer.y_sort_enabled = true
	add_child(_enemy_layer)
	_player_node = BattlePlayerNode.new()
	add_child(_player_node)
	_proj_layer = Node2D.new()
	add_child(_proj_layer)
	_vfx_layer = Node2D.new()
	add_child(_vfx_layer)
	_text_layer = Node2D.new()
	add_child(_text_layer)
	_camera = Camera2D.new()
	_camera.enabled = true
	add_child(_camera)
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


func _init_pools() -> void:
	_enemy_pool.setup(_enemy_layer, func() -> Node: return BattleEnemyNode.new(), 24)
	_proj_pool.setup(_proj_layer, func() -> Node: return BattleProjectileNode.new(), 20)
	_orb_pool.setup(_orb_layer, func() -> Node: return BattleXpOrbNode.new(), 24)
	_text_pool.setup(_text_layer, func() -> Node: return BattleDamageTextNode.new(), 24)
