extends GutTest
## 阶段 ①+②+③ 专项验收测试：属性封顶、先手推进、非致死切磋、保底撞肩、终局校验、
## 合击严格槽位、供给改签对比、旅行在途、三层情报与 v2->v3 存档迁移。

const RUN_SAVE_PATH: String = "user://test_s123_run.json"

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok, "数据应无错加载: %s" % [res.errors])
	_tables = res.tables


func after_each() -> void:
	SaveManager.delete_run(RUN_SAVE_PATH)


func test_340_days_npc_caps_and_supply_survival() -> void:
	var w: WorldState = WorldState.create_new(1000, _tables, "观察者", "talent_c")
	EventService.apply_choice(w, "evt_awakening", "pick_ember")
	for _d: int in range(1, 340):
		DayRunner.tick_day(w.player, w.ctx)
		w.pending_events.clear()
	for nid: String in w.get_sorted_npc_ids():
		var m: GuMaster = w.get_npc(nid).master
		assert_lte(m.essence, m.get_max_essence(_tables), "%s 本元不得超过上限" % nid)
		assert_lte(m.hp, m.get_max_hp(_tables), "%s 气血不得超过上限" % nid)
	var boss: NpcState = w.get_npc(_tables.get_balance().victory_boss_npc_id)
	assert_not_null(boss)
	assert_gte(boss.master.get_alive_gu_count(), 2, "D340 在世首领应至少保有 2 只活蛊")


func test_enemy_initiative_spar_non_lethal_and_struggle_loop_exit() -> void:
	# 1. 种子 1004 D30 切磋应自动推进到玩家回合或结束
	var w: WorldState = WorldState.create_new(1004, _tables, "切磋", "talent_c")
	EventService.apply_choice(w, "evt_awakening", "pick_ember")
	DayRunner.advance_days(w.player, 29, w.ctx, false)
	w.pending_events.clear()
	EventService.check_daily_events(w)
	assert_true(w.pending_events.has("evt_monthly_spar"))
	var stones_before: int = w.player.spirit_stones
	var res: Dictionary = EventService.apply_choice(w, "evt_monthly_spar", "spar_yanqiu")
	assert_true(bool(res["started_combat"]))
	assert_eq(w.active_combat.get_current_actor_id(), w.player.id, "敌方先手后应自动推进到玩家回合")
	assert_eq(w.player.spirit_stones, stones_before, "胜负未定前不得预发奖金")
	# 逃跑不拿胜者奖
	w.active_combat = null
	EventService.resolve_combat(w, "fled")
	assert_eq(w.player.spirit_stones, stones_before)

	# 2. 非致死切磋：把杭阿丑置为 1 HP 后击败，他必须仍然存活
	var w2: WorldState = WorldState.create_new(2026, _tables, "试剑", "talent_a")
	EventService.apply_choice(w2, "evt_awakening", "pick_ember")
	var hang: NpcState = w2.get_npc("npc_hang_achou")
	hang.master.set_hp_capped(1, _tables, null)
	w2.pending_events = ["evt_monthly_spar"]
	EventService.apply_choice(w2, "evt_monthly_spar", "spar_achou")
	w2.active_combat.execute_action(w2.player.id, {"type": "struggle"})
	assert_true(w2.active_combat.is_finished())
	assert_eq(w2.active_combat.get_outcome(), "player_win")
	assert_true(hang.master.alive, "切磋胜利绝不得标死对手")
	assert_gte(hang.master.hp, 1)

	# 3. 双方仅持治疗蛊且禁逃，依靠撞肩动作可在有限回合内结束
	var ctx: SimContext = SimContext.new(_tables, RngService.new(99))
	var p: GuMaster = GuMaster.create_new("player", "甲", "talent_c", _tables, true)
	var e: GuMaster = GuMaster.create_new("enemy", "乙", "talent_c", _tables, false)
	GuLifecycleService.acquire_gu(p, "moss_dew_pill", ctx, true)
	GuLifecycleService.acquire_gu(e, "moss_dew_pill", ctx, true)
	var cs: CombatSession = CombatSession.new()
	cs.start(p, e, ctx, false, null, "lethal", "enemy", true)
	var guard: int = 0
	while not cs.is_finished() and guard < 80:
		guard += 1
		cs.execute_action("player", CombatAI.choose_action(cs.player_state, cs.enemy_state, _tables))
		cs.advance_to_player_or_end()
	assert_true(cs.is_finished(), "双方无攻击蛊时仍须因撞肩/突围机制正常结束")


