extends GutTest
## 阶段 7 测试：效用 AI 选择、关系变化、背叛触发阈值、屏幕外战斗与 60 天同种子世界确定性。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func test_utility_ai_and_betrayal_threshold() -> void:
	var w: WorldState = WorldState.create_new(100, _tables, "测试", "talent_c")
	var npc: NpcState = w.get_npc("npc_wen_zhilu")
	assert_not_null(npc)

	# 1. 蛊濒死饥饿时效用 AI 应优先选择 feed_gu
	npc.master.gu_list[0].satiety = 10
	var act: String = NpcUtilityAI.choose_daily_action(npc, w.player, w.ctx)
	assert_eq(act, "feed_gu", "蛊饥饿时 NPC 应优先喂蛊")

	# 2. 关系调整钳制与信号
	watch_signals(w.ctx)
	npc.adjust_relation("player", 200, 80, -50, w.ctx)
	var rel: Dictionary = npc.get_relation("player")
	assert_eq(int(rel["affinity"]), 100)
	assert_eq(int(rel["trust"]), 90)
	assert_eq(int(rel["grudge"]), 0)
	assert_signal_emitted(w.ctx, "npc_relation_changed")

	# 3. 高贪婪低忠诚且目标虚弱多金时必触发背叛
	npc.greed = 0.95
	npc.ambition = 0.90
	npc.loyalty = 0.10
	npc.caution = 0.10
	npc.allied_with_player = true
	w.player.spirit_stones = 200
	w.player.hp = 10
	var bv: Dictionary = NpcUtilityAI.evaluate_betrayal(npc, w.player, _tables)
	assert_true(bool(bv["should_betray"]), "背叛收益超过忠诚阈值时必须触发背叛")

	# 高忠诚低贪婪不应背叛
	var loyal: NpcState = w.get_npc("npc_ji_changfeng")
	loyal.greed = 0.10
	loyal.ambition = 0.10
	loyal.loyalty = 0.95
	loyal.caution = 0.90
	var bv2: Dictionary = NpcUtilityAI.evaluate_betrayal(loyal, w.player, _tables)
	assert_false(bool(bv2["should_betray"]))


func test_offscreen_combat_and_event_choices() -> void:
	var w: WorldState = WorldState.create_new(2026, _tables, "测试", "talent_c")
	var strong: NpcState = w.get_npc("npc_shao_duyan")
	var weak: NpcState = w.get_npc("npc_hang_achou")
	var res: Dictionary = OffscreenCombat.resolve(strong, weak, w.ctx)
	assert_gt(float(res["win_prob_a"]), 0.85, "三转强敌对一转弱者屏幕外胜率应显著更高")

	# 开山启灵礼已于 D1 排队，选灰烬虫
	assert_true(w.pending_events.has("evt_awakening"))
	var ev_res: Dictionary = EventService.apply_choice(w, "evt_awakening", "pick_ember")
	assert_true(bool(ev_res["ok"]))
	assert_eq(w.player.get_alive_gu_count(), 1)
	var mortal_gu: GuInstance = null
	for g: GuInstance in w.player.gu_list:
		if not g.is_dormant_special:
			mortal_gu = g
			break
	assert_not_null(mortal_gu)
	assert_eq(mortal_gu.gu_id, "ember_spark")
	assert_true(mortal_gu.is_refined())


func test_same_seed_60_days_world_simulation_is_completely_deterministic() -> void:
	var w1: WorldState = WorldState.create_new(777888, _tables, "旅人", "")
	var w2: WorldState = WorldState.create_new(777888, _tables, "旅人", "")
	EventService.apply_choice(w1, "evt_awakening", "pick_frost")
	EventService.apply_choice(w2, "evt_awakening", "pick_frost")

	DayRunner.advance_days(w1.player, 60, w1.ctx, false)
	DayRunner.advance_days(w2.player, 60, w2.ctx, false)

	assert_eq(w1.to_dict(), w2.to_dict(), "同一种子推进 60 天后世界全部状态必须完全一致")
	assert_eq(w1.ctx.calendar.total_days, 61)
