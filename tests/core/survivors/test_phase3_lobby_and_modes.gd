extends GutTest
## Phase 3 测试：章节解锁、精英倍率、无尽选蛊校验、通关解锁写入 MetaProgress、靶场滚动 DPS、外环防穿帮与大厅/多模式冒烟。

var _tables: DataTables = null
var _sdata: SurvivorDataLoader = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables
	_sdata = SurvivorDataLoader.new()
	var sres: Dictionary = _sdata.load_from_dir("res://data", _tables)
	assert_true(bool(sres["ok"]))


func test_chapter_unlocks_and_elite_scaling() -> void:
	var ch1: ChapterDef = _sdata.get_chapter("ch_qingmao")
	var ch2: ChapterDef = _sdata.get_chapter("ch_baigu")
	var ch3: ChapterDef = _sdata.get_chapter("ch_sanwang")
	var meta: MetaProgress = MetaProgress.new()

	assert_true(SurvivorRules.is_chapter_unlocked(ch1, meta))
	assert_false(SurvivorRules.is_chapter_unlocked(ch2, meta))
	assert_false(SurvivorRules.is_chapter_unlocked(ch3, meta))

	meta.record_chapter_clear("ch_qingmao", "normal")
	assert_true(SurvivorRules.is_chapter_unlocked(ch2, meta))
	assert_false(SurvivorRules.is_chapter_unlocked(ch3, meta))

	meta.record_chapter_clear("ch_baigu", "elite")
	assert_true(SurvivorRules.is_chapter_unlocked(ch3, meta))

	# 精英缩放不得污染原 WaveDef 对象
	var base_w: WaveDef = _sdata.get_wave(ch1.normal_wave_ids[0])
	var orig_hp: float = base_w.hp_scale
	var orig_int: float = base_w.spawn_interval_sec
	var elite_list: Array[WaveDef] = SurvivorRules.build_mode_waves([base_w], "elite")
	assert_eq(elite_list.size(), 1)
	assert_gt(elite_list[0].hp_scale, orig_hp)
	assert_gt(elite_list[0].speed_scale, base_w.speed_scale)
	assert_lt(elite_list[0].spawn_interval_sec, orig_int)
	assert_gt(elite_list[0].max_alive, base_w.max_alive)
	assert_almost_eq(base_w.hp_scale, orig_hp, 0.0001, "原波次配置不应被精英缩放修改")


func test_endless_gu_validation_and_clear_unlocks() -> void:
	var meta: MetaProgress = MetaProgress.new()
	var ch2: ChapterDef = _sdata.get_chapter("ch_baigu")
	var chapters: Array[ChapterDef] = _sdata.get_sorted_chapters()

	assert_true(SurvivorRules.can_select_endless_gu("lunar_blade_gu", meta, _tables))
	assert_true(SurvivorRules.can_select_endless_gu("frost_needle", meta, _tables))
	assert_true(SurvivorRules.can_select_endless_gu("crimson_blood_moon", meta, _tables))
	assert_false(SurvivorRules.can_select_endless_gu("might_white_boar", meta, _tables), "被动蛊不应作为开局主攻蛊")
	assert_false(SurvivorRules.can_select_endless_gu("bone_spear_gu", meta, _tables), "未解锁蛊不应被选中")
	assert_true(SurvivorRules.get_gu_unlock_hint("bone_spear_gu", chapters).contains("白骨山"))

	# 战败不解锁章节蛊
	var session: SurvivorSession = SurvivorSession.new()
	session.setup("ch_baigu", "normal", [_sdata.get_wave(ch2.normal_wave_ids[0])], "lunar_blade_gu")
	var fail_sum: Dictionary = session.settle_to_meta(meta, false, ch2.reward_stones_normal, ch2)
	assert_eq((fail_sum["newly_unlocked_gu_ids"] as Array).size(), 0)
	assert_false(meta.is_gu_unlocked("bone_spear_gu"))

	# 通关解锁 bone_spear_gu / moss_clear_heat 并写入元石
	session.setup("ch_baigu", "normal", [_sdata.get_wave(ch2.normal_wave_ids[0])], "lunar_blade_gu")
	var win_sum: Dictionary = session.settle_to_meta(meta, true, ch2.reward_stones_normal, ch2)
	assert_true(meta.is_gu_unlocked("bone_spear_gu"))
	assert_true(meta.is_gu_unlocked("moss_clear_heat"))
	assert_eq((win_sum["newly_unlocked_gu_ids"] as Array).size(), 2)
	assert_eq(meta.meta_stones, ch2.reward_stones_normal)


