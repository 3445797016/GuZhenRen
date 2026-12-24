extends GutTest
## 新增 6 只原创战术蛊、4 张炼方及内测专属沉睡六转奇蛊「春秋蝉」专项测试。

const NEW_GU_IDS: Array[String] = [
	"ember_kiln_moth",
	"moss_track_ant",
	"frost_glaze_snail",
	"ember_smolder_borer",
	"moss_pulse_leech",
	"frost_vault_clam",
]
const NEW_RECIPE_IDS: Array[String] = [
	"rec_glaze_snail",
	"rec_smolder_borer",
	"rec_pulse_leech",
	"rec_vault_clam",
]
const DORMANT_GU_ID: String = "chronicle_dormant_cicada"

var _tables: DataTables = null


func before_each() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok, "配置应正常加载: %s" % [res.errors])
	_tables = res.tables


func test_chronicle_path_and_six_new_gu_loaded_and_usable() -> void:
	var chron: PathDef = _tables.get_path("chronicle")
	assert_not_null(chron, "应加载中性新流派 chronicle（宙道）")
	assert_eq(chron.name, "宙道")
	assert_eq(chron.conflict_paths.size(), 0)

	var item_glaze: ItemDef = _tables.get_item("item_glaze_shard")
	assert_not_null(item_glaze, "应加载薄釉裂片")

	for gid: String in NEW_GU_IDS:
		var gdef: GuDef = _tables.get_gu(gid)
		assert_not_null(gdef, "新蛊应存在: %s" % gid)
		assert_false(gdef.is_special_dormant)
		assert_between(gdef.rank, 1, 3)

	# 逐只验证获取、炼化、喂食与实战催动。
	for gid: String in NEW_GU_IDS:
		var w: WorldState = WorldState.create_new(20261224, _tables, "测蛊", "talent_a", [], false)
		w.player.rank = 2
		w.player.sync_base_stats(_tables)
		w.player.set_essence(w.player.get_max_essence(_tables), w.ctx)
		w.player.set_hp(w.player.get_max_hp(_tables), w.ctx)
		var gdef: GuDef = _tables.get_gu(gid)
		var inst: GuInstance = GuLifecycleService.acquire_gu(w.player, gid, w.ctx, false)
		assert_not_null(inst, "应能获取 %s" % gid)
		var ref_res: Dictionary = GuLifecycleService.refine_gu(w.player, inst.uid, 100, w.ctx)
		assert_true(bool(ref_res["ok"]), "应能炼化 %s: %s" % [gid, str(ref_res.get("reason", ""))])
		assert_true(inst.is_refined(), "炼化后 %s 应完成" % gid)
		inst.satiety = 40
		w.player.add_item(gdef.food_item_id, 1)
		var feed_res: Dictionary = GuLifecycleService.feed_gu(w.player, inst.uid, gdef.food_item_id, w.ctx)
		assert_true(bool(feed_res["ok"]), "应能喂食 %s: %s" % [gid, str(feed_res.get("reason", ""))])

		var foe: GuMaster = GuMaster.create_new("foe", "靶人", "talent_c", _tables, false)
		foe.rank = 2
		foe.sync_base_stats(_tables)
		foe.set_hp(foe.get_max_hp(_tables), null)
		foe.set_essence(foe.get_max_essence(_tables), null)
		var session: CombatSession = CombatSession.new()
		session.start(w.player, foe, w.ctx, true, null, "spar")
		session.advance_to_player_or_end()
		w.player.set_essence(w.player.get_max_essence(_tables), w.ctx)
		var cast_res: Dictionary = session.execute_action(w.player.id, {"type": "use_gu", "gu_uid": inst.uid})
		assert_true(bool(cast_res["ok"]), "应能在战斗中催动 %s: %s" % [gid, str(cast_res.get("reason", ""))])


func test_four_new_recipes_craft_successfully() -> void:
	for rid: String in NEW_RECIPE_IDS:
		var rdef: RecipeDef = _tables.get_recipe(rid)
		assert_not_null(rdef, "新炼方应存在: %s" % rid)
		var crafted_ok: bool = false
		for seed_offset: int in range(25):
			var w: WorldState = WorldState.create_new(1000 + seed_offset, _tables, "炼师", "talent_a", [rid], false)
			w.player.rank = 2
			w.player.comprehension = 100
			w.player.sync_base_stats(_tables)
			w.player.set_essence(w.player.get_max_essence(_tables), w.ctx)
			w.player.add_dao_mark(rdef.primary_path, 120, w.ctx)
			for entry: RecipeDef.EntryDef in rdef.inputs:
				if entry.kind == "item":
					w.player.add_item(entry.ref_id, entry.count)
				elif entry.kind == "gu":
					for _i: int in range(entry.count):
						GuLifecycleService.acquire_gu(w.player, entry.ref_id, w.ctx, true)
			var res: Dictionary = RecipeService.craft(w.player, rid, w.ctx, false)
			assert_true(bool(res["ok"]), "炼方 %s 应可执行: %s" % [rid, str(res.get("reason", ""))])
			if bool(res["success"]):
				crafted_ok = true
				assert_gt((res["produced_gu_uids"] as Array).size(), 0, "炼方 %s 成功应产出新蛊" % rid)
				break
		assert_true(crafted_ok, "炼方 %s 应在合理种子内成功合炼" % rid)


