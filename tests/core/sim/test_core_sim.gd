extends GutTest
## 阶段 3 核心模拟测试：日历推进、本元恢复、炼化/喂养/饿死边界、突破与序列化往返。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok, "测试需要合法的 MVP 配置")
	_tables = res.tables


func _make_ctx(seed_value: int = 12345) -> SimContext:
	return SimContext.new(_tables, RngService.new(seed_value))


func _make_player(talent_id: String = "talent_c") -> GuMaster:
	return GuMaster.create_new("player", "测试弟子", talent_id, _tables, true)


func test_calendar_rollover_and_tick_order() -> void:
	var ctx: SimContext = _make_ctx()
	var m: GuMaster = _make_player()
	var trace: Array[String] = []
	ctx.day_advanced.connect(func(_d: int, _mo: int, _y: int) -> void: trace.append("calendar"))
	ctx.modifier_tick_hook = func(_c: SimContext) -> void: trace.append("modifier")
	ctx.ai_tick_hook = func(_c: SimContext) -> void: trace.append("ai")
	ctx.event_tick_hook = func(_c: SimContext) -> void: trace.append("event")

	assert_eq(ctx.calendar.format_date(), "第1年1月1日")
	DayRunner.tick_day(m, ctx)
	assert_eq(trace, ["calendar", "modifier", "ai", "event"], "tick_day 调用顺序必须严格固定")
	assert_eq(m.lifespan_days, 449)

	# 再推进 29 天进入第 2 月 1 日，共 360 天进入第 2 年 1 月 1 日。
	DayRunner.advance_days(m, 29, ctx, false)
	assert_eq(ctx.calendar.get_year(), 1)
	assert_eq(ctx.calendar.get_month(), 2)
	assert_eq(ctx.calendar.get_day_of_month(), 1)
	DayRunner.advance_days(m, 330, ctx, false)
	assert_eq(ctx.calendar.get_year(), 2)
	assert_eq(ctx.calendar.get_month(), 1)
	assert_eq(ctx.calendar.get_day_of_month(), 1)


func test_essence_recovery_and_cultivate_bonus_and_debuff() -> void:
	var ctx: SimContext = _make_ctx()
	var m: GuMaster = _make_player("talent_c")
	watch_signals(ctx)
	# 一转初阶丙等（原著校准 27 步四成四）max_essence = 100 * 1.0 * 0.44 = 44
	assert_eq(m.get_max_essence(_tables), 44)
	assert_almost_eq(_tables.get_balance().rank_break_min_essence_ratio, 0.55, 0.0001, "原著校准破转门槛应为 55%")
	m.set_essence(0, ctx)
	# 平时恢复: floor(44 * 0.25 * 1.0) = 11
	DayRunner.tick_day(m, ctx)
	assert_eq(m.essence, 11)
	assert_signal_emitted(ctx, "essence_changed")

	# 闭关修炼恢复: floor(44 * (0.25 + 0.20) * 1.0) = 19
	var cult: Dictionary = CultivationService.cultivate_day(m, false, ctx)
	assert_true(bool(cult["ok"]))
	assert_eq(m.cultivation_progress, 10.0)
	DayRunner.tick_day(m, ctx)
	assert_eq(m.essence, 30)

	# 经脉震荡 Debuff (-30%): floor(44 * 0.25 * 0.70) = 7
	m.set_essence(0, ctx)
	m.apply_meridian_shock(2, -0.30, ctx)
	DayRunner.tick_day(m, ctx)
	assert_eq(m.essence, 7)
	assert_eq(m.buffs.get_buff("meridian_shock").remaining, 1)

	# 元石应急回元
	assert_true(m.convert_stone_to_essence(1, ctx))
	assert_eq(m.spirit_stones, 39)
	assert_eq(m.essence, 22)


