extends GutTest
## Phase 2 测试：刷怪器与波次上限、分离斥力、索敌/击退、升级 3 选 1、4 只蛊 1~4 转参数、无敌帧与场景对象池。

var _tables: DataTables = null
var _sdata: SurvivorDataLoader = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok, "主数据表应正常加载")
	_tables = res.tables
	_sdata = SurvivorDataLoader.new()
	var sres: Dictionary = _sdata.load_from_dir("res://data", _tables)
	assert_true(bool(sres["ok"]), "割草数据表应正常加载")


func test_renamed_mvp_gu_names() -> void:
	assert_eq(_tables.get_gu("lunar_blade_gu").name, "月光蛊")
	assert_eq(_tables.get_gu("frost_needle").name, "霜针虫")
	assert_eq(_tables.get_gu("crimson_blood_moon").name, "血月蛊")
	assert_eq(_tables.get_gu("might_white_boar").name, "白豕蛊")


func test_wave_spawner_max_alive_guaranteed_and_endless_scaling() -> void:
	var w1: WaveDef = WaveDef.new()
	w1.id = "test_w1"
	w1.duration_sec = 5.0
	w1.spawn_interval_sec = 0.5
	w1.max_alive = 4
	w1.spawns = [{"enemy_id": "enemy_wild_wolf", "weight": 1.0, "burst": 2}]
	w1.guaranteed_enemy_ids = ["enemy_frost_wolf_elite"]
	w1.hp_scale = 1.0
	w1.speed_scale = 1.0

	var rng: RngService = RngService.new()
	rng.reseed(12345)
	var spawner: WaveSpawner = WaveSpawner.new()
	spawner.setup([w1], false)

	# 首次推进：应生成保底精英且总量不超过 max_alive=4，位置落在外环 [300, 400]
	var reqs: Array[Dictionary] = spawner.tick(0.6, 0, Vector2.ZERO, 300.0, 400.0, rng)
	assert_gt(reqs.size(), 0)
	assert_lte(reqs.size(), 4)
	var has_elite: bool = false
	for r: Dictionary in reqs:
		if bool(r["is_guaranteed"]) and str(r["enemy_id"]) == "enemy_frost_wolf_elite":
			has_elite = true
		var dist: float = (r["pos"] as Vector2).length()
		assert_gte(dist, 299.0)
		assert_lte(dist, 401.0)
	assert_true(has_elite, "波次开头应生成保底精英")

	# 场上已达上限时不再刷怪
	var blocked: Array[Dictionary] = spawner.tick(1.0, 4, Vector2.ZERO, 300.0, 400.0, rng)
	assert_eq(blocked.size(), 0, "达到 max_alive 上限后不得继续刷怪")

	# 非无尽模式波次耗尽后标记 all_waves_cleared
	spawner.tick(5.0, 4, Vector2.ZERO, 300.0, 400.0, rng)
	assert_true(spawner.all_waves_cleared)

	# 无尽模式循环后 hp_scale 与 speed_scale 应递增
	var endless_sp: WaveSpawner = WaveSpawner.new()
	endless_sp.setup([w1], true)
	endless_sp.tick(5.1, 4, Vector2.ZERO, 300.0, 400.0, rng)
	assert_false(endless_sp.all_waves_cleared)
	assert_eq(endless_sp.loop_count, 1)
	assert_eq(endless_sp.get_display_wave_number(), 2)
	var scaled_reqs: Array[Dictionary] = endless_sp.tick(0.6, 0, Vector2.ZERO, 300.0, 400.0, rng)
	assert_gt(scaled_reqs.size(), 0)
	assert_gt(float(scaled_reqs[0]["hp_scale"]), 1.2)
	assert_gt(float(scaled_reqs[0]["speed_scale"]), 1.0)