func test_strict_endings_and_tomb_window() -> void:
	var w: WorldState = WorldState.create_new(300, _tables, "求生", "talent_c")
	w.discover_location("fog_tomb")
	# D300 雾散不得再触发（严格 270 <= day < 300）
	w.ctx.calendar.total_days = 300
	w.player.location_id = "fog_tomb"
	var fired: Array[String] = EventService.check_daily_events(w)
	assert_false(fired.has("evt_tomb_opening"), "D300 不得触发仅持续 30 天的雾散")

	# 满槽无法取枯荣籽
	w.ctx.calendar.total_days = 275
	for _i: int in range(4):
		GuLifecycleService.acquire_gu(w.player, "ember_spark", w.ctx, true)
	var tomb_ev: EventDef = _tables.get_event("evt_tomb_opening")
	var claim_ch: EventDef.ChoiceDef = tomb_ev.choices[0]
	assert_false(bool(EventService.can_select_choice(claim_ch, w)["ok"]), "满槽时不得选带走枯荣籽")

	# 仅知雾冢地点不得在 D340 远遁
	var final_ev: EventDef = _tables.get_event("evt_final_crisis")
	var esc_ch: EventDef.ChoiceDef = final_ev.choices[1]
	assert_false(bool(EventService.can_select_choice(esc_ch, w)["ok"]), "仅知雾冢地点不得直接远遁")

	# 未获试炼认可，即便三转击杀邵独眼也不得直接判破局执寨
	w.player.rank = 3
	w.set_flag("defeated_shao_duyan", true)
	assert_false(EventService.is_ending_eligible(w, "ending_village_rule"))
	w.set_flag("elder_approved", true)
	assert_true(EventService.is_ending_eligible(w, "ending_village_rule"))


func test_combo_three_veins_strict_frost_and_bridge_variant() -> void:
	var ctx: SimContext = SimContext.new(_tables, RngService.new(55))
	var m: GuMaster = GuMaster.create_new("player", "配招", "talent_a", _tables, true)
	m.rank = 2
	GuLifecycleService.acquire_gu(m, "ember_flare_wasp", ctx, true)
	GuLifecycleService.acquire_gu(m, "moss_vine_leech", ctx, true)
	GuLifecycleService.acquire_gu(m, "moss_dew_pill", ctx, true)

	assert_false(bool(ComboMatcher.get_combo_status(m, _tables.get_combo("combo_three_veins"), _tables)["available"]), "炉渊青生必须含二转霜蛊")
	assert_true(bool(ComboMatcher.get_combo_status(m, _tables.get_combo("combo_moss_ember_bridge"), _tables)["available"]), "苔封余焰应保留烬+苔+苔")


func test_d175_escort_vs_redirect_diverges_by_d205() -> void:
	# 左线：救药车（护车）
	var left: WorldState = WorldState.create_demo_d135(20261223, _tables)
	_prepare_d175_with_slip(left)
	assert_true(bool(EventService.apply_choice(left, "evt_bandit_ambush", "escort_cart")["ok"]))

	# 右线：改签调走空罐（截粮）
	var right: WorldState = WorldState.create_demo_d135(20261223, _tables)
	_prepare_d175_with_slip(right)
	var redir_res: Dictionary = EventService.apply_choice(right, "evt_bandit_ambush", "redirect_crates")
	assert_true(bool(redir_res["ok"]), "持有本世有效回签且已验路应可改签")

	for _d: int in range(30):
		DayRunner.tick_day(left.player, left.ctx)
		left.pending_events.clear()
		DayRunner.tick_day(right.player, right.ctx)
		right.pending_events.clear()

	var boss_id: String = _tables.get_balance().victory_boss_npc_id
	var left_boss: NpcState = left.get_npc(boss_id)
	var right_boss: NpcState = right.get_npc(boss_id)
	var left_has_cicada: bool = _has_alive_gu(left_boss.master, "ember_furnace_core")
	var right_has_cicada: bool = _has_alive_gu(right_boss.master, "ember_furnace_core")

	assert_true(left_has_cicada, "护车线 D205 邵独眼炉心蝉应仍存活")
	assert_false(left.supply_ledger.is_route_redirected(SupplyLedger.ROUTE_KILN_RETURN))
	assert_true(right.supply_ledger.is_route_redirected(SupplyLedger.ROUTE_KILN_RETURN))
	var right_village_coal: int = int((right.shop_stock["stone_reed_village"] as Dictionary).get("item_red_coal_heart", 0))
	assert_gt(right_village_coal, 0, "改签线青茅山古月山寨仓应实际收到截获的赤炭髓批次")
	assert_true(left_has_cicada != right_has_cicada or right.supply_ledger.count_shortages(boss_id, "item_red_coal_heart") > 0, "两条路线 D205 供给结果必须可追溯且不同")
	var diff_txt: String = right.build_boss_diff_banner(boss_id)
	assert_false(diff_txt.is_empty())