func test_refine_success_insufficient_and_cross_rank_limits() -> void:
	var ctx: SimContext = _make_ctx()
	var m: GuMaster = _make_player("talent_c") # max_essence=44
	watch_signals(ctx)

	var spark: GuInstance = GuLifecycleService.acquire_gu(m, "ember_spark", ctx)
	assert_not_null(spark)
	assert_signal_emitted(ctx, "gu_acquired")

	# 真元不足
	m.set_essence(10, ctx)
	var fail_res: Dictionary = GuLifecycleService.refine_gu(m, spark.uid, 20, ctx)
	assert_false(bool(fail_res["ok"]))
	assert_eq(m.essence, 10, "失败不应扣除真元")

	# 分两次炼化成功（一转需求 40）
	m.set_essence(44, ctx)
	var step1: Dictionary = GuLifecycleService.refine_gu(m, spark.uid, 15, ctx)
	assert_true(bool(step1["ok"]))
	assert_false(bool(step1["completed"]))
	assert_almost_eq(spark.refine_progress, 0.375, 0.0001)
	var step2: Dictionary = GuLifecycleService.refine_gu(m, spark.uid, 40, ctx) # 只会消耗剩余 25
	assert_true(bool(step2["ok"]))
	assert_true(bool(step2["completed"]))
	assert_eq(int(step2["spent"]), 25, "应只扣除完成炼化所需的剩余真元")
	assert_eq(m.essence, 4)
	assert_eq(m.get_dao_mark("ember"), 8, "一转炼化应获得 8 点炎道道痕")
	assert_signal_emitted(ctx, "gu_refined")

	# 跨 1 转炼化：效率 0.50 且反噬掉血 6
	var wasp: GuInstance = GuLifecycleService.acquire_gu(m, "ember_flare_wasp", ctx)
	m.set_essence(44, ctx)
	var hp_before: int = m.hp
	var cross_res: Dictionary = GuLifecycleService.refine_gu(m, wasp.uid, 40, ctx)
	assert_true(bool(cross_res["ok"]))
	assert_almost_eq(wasp.refine_progress, 0.20, 0.0001) # 40 * 0.5 / 100
	assert_eq(m.hp, hp_before - 6, "跨一转炼化应承受 6 点反噬伤害")

	# 跨 2 转禁止炼化
	var core_gu: GuInstance = GuLifecycleService.acquire_gu(m, "ember_furnace_core", ctx)
	m.set_essence(50, ctx)
	var block_res: Dictionary = GuLifecycleService.refine_gu(m, core_gu.uid, 10, ctx)
	assert_false(bool(block_res["ok"]))
	assert_eq(str(block_res["reason"]), "转数相差悬殊")


func test_gu_feeding_and_starvation_death_boundary() -> void:
	var ctx: SimContext = _make_ctx()
	var m: GuMaster = _make_player()
	watch_signals(ctx)

	var spark: GuInstance = GuLifecycleService.acquire_gu(m, "ember_spark", ctx)
	# ember_spark: daily_hunger=4, max_starve=6, threshold=20
	spark.satiety = 24
	# 第 1 天: 24 -> 20 (进入饥饿，starve_days=1)
	DayRunner.tick_day(m, ctx)
	assert_eq(spark.satiety, 20)
	assert_eq(spark.starve_days, 1)
	assert_true(spark.alive)
	assert_signal_emitted(ctx, "gu_starving")

	# 替代食料 item_char_ore: floor(50 * 0.6) = 30 -> 50，清零 starve_days
	m.add_item("item_char_ore", 1)
	var alt_feed: Dictionary = GuLifecycleService.feed_gu(m, spark.uid, "item_char_ore", ctx)
	assert_true(bool(alt_feed["ok"]))
	assert_eq(spark.satiety, 50)
	assert_eq(spark.starve_days, 0)
	assert_signal_emitted(ctx, "gu_fed")

	# 不匹配食料拒绝
	m.add_item("item_cold_dew", 1)
	assert_false(bool(GuLifecycleService.feed_gu(m, spark.uid, "item_cold_dew", ctx)["ok"]))

	# 精确测试饥饿致死边界：饱食度 0 时每日 +2 天饥饿计数。
	spark.satiety = 0
	spark.starve_days = 0
	DayRunner.tick_day(m, ctx) # starve_days = 2 (alive)
	assert_true(spark.alive)
	assert_eq(spark.starve_days, 2)
	DayRunner.tick_day(m, ctx) # starve_days = 4 (alive)
	assert_true(spark.alive)
	assert_eq(spark.starve_days, 4)
	DayRunner.tick_day(m, ctx) # starve_days = 6 >= 6 (starved!)
	assert_false(spark.alive, "累计饥饿天数达到 6 必须饿死")
	assert_eq(m.get_item_count("item_gu_remnant"), 1, "饿死应留下 1 份死蛊残壳")
	assert_signal_emitted(ctx, "gu_starved")


