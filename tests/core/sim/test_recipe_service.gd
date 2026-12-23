extends GutTest
## 阶段 6 测试：炼方已知限制、合炼成功与失败返还/全毁、材料扣除、容量校验与自由推演领悟。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func _find_seed(stream: String, prob: float, want_hit: bool) -> int:
	for s: int in range(1, 500):
		var rng: RngService = RngService.new(s)
		if rng.chance(stream, prob) == want_hit:
			return s
	return -1


func test_default_known_and_unknown_recipe_blocked() -> void:
	var ctx: SimContext = SimContext.new(_tables, RngService.new(10))
	var m: GuMaster = GuMaster.create_new("player", "测试", "talent_b", _tables, true)
	assert_true(ctx.is_recipe_known("rec_clear_powder"), "醒元散炼方应默认已知")
	assert_false(ctx.is_recipe_known("rec_flare_wasp"), "燎原蜂炼方应默认未知")

	GuLifecycleService.acquire_gu(m, "ember_spark", ctx, true)
	m.add_item("item_char_ore", 2)
	m.add_item("item_ember_nectar", 1)
	var essence_before: int = m.essence
	var res: Dictionary = RecipeService.craft(m, "rec_flare_wasp", ctx, false)
	assert_false(bool(res["ok"]), "未知炼方不能直接合炼")
	assert_eq(str(res["reason"]), "尚未掌握该炼方")
	assert_eq(m.essence, essence_before)
	assert_eq(m.get_item_count("item_char_ore"), 2)
	assert_eq(m.get_alive_gu_count(), 1)


func test_craft_success_item_and_gu_outputs_and_time_advance() -> void:
	var ok_seed: int = _find_seed("alchemy", 0.80, true)
	assert_gt(ok_seed, 0)
	var ctx: SimContext = SimContext.new(_tables, RngService.new(ok_seed))
	watch_signals(ctx)
	var m: GuMaster = GuMaster.create_new("player", "测试", "talent_b", _tables, true)
	m.add_item("item_wet_moss", 2)
	m.add_item("item_cold_dew", 1)
	m.add_item("item_sulfur_crumb", 1)
	var day_before: int = ctx.calendar.total_days

	var res: Dictionary = RecipeService.craft(m, "rec_clear_powder", ctx, true)
	assert_true(bool(res["ok"]))
	assert_true(bool(res["success"]))
	assert_eq(ctx.calendar.total_days, day_before + 2, "醒元散合炼应耗时 2 天")
	assert_eq(m.get_item_count("item_wet_moss"), 0)
	assert_eq(m.get_item_count("item_clear_essence_powder"), 2)
	assert_eq(m.get_dao_mark("moss"), 4)
	assert_signal_emitted_with_parameters(ctx, "recipe_attempted", ["rec_clear_powder", true])

	# 合炼产出蛊：消耗 ember_spark，产出 ember_flare_wasp（先解锁）
	var gu_seed: int = _find_seed("alchemy", 0.65, true)
	var ctx2: SimContext = SimContext.new(_tables, RngService.new(gu_seed))
	ctx2.learn_recipe("rec_flare_wasp")
	var m2: GuMaster = GuMaster.create_new("player", "测试", "talent_a", _tables, true)
	GuLifecycleService.acquire_gu(m2, "ember_spark", ctx2, true)
	m2.add_item("item_char_ore", 2)
	m2.add_item("item_ember_nectar", 1)
	var gu_res: Dictionary = RecipeService.craft(m2, "rec_flare_wasp", ctx2, false)
	assert_true(bool(gu_res["success"]))
	assert_eq((gu_res["produced_gu_uids"] as Array).size(), 1)
	assert_eq(m2.get_alive_gu_count(), 1)
	assert_eq(m2.gu_list[0].gu_id, "ember_flare_wasp")
	assert_eq(m2.get_dao_mark("ember"), 10)


func test_craft_failure_refund_partial_and_lose_all() -> void:
	# 1. refund_partial: rec_flare_wasp (char_ore x2 -> refund 1, nectar x1 -> refund 0, 主蛊损毁)
	var fail_seed_1: int = _find_seed("alchemy", 0.65, false)
	assert_gt(fail_seed_1, 0)
	var ctx1: SimContext = SimContext.new(_tables, RngService.new(fail_seed_1))
	ctx1.learn_recipe("rec_flare_wasp")
	var m1: GuMaster = GuMaster.create_new("player", "测试", "talent_a", _tables, true)
	GuLifecycleService.acquire_gu(m1, "ember_spark", ctx1, true)
	m1.add_item("item_char_ore", 2)
	m1.add_item("item_ember_nectar", 1)
	var r1: Dictionary = RecipeService.craft(m1, "rec_flare_wasp", ctx1, false)
	assert_true(bool(r1["attempted"]))
	assert_false(bool(r1["success"]))
	assert_eq(m1.get_alive_gu_count(), 0, "失败时主蛊应损毁")
	assert_eq(m1.get_item_count("item_char_ore"), 1, "refund_partial 应返还 50% 焦炭碎")
	assert_eq(m1.get_item_count("item_ember_nectar"), 0, "floor(1 * 0.5) = 0")

	# 2. lose_all: rec_furnace_core (所有蛊与材料尽毁)
	var fail_seed_2: int = _find_seed("alchemy", 0.45, false)
	assert_gt(fail_seed_2, 0)
	var ctx2: SimContext = SimContext.new(_tables, RngService.new(fail_seed_2))
	ctx2.learn_recipe("rec_furnace_core")
	var m2: GuMaster = GuMaster.create_new("player", "测试", "talent_a", _tables, true)
	m2.rank = 2
	m2.sync_base_stats(_tables)
	m2.set_essence(m2.get_max_essence(_tables), ctx2)
	GuLifecycleService.acquire_gu(m2, "ember_flare_wasp", ctx2, true)
	GuLifecycleService.acquire_gu(m2, "ember_scorch_scale", ctx2, true)
	m2.add_item("item_red_coal_heart", 2)
	var r2: Dictionary = RecipeService.craft(m2, "rec_furnace_core", ctx2, false)
	assert_true(bool(r2["attempted"]))
	assert_false(bool(r2["success"]))
	assert_eq(m2.get_alive_gu_count(), 0)
	assert_eq(m2.get_item_count("item_red_coal_heart"), 0)