func test_dormant_special_gu_beta_toggle_and_slot_isolation() -> void:
	var gdef: GuDef = _tables.get_gu(DORMANT_GU_ID)
	assert_not_null(gdef)
	assert_eq(gdef.name, "春秋蝉")
	assert_eq(gdef.rank, 6)
	assert_eq(gdef.path_id, "chronicle")
	assert_true(gdef.is_special_dormant)
	assert_true(gdef.special_food_text.contains("光阴长河河水"))

	# beta_mode=false：正常模式及 D135 试玩均不注入春秋蝉。
	var normal_w: WorldState = WorldState.create_new(20261223, _tables, "普通", "talent_c", [], false)
	assert_false(normal_w.beta_mode)
	assert_null(normal_w.player.get_dormant_special_gu())
	var normal_demo: WorldState = WorldState.create_demo_d135(20261223, _tables, [], false)
	assert_null(normal_demo.player.get_dormant_special_gu())

	# beta_mode=true：注入独立特殊槽，不占凡蛊容量、不污染主修流派。
	var beta_w: WorldState = WorldState.create_new(20261223, _tables, "内测", "talent_c", [], true)
	assert_true(beta_w.beta_mode)
	var dormant: GuInstance = beta_w.player.get_dormant_special_gu()
	assert_not_null(dormant)
	assert_eq(dormant.gu_id, DORMANT_GU_ID)
	assert_true(dormant.is_dormant_special)
	assert_eq(beta_w.player.get_alive_gu_count(), 0, "春秋蝉不得占用普通 4 格凡蛊槽位")
	assert_eq(beta_w.player.get_dominant_refined_path(_tables), "", "春秋蝉不得污染主修流派判定")
	assert_eq(ComboMatcher.get_eligible_gu(beta_w.player, _tables).size(), 0, "春秋蝉不得参与合击")
	assert_almost_eq(
		OffscreenCombat.calc_power_score(beta_w.player, _tables),
		OffscreenCombat.calc_power_score(normal_w.player, _tables),
		0.0001,
		"春秋蝉不得虚增屏幕外战力评分"
	)

	var beta_demo: WorldState = WorldState.create_demo_d135(20261223, _tables, [], true)
	assert_not_null(beta_demo.player.get_dormant_special_gu())
	assert_eq(beta_demo.player.get_alive_gu_count(), 2, "D135 试玩存活凡蛊计数应仍为 2")

	# 不可炼化、不可喂食、不可在战斗中主动催动。
	assert_false(bool(GuLifecycleService.refine_gu(beta_w.player, dormant.uid, 10, beta_w.ctx)["ok"]))
	beta_w.player.add_item("item_spirit_amber", 1)
	assert_false(bool(GuLifecycleService.feed_gu(beta_w.player, dormant.uid, "item_spirit_amber", beta_w.ctx)["ok"]))

	var foe: GuMaster = GuMaster.create_new("foe", "靶人", "talent_c", _tables, false)
	foe.sync_base_stats(_tables)
	foe.set_hp(foe.get_max_hp(_tables), null)
	beta_w.player.rank = 6
	beta_w.player.sync_base_stats(_tables)
	beta_w.player.set_essence(9999, beta_w.ctx)
	var session: CombatSession = CombatSession.new()
	session.start(beta_w.player, foe, beta_w.ctx, true, null, "spar")
	session.advance_to_player_or_end()
	var cast_res: Dictionary = session.execute_action(beta_w.player.id, {"type": "use_gu", "gu_uid": dormant.uid})
	assert_false(bool(cast_res["ok"]), "即使高转数高本元亦不可主动催动春秋蝉")
	assert_eq(str(cast_res["reason"]), "沉睡奇蛊不可主动催动")


