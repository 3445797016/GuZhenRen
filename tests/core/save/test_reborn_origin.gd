extends GutTest
## 前世六转血道重生背景预设（OriginService + data/reborn_origin.json）专项测试。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func test_preset_loads_and_all_references_exist() -> void:
	var preset: Dictionary = OriginService.load_preset()
	assert_false(preset.is_empty(), "reborn_origin.json 应正常加载")
	assert_eq(int(preset.get("prev_life_rank", 0)), 6)
	assert_eq(str(preset.get("prev_life_path", "")), "crimson")
	assert_not_null(_tables.get_path("crimson"))

	for rid_v: Variant in preset.get("known_recipe_ids", []) as Array:
		assert_not_null(_tables.get_recipe(str(rid_v)), "预设蛊方应存在: %s" % str(rid_v))
	for lid_v: Variant in preset.get("discovered_locations", []) as Array:
		assert_not_null(_tables.get_location(str(lid_v)), "预设秘地应存在: %s" % str(lid_v))
	for nid_v: Variant in preset.get("known_npc_secret_ids", []) as Array:
		assert_not_null(_tables.get_npc(str(nid_v)), "预设 NPC 应存在: %s" % str(nid_v))
	for eid_v: Variant in preset.get("known_event_ids", []) as Array:
		assert_not_null(_tables.get_event(str(eid_v)), "预设主线事件应存在: %s" % str(eid_v))
	for gid_v: Variant in preset.get("prev_life_boss_gu_ids", []) as Array:
		assert_not_null(_tables.get_gu(str(gid_v)), "预设首领蛊应存在: %s" % str(gid_v))


func test_apply_to_run_populates_foreknowledge_without_evidence_or_power_creep() -> void:
	var meta: MetaProgress = MetaProgress.new()
	var w: WorldState = WorldState.create_new(20261228, _tables, "方源", "talent_c", [], true)
	var base_comp: int = w.player.comprehension
	var base_stones: int = w.player.spirit_stones
	var rng_snapshot: Dictionary = w.ctx.rng.to_dict()

	var res: Dictionary = OriginService.apply_to_run(meta, w)
	assert_true(bool(res["ok"]))
	assert_eq(meta.prev_life_rank, 6)
	assert_eq(meta.prev_life_path, "crimson")
	assert_eq(meta.best_rank, 6)
	assert_eq(meta.origin_title, "前世六转血道蛊仙（五百年记忆）")

	# 先知知识齐备：大量蛊方（含血道血月残刃）、秘地、NPC 底细、主线日程、记忆卡。
	assert_true(w.ctx.is_recipe_known("rec_blood_moon"), "应掌握血道血月残刃蛊方")
	assert_true(w.ctx.is_recipe_known("rec_four_brew"), "应掌握四味酿虫蛊方")
	assert_true(w.ctx.is_recipe_known("rec_heart_parting"), "应掌握离愁剧毒蛊方")
	assert_eq(meta.get_known_recipes().size(), 19)
	assert_true(w.is_location_discovered("fog_tomb"))
	assert_true(w.knows_npc_secret("npc_shao_duyan"))
	assert_true(w.knows_npc_secret("npc_cen_yanqiu"))
	assert_true(w.recorded_event_intel.has("evt_final_crisis"))
	assert_true(w.recorded_event_intel.has("evt_bandit_ambush"))
	assert_gte(meta.memory_cards.size(), 9)
	assert_eq(meta.knowledge_archive.size(), 5, "应包含情报/技术/理论/心性盲区五大典藏章节")
	assert_eq(w.player.comprehension, base_comp + 10)

	# 严守铁律：不造本世证物、不抬高初始转数/元石、不消耗 RNG。
	assert_true(w.run_evidence.is_empty(), "前世记忆不得伪造本世物证")
	assert_eq(w.player.rank, 1, "重生后空窍仍从一转起步")
	assert_eq(w.player.spirit_stones, base_stones, "重生后元石不虚增")
	assert_eq(w.ctx.rng.to_dict(), rng_snapshot, "注入先知不得扰动确定性 RNG")

	# 重复注入具备幂等性（记忆卡不重复堆叠，悟性不叠加）。
	var mem_cnt: int = meta.memory_cards.size()
	OriginService.apply_to_run(meta, w)
	assert_eq(meta.memory_cards.size(), mem_cnt)
	assert_eq(w.player.comprehension, base_comp + 10)


func test_meta_origin_json_roundtrip_and_legacy_default() -> void:
	var meta: MetaProgress = MetaProgress.new()
	var w: WorldState = WorldState.create_new(20261229, _tables, "测存", "talent_b", [], true)
	OriginService.apply_to_run(meta, w)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(meta.to_dict())) as Dictionary
	var loaded: MetaProgress = MetaProgress.from_dict(parsed)
	assert_eq(loaded.origin_title, "前世六转血道蛊仙（五百年记忆）")
	assert_eq(loaded.prev_life_rank, 6)
	assert_eq(loaded.prev_life_path, "crimson")
	assert_eq(loaded.get_known_recipes().size(), 19)
	assert_eq(loaded.knowledge_archive.size(), 5)

	# 旧存档无 origin 字段时安全默认为空/0。
	parsed.erase("origin_title")
	parsed.erase("origin_summary")
	parsed.erase("prev_life_rank")
	parsed.erase("prev_life_path")
	var legacy: MetaProgress = MetaProgress.from_dict(parsed)
	assert_eq(legacy.origin_title, "")
	assert_eq(legacy.prev_life_rank, 0)
	assert_eq(legacy.prev_life_path, "")