func test_memory_cannot_replace_evidence_and_combat_blocks_save_and_v2_migration() -> void:
	var w: WorldState = WorldState.create_demo_d135(888, _tables)
	# 1. 仅有前世记忆无法替代 ev_valid_return_slip
	w.reveal_npc_secret("npc_wen_zhilu")
	w.set_flag("verified_route_kiln_return", true)
	w.ctx.calendar.total_days = 175
	var amb: EventDef = _tables.get_event("evt_bandit_ambush")
	var redir_ch: EventDef.ChoiceDef = amb.choices[2]
	assert_false(bool(EventService.can_select_choice(redir_ch, w)["ok"]), "前世记忆不能替代本世有效木签")

	# 2. 战斗进行中禁存
	w.active_combat = CombatSession.new()
	var save_res: Dictionary = SaveManager.save_run(w, RUN_SAVE_PATH)
	assert_false(bool(save_res["ok"]), "战斗中必须禁止存档")
	w.active_combat = null

	# 3. 轮回保留出身资质、清空本世证物与承诺，但沉淀 memory_cards
	var meta: MetaProgress = MetaProgress.new()
	w.add_promise("npc_ji_changfeng", "人", 200, 20, "测试承诺")
	RebirthService.settle_run(w, meta, "lifespan_exhausted")
	assert_eq(meta.last_talent_id, "talent_c")
	assert_gt(meta.memory_cards.size(), 0)
	var next_w: WorldState = RebirthService.start_next_life(888, meta, _tables)
	assert_eq(next_w.player.talent_id, "talent_c", "同种子重开应保留出身资质")
	assert_true(next_w.run_evidence.is_empty(), "轮回后必须清空本世证物")
	assert_true(next_w.run_promises.is_empty(), "轮回后必须清空本世承诺")

	# 4. v2 -> v3 -> v4 迁移补齐新字段
	var v2_run: Dictionary = {"save_version": 2, "world_seed": "1", "ctx": {}, "player": {}}
	var mig: Dictionary = SaveManager.migrate_run_data(v2_run)
	assert_true(bool(mig["ok"]))
	assert_eq(int((mig["data"] as Dictionary)["save_version"]), SaveManager.CURRENT_SAVE_VERSION)
	assert_true((mig["data"] as Dictionary).has("supply_ledger"))
	assert_true((mig["data"] as Dictionary).has("run_evidence"))
	assert_true((mig["data"] as Dictionary).has("survivor_mode"))

	var v2_meta: Dictionary = {"save_version": 2, "rebirth_count": 1, "known_recipes": ["rec_flare_wasp"], "discovered_locations": ["fog_tomb"], "npc_intel": {}, "known_events": {}}
	var mig_m: Dictionary = SaveManager.migrate_meta_data(v2_meta)
	assert_true(bool(mig_m["ok"]))
	assert_eq(int((mig_m["data"] as Dictionary)["save_version"]), SaveManager.CURRENT_SAVE_VERSION)
	assert_true((mig_m["data"] as Dictionary).has("memory_cards"))
	assert_true((mig_m["data"] as Dictionary).has("unlocked_gu_ids"))
	assert_eq(str((mig_m["data"] as Dictionary)["default_main_gu_id"]), "lunar_blade_gu")


func test_hunger_forecast_and_transit_travel_timing() -> void:
	var w: WorldState = WorldState.create_new(50, _tables, "旅人", "talent_c")
	EventService.apply_choice(w, "evt_awakening", "pick_ember")
	var spark: GuInstance = null
	for g: GuInstance in w.player.gu_list:
		if not g.is_dormant_special:
			spark = g
			break
	assert_not_null(spark)
	var fc: Dictionary = GuLifecycleService.forecast_gu_hunger(spark, w.player, _tables)
	assert_eq(int(fc["days_to_starving"]), 14, "饱食 75 日耗 4，第 14 天降至 19 进入饥饿")
	assert_gt(int(fc["days_to_death"]), int(fc["days_to_starving"]))
	assert_gt(int(fc["extra_days_with_food"]), 0)

	# 验证旅行抵达时才更新目的地且 D135 Demo 具备完整取证路径
	var demo: WorldState = WorldState.create_demo_d135(50, _tables)
	assert_true(bool(WorldActions.ask_hang_testimony(demo)["ok"]))
	assert_true(demo.has_evidence("ev_hang_testimony"))
	assert_true(bool(WorldActions.travel(demo, "rime_creek")["ok"]))
	assert_eq(demo.player.location_id, "rime_creek")
	assert_true(bool(WorldActions.verify_kiln_slip(demo)["ok"]))
	assert_true(demo.has_evidence("ev_second_slip"))


func _prepare_d175_with_slip(w: WorldState) -> void:
	assert_true(bool(WorldActions.ask_hang_testimony(w)["ok"]))
	DayRunner.advance_days(w.player, 4, w.ctx, false) # -> D140
	assert_true(w.pending_events.has("evt_apothecary_theft"))
	assert_true(bool(EventService.apply_choice(w, "evt_apothecary_theft", "cover_hang")["ok"]))
	w.player.location_id = "quarry_market"
	while w.ctx.calendar.total_days < 175:
		DayRunner.tick_day(w.player, w.ctx)
		if w.ctx.calendar.total_days < 175:
			w.pending_events.clear()
	if not w.pending_events.has("evt_bandit_ambush"):
		EventService.check_daily_events(w)


func _has_alive_gu(m: GuMaster, gu_id: String) -> bool:
	for g: GuInstance in m.gu_list:
		if g.alive and g.gu_id == gu_id:
			return true
	return false