func test_deduce_learns_unknown_recipe_without_destroying_inputs() -> void:
	var offered: Array[Dictionary] = [
		{"kind": "gu", "ref_id": "frost_needle", "count": 1},
		{"kind": "item", "ref_id": "item_rime_petal", "count": 2},
		{"kind": "item", "ref_id": "item_ice_marrow", "count": 1},
	]
	# talent_c comprehension=10 -> deduce rate = 0.40
	var hit_seed: int = _find_seed("alchemy", 0.40, true)
	var miss_seed: int = _find_seed("alchemy", 0.40, false)
	assert_true(hit_seed > 0 and miss_seed > 0)

	# 1. 命中且领悟成功
	var ctx_hit: SimContext = SimContext.new(_tables, RngService.new(hit_seed))
	watch_signals(ctx_hit)
	var m_hit: GuMaster = GuMaster.create_new("player", "测试", "talent_c", _tables, true)
	GuLifecycleService.acquire_gu(m_hit, "frost_needle", ctx_hit, false)
	m_hit.add_item("item_rime_petal", 2)
	m_hit.add_item("item_ice_marrow", 1)
	var d_hit: Dictionary = RecipeService.deduce(m_hit, offered, ctx_hit, false)
	assert_true(bool(d_hit["matched"]))
	assert_true(bool(d_hit["learned"]))
	assert_eq(str(d_hit["recipe_id"]), "rec_mirror_moth")
	assert_true(ctx_hit.is_recipe_known("rec_mirror_moth"))
	assert_eq(m_hit.get_item_count("item_rime_petal"), 2, "推演不应损毁投入物")
	assert_eq(m_hit.get_alive_gu_count(), 1)
	assert_signal_emitted_with_parameters(ctx_hit, "recipe_learned", ["rec_mirror_moth"])

	# 2. 命中但领悟失败（不泄密 recipe_id）
	var ctx_miss: SimContext = SimContext.new(_tables, RngService.new(miss_seed))
	var m_miss: GuMaster = GuMaster.create_new("player", "测试", "talent_c", _tables, true)
	GuLifecycleService.acquire_gu(m_miss, "frost_needle", ctx_miss, false)
	m_miss.add_item("item_rime_petal", 2)
	m_miss.add_item("item_ice_marrow", 1)
	var d_miss: Dictionary = RecipeService.deduce(m_miss, offered, ctx_miss, false)
	assert_true(bool(d_miss["matched"]))
	assert_false(bool(d_miss["learned"]))
	assert_eq(str(d_miss["recipe_id"]), "")
	assert_false(ctx_miss.is_recipe_known("rec_mirror_moth"))

	# 3. 序列化保留 known_recipes
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(ctx_hit.to_dict())) as Dictionary
	var rest_ctx: SimContext = SimContext.new(_tables, RngService.new(0))
	rest_ctx.from_dict(parsed)
	assert_true(rest_ctx.is_recipe_known("rec_mirror_moth"))

	# 4. 错误组合返回匹配度提示（在仍未知 rec_mirror_moth 的上下文中测试）
	var wrong: Array[Dictionary] = [{"kind": "item", "ref_id": "item_rime_petal", "count": 1}]
	m_miss.set_essence(m_miss.get_max_essence(_tables), ctx_miss)
	var d_wrong: Dictionary = RecipeService.deduce(m_miss, wrong, ctx_miss, false)
	assert_false(bool(d_wrong["matched"]))
	assert_eq(int(d_wrong["best_match_count"]), 1)

	# 5. 已学会的炼方不会再次被命中（分支炼方 rec_glaze_snail 共享 2 项，rec_vault_clam 共享 item_ice_marrow 1 项）
	var d_known: Dictionary = RecipeService.deduce(m_hit, offered, ctx_hit, false)
	assert_false(bool(d_known["matched"]))
	assert_eq(int(d_known["best_match_count"]), 2)
	ctx_hit.learn_recipe("rec_glaze_snail")
	m_hit.set_essence(m_hit.get_max_essence(_tables), ctx_hit)
	var d_after_snail: Dictionary = RecipeService.deduce(m_hit, offered, ctx_hit, false)
	assert_false(bool(d_after_snail["matched"]))
	assert_eq(int(d_after_snail["best_match_count"]), 1)
	ctx_hit.learn_recipe("rec_vault_clam")
	m_hit.set_essence(m_hit.get_max_essence(_tables), ctx_hit)
	var d_all_known: Dictionary = RecipeService.deduce(m_hit, offered, ctx_hit, false)
	assert_false(bool(d_all_known["matched"]))
	assert_eq(int(d_all_known["best_match_count"]), 0)