func test_dormant_special_gu_never_starves_and_awakens_on_rebirth() -> void:
	var w: WorldState = WorldState.create_new(20261225, _tables, "内测", "talent_b", [], true)
	w.player.lifespan_days = 500
	var dormant: GuInstance = w.player.get_dormant_special_gu()
	assert_not_null(dormant)
	for _d: int in range(340):
		DayRunner.tick_day(w.player, w.ctx)
	assert_true(dormant.alive, "340 天空转后春秋蝉仍须存活")
	assert_eq(dormant.satiety, GuInstance.MAX_SATIETY, "春秋蝉饱食度不应衰减")
	assert_eq(dormant.starve_days, 0, "春秋蝉饥饿天数应恒为 0")

	var meta: MetaProgress = MetaProgress.new()
	var summary: Dictionary = RebirthService.settle_run(w, meta, "lifespan")
	assert_eq(str(summary["dormant_gu_name"]), "春秋蝉")
	assert_true(str(summary["dormant_awakening_line"]).contains("春秋蝉"), "轮回结算应触发春秋蝉苏醒演出文案")


func test_dormant_cicada_aura_instant_refines_below_rank_six() -> void:
	var gdef: GuDef = _tables.get_gu(DORMANT_GU_ID)
	assert_eq(gdef.dormant_refine_max_rank, 5, "六转春秋蝉威压应可震慑 1–5 转（六转以下）蛊虫")

	# beta_mode=true：一转玩家、0 真元，仍可 0 耗无反噬瞬炼一转与三转蛊。
	var w: WorldState = WorldState.create_new(20261230, _tables, "方源", "talent_c", [], true)
	w.player.set_essence(0, w.ctx)
	var hp_before: int = w.player.hp

	var r1_gu: GuInstance = GuLifecycleService.acquire_gu(w.player, "ember_spark", w.ctx, false)
	var res1: Dictionary = GuLifecycleService.refine_gu(w.player, r1_gu.uid, 0, w.ctx)
	assert_true(bool(res1["ok"]), "威压覆盖下 0 真元应可瞬炼一转蛊")
	assert_true(bool(res1["completed"]))
	assert_true(bool(res1["aura_refined"]))
	assert_eq(int(res1["spent"]), 0)
	assert_eq(int(res1["hp_lost"]), 0)
	assert_eq(w.player.hp, hp_before)
	assert_true(r1_gu.is_refined())

	var r3_gu: GuInstance = GuLifecycleService.acquire_gu(w.player, "crimson_blood_moon", w.ctx, false)
	var res3: Dictionary = GuLifecycleService.refine_gu(w.player, r3_gu.uid, 0, w.ctx)
	assert_true(bool(res3["ok"]), "威压覆盖下应可无视转差瞬炼三转血月残刃")
	assert_true(bool(res3["aura_refined"]))
	assert_eq(int(res3["spent"]), 0)
	assert_eq(int(res3["hp_lost"]), 0)
	assert_eq(w.player.hp, hp_before)
	assert_true(r3_gu.is_refined())
	assert_gt(w.player.get_dao_mark("crimson"), 0, "威压瞬炼后仍应正常获得道痕")

	# beta_mode=false：无春秋蝉时 0 真元且跨转应被拒绝。
	var normal_w: WorldState = WorldState.create_new(20261230, _tables, "普通", "talent_c", [], false)
	normal_w.player.set_essence(0, normal_w.ctx)
	var normal_r3: GuInstance = GuLifecycleService.acquire_gu(normal_w.player, "crimson_blood_moon", normal_w.ctx, false)
	assert_false(bool(GuLifecycleService.refine_gu(normal_w.player, normal_r3.uid, 0, normal_w.ctx)["ok"]))


func test_beta_mode_and_dormant_gu_json_roundtrip() -> void:
	var w_on: WorldState = WorldState.create_new(20261226, _tables, "内测", "talent_c", [], true)
	var parsed_on: Dictionary = JSON.parse_string(JSON.stringify(w_on.to_dict())) as Dictionary
	var loaded_on: WorldState = WorldState.from_dict(parsed_on, _tables)
	assert_true(loaded_on.beta_mode)
	var d_on: GuInstance = loaded_on.player.get_dormant_special_gu()
	assert_not_null(d_on)
	assert_true(d_on.is_dormant_special)

	var w_off: WorldState = WorldState.create_new(20261226, _tables, "普通", "talent_c", [], false)
	var parsed_off: Dictionary = JSON.parse_string(JSON.stringify(w_off.to_dict())) as Dictionary
	var loaded_off: WorldState = WorldState.from_dict(parsed_off, _tables)
	assert_false(loaded_off.beta_mode)
	assert_null(loaded_off.player.get_dormant_special_gu())

	# 旧存档缺失 beta_mode 字段时默认 false。
	var legacy: Dictionary = parsed_off.duplicate(true)
	legacy.erase("beta_mode")
	var loaded_legacy: WorldState = WorldState.from_dict(legacy, _tables)
	assert_false(loaded_legacy.beta_mode)