func test_breakthrough_sub_stage_and_major_rank_success_and_failure() -> void:
	# 寻找确定性种子分别覆盖失败与成功。
	var fail_seed: int = -1
	var success_seed: int = -1
	for s: int in range(1, 200):
		var probe_rng: RngService = RngService.new(s)
		var hit: bool = probe_rng.chance("cultivation", 0.55)
		if hit and success_seed < 0:
			success_seed = s
		elif (not hit) and fail_seed < 0:
			fail_seed = s
		if fail_seed > 0 and success_seed > 0:
			break
	assert_true(fail_seed > 0 and success_seed > 0)

	# 1. 小境界晋升 + 大境界失败
	var ctx_fail: SimContext = _make_ctx(fail_seed)
	var m_fail: GuMaster = _make_player("talent_c")
	watch_signals(ctx_fail)
	m_fail.cultivation_progress = 30.0
	var sub_res: Dictionary = CultivationService.attempt_breakthrough(m_fail, "", 0, ctx_fail)
	assert_true(bool(sub_res["success"]))
	assert_eq(m_fail.sub_stage, 1)
	assert_signal_emitted(ctx_fail, "rank_up")

	m_fail.sub_stage = 3
	m_fail.cultivation_progress = 90.0
	m_fail.set_essence(m_fail.get_max_essence(_tables), ctx_fail)
	var hp_before: int = m_fail.hp
	var major_fail: Dictionary = CultivationService.attempt_breakthrough(m_fail, "", 0, ctx_fail)
	assert_true(bool(major_fail["attempted"]))
	assert_false(bool(major_fail["success"]))
	assert_eq(m_fail.rank, 1)
	assert_eq(m_fail.breakthrough_fail_count, 1)
	assert_almost_eq(m_fail.cultivation_progress, 67.5, 0.001) # 90 * 0.75
	assert_lt(m_fail.hp, hp_before)
	assert_eq(m_fail.buffs.get_buff("meridian_shock").remaining, 5)
	assert_signal_emitted(ctx_fail, "cultivation_failed")

	# 2. 大境界成功 + 主修流派平局取先炼化 + 辅材加成
	var ctx_ok: SimContext = _make_ctx(success_seed)
	var m_ok: GuMaster = _make_player("talent_c")
	var first_gu: GuInstance = GuLifecycleService.acquire_gu(m_ok, "frost_needle", ctx_ok, true)
	var second_gu: GuInstance = GuLifecycleService.acquire_gu(m_ok, "ember_spark", ctx_ok, true)
	assert_true(first_gu.refined_order < second_gu.refined_order)
	m_ok.sub_stage = 3
	m_ok.cultivation_progress = 90.0
	m_ok.set_essence(m_ok.get_max_essence(_tables), ctx_ok)
	m_ok.add_item("item_clear_essence_powder", 3)
	# 超过上限 2 份会被拒绝
	var bad_cat: Dictionary = CultivationService.attempt_breakthrough(m_ok, "item_clear_essence_powder", 3, ctx_ok)
	assert_false(bool(bad_cat["attempted"]))

	var life_before: int = m_ok.lifespan_days
	var major_ok: Dictionary = CultivationService.attempt_breakthrough(m_ok, "item_clear_essence_powder", 2, ctx_ok)
	assert_true(bool(major_ok["success"]))
	assert_eq(m_ok.rank, 2)
	assert_eq(m_ok.sub_stage, 0)
	assert_eq(m_ok.lifespan_days, life_before + 180, "升至二转应续命 180 天")
	assert_eq(m_ok.get_dao_mark("frost"), 30, "平局时应奖励最先炼化的冰雪道 2*15=30 点道纹")
	assert_eq(m_ok.get_item_count("item_clear_essence_powder"), 1)


func test_lifespan_item_usage_limit_and_death_on_lifespan_zero() -> void:
	var ctx: SimContext = _make_ctx()
	var m: GuMaster = _make_player()
	m.add_item("item_life_incense", 3)
	assert_true(bool(m.use_lifespan_item("item_life_incense", ctx)["ok"]))
	assert_true(bool(m.use_lifespan_item("item_life_incense", ctx)["ok"]))
	assert_false(bool(m.use_lifespan_item("item_life_incense", ctx)["ok"]), "续命线香单世限用 2 次")
	assert_eq(m.lifespan_days, 540)

	m.lifespan_days = 1
	var summary: Dictionary = DayRunner.tick_day(m, ctx)
	assert_true(bool(summary["died"]))
	assert_eq(str(summary["death_cause"]), "lifespan_exhausted")
	assert_false(m.alive)


func test_serialization_roundtrip_via_json_matches_exact_state() -> void:
	var ctx: SimContext = _make_ctx(2026)
	var m: GuMaster = _make_player("talent_b")
	GuLifecycleService.acquire_gu(m, "ember_spark", ctx, true)
	GuLifecycleService.acquire_gu(m, "frost_needle", ctx, false)
	m.add_item("item_sulfur_crumb", 4)
	m.add_dao_mark("ember", 12, ctx)
	m.cultivation_progress = 17.5
	DayRunner.advance_days(m, 3, ctx, false)

	var payload: Dictionary = {
		"ctx": ctx.to_dict(),
		"master": m.to_dict(),
	}
	var json_text: String = JSON.stringify(payload)
	var parsed: Dictionary = JSON.parse_string(json_text) as Dictionary

	var rest_ctx: SimContext = _make_ctx(0)
	rest_ctx.from_dict(parsed["ctx"] as Dictionary)
	var rest_m: GuMaster = GuMaster.from_dict(parsed["master"] as Dictionary)

	assert_eq(rest_m.to_dict(), m.to_dict(), "GuMaster 经 JSON 往返后应完全一致")
	assert_eq(rest_ctx.to_dict(), ctx.to_dict(), "SimContext 经 JSON 往返后应完全一致")

	# 往返后继续推进 10 天结果仍须一致。
	DayRunner.advance_days(m, 10, ctx, false)
	DayRunner.advance_days(rest_m, 10, rest_ctx, false)
	assert_eq(rest_m.to_dict(), m.to_dict(), "恢复后继续模拟 10 天结果应完全一致")


func test_game_state_bridges_signals_to_event_bus() -> void:
	watch_signals(EventBus)
	GameState.start_new_run(8888, "测试桥接")
	assert_true(GameState.is_run_active)
	GameState.player.add_stones(10, GameState.sim_context)
	assert_signal_emitted(EventBus, "spirit_stones_changed")
	GameState.reset_shell()