func test_separation_auto_aim_knockback_and_four_gu_scaling() -> void:
	# 完全重叠的两只敌人应获得相反方向的软性分离斥力
	var positions: Array[Vector2] = [Vector2(10, 10), Vector2(10, 10)]
	var radii: Array[float] = [14.0, 14.0]
	var push0: Vector2 = SurvivorCombatMath.compute_separation(0, positions[0], radii[0], positions, radii)
	assert_gt(push0.length(), 10.0)

	# 相距够远的敌人斥力为 0
	var far_pos: Array[Vector2] = [Vector2(0, 0), Vector2(200, 0)]
	assert_eq(SurvivorCombatMath.compute_separation(0, far_pos[0], 14.0, far_pos, radii), Vector2.ZERO)

	# 自动索敌选中射程内最近敌人；超出射程回退 fallback_dir
	var dir: Vector2 = SurvivorCombatMath.find_nearest_enemy_dir(Vector2.ZERO, [Vector2(0, 120), Vector2(-60, 0)], 200.0, Vector2.RIGHT)
	assert_almost_eq(dir.x, -1.0, 0.001)
	var fb: Vector2 = SurvivorCombatMath.find_nearest_enemy_dir(Vector2.ZERO, [Vector2(800, 0)], 200.0, Vector2.UP)
	assert_almost_eq(fb.y, -1.0, 0.001)

	# 抗击退缩放
	var kb_low: Vector2 = SurvivorCombatMath.compute_knockback(Vector2.RIGHT, 100.0, 0.0)
	var kb_hi: Vector2 = SurvivorCombatMath.compute_knockback(Vector2.RIGHT, 100.0, 0.5)
	assert_almost_eq(kb_low.x, 100.0, 0.01)
	assert_almost_eq(kb_hi.x, 50.0, 0.01)

	# 4 只蛊 1~4 转参数与白豕蛊被动加成
	var prog: SurvivorProgression = SurvivorProgression.new()
	prog.setup("lunar_blade_gu")
	var moon_r1: Dictionary = SurvivorCombatMath.compute_scaled_gu_stats(_tables.get_gu("lunar_blade_gu"), 1, prog.get_passive_bonuses())
	var moon_r4: Dictionary = SurvivorCombatMath.compute_scaled_gu_stats(_tables.get_gu("lunar_blade_gu"), 4, prog.get_passive_bonuses())
	assert_gt(int(moon_r4["damage"]), int(moon_r1["damage"]))
	assert_gt(int(moon_r4["projectiles"]), int(moon_r1["projectiles"]))
	assert_gt(int(moon_r4["pierce"]), int(moon_r1["pierce"]))

	var frost_r1: Dictionary = SurvivorCombatMath.compute_scaled_gu_stats(_tables.get_gu("frost_needle"), 1, {})
	assert_gt(float(frost_r1["slow_ratio"]), 0.25)

	var blood_r4: Dictionary = SurvivorCombatMath.compute_scaled_gu_stats(_tables.get_gu("crimson_blood_moon"), 4, {})
	assert_gt(float(blood_r4["lifesteal_ratio"]), 0.08)
	assert_gt(float(blood_r4["bleed_dps"]), 10.0)
	assert_gt(float(blood_r4["area_radius"]), 50.0)

	# 白豕蛊被动放大伤害、生命与击退
	prog.gu_ranks["might_white_boar"] = 4
	var bonus: Dictionary = prog.get_passive_bonuses()
	var moon_buffed: Dictionary = SurvivorCombatMath.compute_scaled_gu_stats(_tables.get_gu("lunar_blade_gu"), 1, bonus)
	assert_gt(int(moon_buffed["damage"]), int(moon_r1["damage"]))
	assert_eq(int(bonus["max_hp_bonus"]), 90)
	assert_almost_eq(float(bonus["knockback_mult"]), 1.4, 0.001)