func test_range_dps_rolling_window() -> void:
	var tr: RangeDpsTracker = RangeDpsTracker.new()
	tr.record_hit(50, 1.0)
	tr.record_hit(100, 3.0)
	assert_eq(tr.total_damage, 150)
	assert_eq(tr.hit_count, 2)
	assert_eq(tr.max_hit, 100)
	assert_almost_eq(tr.get_rolling_dps(4.0), 30.0, 0.01, "(50+100)/5s = 30.0")
	# 时间推进到 6.5s 后，1.0s 的 50 伤害应滑出 5 秒窗口
	assert_almost_eq(tr.get_rolling_dps(6.5), 20.0, 0.01, "滑出后仅剩 100/5s = 20.0")
	assert_eq(tr.total_damage, 150, "总伤害不应随窗口滑出减少")
	tr.reset()
	assert_eq(tr.total_damage, 0)
	assert_eq(tr.hit_count, 0)
	assert_eq(tr.max_hit, 0)


func test_spawn_ring_strictly_outside_1280x720_viewport() -> void:
	var w1: WaveDef = WaveDef.new()
	w1.id = "ring_test"
	w1.duration_sec = 100.0
	w1.spawn_interval_sec = 0.05
	w1.max_alive = 500
	w1.spawns = [{"enemy_id": "enemy_wild_wolf", "weight": 1.0, "burst": 4}]
	var sp: WaveSpawner = WaveSpawner.new()
	sp.setup([w1], false)
	var rng: RngService = RngService.new(20261225)
	var player_pos: Vector2 = Vector2(320, -180)
	var checked: int = 0
	for _i: int in range(60):
		var reqs: Array[Dictionary] = sp.tick(0.2, 0, player_pos, SurvivorRules.SPAWN_RADIUS_MIN, SurvivorRules.SPAWN_RADIUS_MAX, rng)
		for r: Dictionary in reqs:
			var pos: Vector2 = r["pos"] as Vector2
			assert_true(SurvivorRules.is_outside_viewport_rect(pos, player_pos), "刷怪坐标 %s 不得落在 1280x720 视野矩形内" % str(pos))
			checked += 1
	assert_gte(checked, 100)


func test_lobby_and_all_battle_modes_smoke() -> void:
	var lobby_packed: PackedScene = load("res://scenes/lobby/survivor_lobby.tscn") as PackedScene
	assert_not_null(lobby_packed)
	var lobby: SurvivorLobby = lobby_packed.instantiate() as SurvivorLobby
	add_child_autofree(lobby)
	await get_tree().process_frame

	assert_eq(lobby._facilities.size(), 5)
	lobby._player.position = lobby._facilities[0].position
	lobby._update_nearest_facility()
	assert_true(lobby._interact_btn.visible)
	assert_true(lobby._interact_btn.text.contains("试炼之门"))
	lobby._interact_with(lobby._facilities[0])
	assert_true(lobby._mode_panel.visible)
	lobby._mode_panel.visible = false

	# 战斗场景四种模式冒烟
	var battle_packed: PackedScene = load("res://scenes/battle/survivor_battle.tscn") as PackedScene
	assert_not_null(battle_packed)
	var battle: SurvivorBattle = battle_packed.instantiate() as SurvivorBattle
	add_child_autofree(battle)
	await get_tree().process_frame

	battle.start_battle("ch_qingmao", "elite", "lunar_blade_gu")
	assert_eq(battle._mode, "elite")
	battle.start_battle("ch_qingmao", "endless", "frost_needle")
	assert_true(battle._session.spawner.is_endless)
	battle.start_battle("ch_qingmao", "range", "crimson_blood_moon")
	assert_not_null(battle._range_dummy_node)
	assert_eq(battle._session.apply_player_damage(99), 0, "靶场模式玩家不应受伤")
	battle._set_range_moving_mobs(true)
	assert_eq(int(battle._enemy_pool.get_stats()["active"]), 4, "木桩 + 3 只移动练习怪")
	battle._session.set_range_loadout("lunar_blade_gu", 4, 4)
	assert_eq(battle._session.progression.get_gu_rank("lunar_blade_gu"), 4)
	assert_eq(battle._session.progression.get_gu_rank("might_white_boar"), 4)
