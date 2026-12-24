extends GutTest
## 任务中心（世界任务 1-7、角色任务 14 条、活动任务 2 条）数据校验、流转与存档测试。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func test_all_quests_valid_and_references_exist() -> void:
	var quests: Array[Dictionary] = QuestService.load_quests(QuestService.DEFAULT_QUESTS_PATH, true)
	assert_eq(quests.size(), 29, "应包含 7 主线 + 20 角色/原著校准/世界观 + 2 活动模板，共 29 条任务")
	assert_eq(QuestService.get_quests_by_category("world").size(), 7)
	assert_eq(QuestService.get_quests_by_category("character").size(), 20)
	assert_eq(QuestService.get_quests_by_category("activity").size(), 2)

	var seen: Dictionary = {}
	for q: Dictionary in quests:
		var qid: String = str(q.get("id", ""))
		assert_false(qid.is_empty())
		assert_false(seen.has(qid), "任务 ID 不得重复: %s" % qid)
		seen[qid] = true
		var choices: Array = q.get("choices", []) as Array
		assert_gt(choices.size(), 0, "任务须至少有一个交互选项: %s" % qid)
		for ch_v: Variant in choices:
			var ch: Dictionary = ch_v as Dictionary
			var rw: Dictionary = ch.get("rewards", {}) as Dictionary
			for gid_v: Variant in rw.get("gu_ids", []) as Array:
				assert_not_null(_tables.get_gu(str(gid_v)), "任务奖励蛊应存在: %s -> %s" % [qid, str(gid_v)])
			for ik_v: Variant in (rw.get("items", {}) as Dictionary).keys():
				assert_not_null(_tables.get_item(str(ik_v)), "任务奖励物品应存在: %s -> %s" % [qid, str(ik_v)])
			for pk_v: Variant in (rw.get("dao_marks", {}) as Dictionary).keys():
				assert_not_null(_tables.get_path(str(pk_v)), "任务奖励道痕流派应存在: %s -> %s" % [qid, str(pk_v)])

	for q: Dictionary in quests:
		for pq_v: Variant in q.get("prereq_quests", []) as Array:
			assert_true(seen.has(str(pq_v)), "前置任务须存在: %s -> %s" % [str(q["id"]), str(pq_v)])


func test_main_story_chain_one_through_seven_and_character_branches() -> void:
	var w: WorldState = WorldState.create_new(20261231, _tables, "方源", "talent_c", [], true)
	assert_eq(QuestService.get_status(w, QuestService.get_quest("q_main_01_rebirth")), "available")
	assert_eq(QuestService.get_status(w, QuestService.get_quest("q_main_02_awakening")), "locked")

	assert_true(bool(QuestService.accept_quest(w, "q_main_01_rebirth")["ok"]))
	assert_eq(QuestService.get_status(w, QuestService.get_quest("q_main_01_rebirth")), "active")
	assert_true(bool(QuestService.resolve_choice(w, "q_main_01_rebirth", "accept_demon_heart")["ok"]))
	assert_eq(QuestService.get_status(w, QuestService.get_quest("q_main_01_rebirth")), "completed")
	assert_eq(QuestService.get_status(w, QuestService.get_quest("q_main_02_awakening")), "available")
	assert_eq(str(QuestService.get_tracked_summary(w)["id"]), "q_main_02_awakening", "完成后应自动追踪下一条主线")

	assert_true(bool(QuestService.resolve_choice(w, "q_main_02_awakening", "calm_c_talent")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_main_03_flower_wine", "loot_all")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_main_04_cicada_first", "cicada_suppress_win")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_main_05_moonblade_extort", "extort_classmates")["ok"]))
	# 经过主线1-5奖励，玩家已持有远超 60 元石，可豪掷赌石赢取净利 440。
	var stones_before_gamble: int = w.player.spirit_stones
	assert_gte(stones_before_gamble, 60)
	assert_true(bool(QuestService.resolve_choice(w, "q_main_06_caravan_gamble", "gamble_six_stones")["ok"]))
	assert_eq(w.player.spirit_stones, stones_before_gamble + 440)
	assert_true(w.has_flag("won_gamble_500"))
	assert_true(bool(QuestService.resolve_choice(w, "q_main_07_inheritance_kill", "strike_first_kill")["ok"]))
	assert_true(w.has_flag("killed_jia_jinsheng"))
	assert_true(w.has_flag("jia_fu_risk"))

	# 角色支线：古月方正 -> 漠家豪奴之死 -> 分尸送礼赔 30 元石。
	assert_true(bool(QuestService.resolve_choice(w, "q_char_fz_rupture", "slap_and_sell")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_mobei_duel", "win_spar_series")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_moyan_gaowan", "execute_gaowan")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_mochen_box", "send_box_negotiate")["ok"]))
	assert_true(w.has_flag("mochen_settled"))

	# 原著校准新增支线：兽皮图 -> 年中考核王大 -> 年末擂台 -> 家产任务黄金蜂蜜酒 -> 天元宝莲九叶 -> 三叉山犬王传承。
	assert_true(bool(QuestService.resolve_choice(w, "q_char_academy_rule", "counter_guard_incident")["ok"]))
	assert_true(w.has_flag("guard_case_won"))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_uncle_adoption", "refuse_with_rules")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_uncle_heritage_task", "harvest_honey_wine")["ok"]))
	assert_eq(w.player.get_item_count("item_golden_honey_wine"), 1)
	assert_true(w.has_flag("heritage_reclaimed"))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_wang_map", "seize_wang_map")["ok"]))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_midyear_wangda", "win_midyear_and_repel_wangda")["ok"]))
	assert_true(w.has_flag("wangda_repelled"))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_yearend_arena", "dominate_arena")["ok"]))
	assert_true(w.has_flag("yearend_done"))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_tianyuan_lotus", "nurture_nine_leaf_lotus")["ok"]))
	assert_true(w.has_flag("tianyuan_lotus_full"))
	assert_true(bool(QuestService.resolve_choice(w, "q_char_sancha_hound", "clear_hound_round")["ok"]))
	assert_true(w.has_flag("sancha_hound_cleared"))


func test_quest_state_json_roundtrip_and_legacy_default() -> void:
	var w: WorldState = WorldState.create_new(20261232, _tables, "测任", "talent_c", [], true)
	QuestService.accept_quest(w, "q_main_01_rebirth")
	QuestService.resolve_choice(w, "q_main_01_rebirth", "keep_low_profile")
	QuestService.set_tracked(w, "q_char_jiangya")
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict())) as Dictionary
	var loaded: WorldState = WorldState.from_dict(parsed, _tables)
	assert_eq(QuestService.get_status(loaded, QuestService.get_quest("q_main_01_rebirth")), "completed")
	assert_eq(str(QuestService.get_tracked_summary(loaded)["id"]), "q_char_jiangya")

	parsed.erase("quest_state")
	var legacy: WorldState = WorldState.from_dict(parsed, _tables)
	assert_eq(QuestService.get_status(legacy, QuestService.get_quest("q_main_01_rebirth")), "available")