func test_progression_level_up_choices_and_max_fallback() -> void:
	var rng: RngService = RngService.new()
	rng.reseed(777)
	var prog: SurvivorProgression = SurvivorProgression.new()
	prog.setup("lunar_blade_gu")
	var ups: int = prog.gain_xp(prog.xp_to_next)
	assert_eq(ups, 1)
	assert_eq(prog.level, 2)
	assert_eq(prog.pending_level_ups, 1)

	var choices: Array[Dictionary] = prog.roll_level_up_choices(_tables, rng, 3)
	assert_eq(choices.size(), 3)
	var seen_ids: Dictionary = {}
	for c: Dictionary in choices:
		var gid: String = str(c["gu_id"])
		assert_false(seen_ids.has(gid), "升级三选一不得重复同一只蛊")
		seen_ids[gid] = true

	var applied: Dictionary = prog.apply_choice(choices[0])
	assert_eq(prog.pending_level_ups, 0)
	assert_gte(prog.get_gu_rank(str(applied["gu_id"])), 1)

	# 全满 4 转后应给出回血/元石兜底选项
	for gid: String in SurvivorProgression.MVP_GU_POOL:
		prog.gu_ranks[gid] = 4
	var fallback: Array[Dictionary] = prog.roll_level_up_choices(_tables, rng, 3)
	assert_gte(fallback.size(), 2)
	assert_eq(str(fallback[0]["kind"]), "heal")
	assert_eq(str(fallback[1]["kind"]), "stones")


func test_session_iframes_passive_hp_and_meta_settlement() -> void:
	var ch: ChapterDef = _sdata.get_chapter("ch_qingmao")
	var waves: Array[WaveDef] = [_sdata.get_wave(ch.normal_wave_ids[0])]
	var session: SurvivorSession = SurvivorSession.new()
	session.setup("ch_qingmao", "normal", waves, "might_white_boar", true, true)
	assert_eq(session.progression.get_equipped_main_gu_ids()[0], "lunar_blade_gu", "传入被动蛊作开局主攻时应安全回退月光蛊")

	# 无敌帧测试
	var d1: int = session.apply_player_damage(15)
	assert_eq(d1, 15)
	assert_eq(session.hp, 85)
	var d2: int = session.apply_player_damage(15)
	assert_eq(d2, 0, "无敌帧期间重复受击应被忽略")
	session.tick_player_timers(SurvivorSession.INVULN_DURATION + 0.05)
	var d3: int = session.apply_player_damage(10)
	assert_eq(d3, 10)
	assert_eq(session.hp, 75)

	# 选择白豕蛊 1 转同步提高最大气血
	session.apply_level_up_choice({"kind": "gu_acquire", "gu_id": "might_white_boar", "to_rank": 1})
	assert_eq(session.max_hp, 115)
	assert_eq(session.hp, 90)

	# 结算写入 MetaProgress
	session.record_kill(5)
	var meta: MetaProgress = MetaProgress.new()
	var sum: Dictionary = session.settle_to_meta(meta, true, 80)
	assert_true(bool(sum["victory"]))
	assert_eq(int(sum["stones_earned"]), 85)
	assert_eq(meta.meta_stones, 85)
	assert_true(bool(meta.get_chapter_progress("ch_qingmao")["normal_cleared"]))


func test_survivor_battle_scene_loads_pools_and_restarts_cleanly() -> void:
	var packed: PackedScene = load("res://scenes/battle/survivor_battle.tscn") as PackedScene
	assert_not_null(packed)
	var scene: SurvivorBattle = packed.instantiate() as SurvivorBattle
	assert_not_null(scene)
	add_child_autofree(scene)
	await get_tree().process_frame

	assert_eq(int(scene._enemy_pool.get_stats()["active"]), 5, "开局首帧应刷出 5 只狼/山猪成群扑入")
	assert_gt(int(scene._enemy_pool.get_stats()["idle"]), 0)
	assert_gt(int(scene._proj_pool.get_stats()["idle"]), 0)
	assert_gt(int(scene._orb_pool.get_stats()["idle"]), 0)
	assert_gt(int(scene._text_pool.get_stats()["idle"]), 0)

	# 手动推进一次生成与重开，确认对象池回收无残留
	scene._spawn_enemies(0.6)
	assert_gt(int(scene._enemy_pool.get_stats()["active"]), 0)
	scene.start_battle("ch_qingmao", "normal", "frost_needle")
	assert_eq(int(scene._enemy_pool.get_stats()["active"]), 0)
	assert_eq(scene._session.progression.get_equipped_main_gu_ids()[0], "frost_needle")
