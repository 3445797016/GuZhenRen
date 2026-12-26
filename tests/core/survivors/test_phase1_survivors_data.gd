extends GutTest
## Phase 1 测试：GuDef 扩展字段、敌人/波次/章节加载校验、SaveManager v4 迁移与 SurvivorFlow 状态机。

const TEST_META_PATH: String = "user://test_phase1_meta_v4.json"
const TEST_BAD_DIR: String = "user://test_phase1_bad_survivor_data"

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok, "主数据表应正常加载：%s" % ", ".join(res.errors))
	_tables = res.tables


func after_each() -> void:
	if FileAccess.file_exists(TEST_META_PATH):
		DirAccess.remove_absolute(TEST_META_PATH)
	if DirAccess.dir_exists_absolute(TEST_BAD_DIR):
		for fn: String in ["enemies.json", "waves.json", "chapters.json"]:
			var fp: String = TEST_BAD_DIR.path_join(fn)
			if FileAccess.file_exists(fp):
				DirAccess.remove_absolute(fp)
		DirAccess.remove_absolute(TEST_BAD_DIR)


func test_curated_gu_roles_tags_tier_stats_and_fallbacks() -> void:
	var curated_ids: Array[String] = [
		"lunar_blade_gu",
		"frost_needle",
		"crimson_blood_moon",
		"ember_spark",
		"bone_spear_gu",
		"enslave_hound_tame",
		"earth_hoard_flower",
		"moss_clear_heat",
		"might_white_boar",
		"edict_brew_grub",
		"chronicle_dormant_cicada",
	]
	for gid: String in curated_ids:
		var g: GuDef = _tables.get_gu(gid)
		assert_not_null(g, "精配蛊 %s 应存在" % gid)
		assert_true(g.gu_role in ["main", "support", "passive", "special"], "%s gu_role 应合法" % gid)
		assert_gt(g.gallery_tags.size(), 0, "%s gallery_tags 不应为空" % gid)
		assert_eq(g.tier_stats.size(), 4, "%s 应配置 1~4 转参数" % gid)
		for r: int in range(1, 5):
			var st: Dictionary = g.get_tier_stat(r)
			assert_eq(int(st.get("rank", 0)), r)
			if g.gu_role == "main":
				assert_gt(int(st.get("damage", 0)), 0, "%s 主攻蛊伤害应 > 0" % gid)
				assert_gt(float(st.get("cooldown", 0.0)), 0.0, "%s 主攻蛊冷却应 > 0" % gid)
			elif g.gu_role == "support":
				assert_gt(float(st.get("cooldown", 0.0)), 0.0, "%s 辅助蛊冷却应 > 0" % gid)
				assert_gte(int(st.get("damage", 0)), 0)
			else:
				assert_gte(float(st.get("cooldown", 0.0)), 0.0)
				assert_gte(int(st.get("damage", 0)), 0)

	# 核对用户确认的关键命名与角色定位
	var moon: GuDef = _tables.get_gu("lunar_blade_gu")
	assert_eq(moon.name, "月光蛊", "lunar_blade_gu 显示名应为月光蛊")
	assert_eq(moon.gu_role, "main")
	assert_lt(int(moon.get_tier_stat(1)["damage"]), int(moon.get_tier_stat(4)["damage"]))
	assert_eq(_tables.get_gu("frost_needle").gu_role, "main")
	assert_eq(_tables.get_gu("crimson_blood_moon").gu_role, "main")
	assert_eq(_tables.get_gu("might_white_boar").gu_role, "passive")
	assert_eq(_tables.get_gu("chronicle_dormant_cicada").gu_role, "special")

	# 全表 78 只蛊（含未精配）都应能安全给出默认定位/标签/1~4转参数
	assert_eq(_tables.gu.size(), 78)
	var uncurated_checked: int = 0
	for k: Variant in _tables.gu.keys():
		var gdef: GuDef = _tables.gu[k] as GuDef
		assert_true(gdef.get_effective_role() in ["main", "support", "passive", "special"])
		assert_gt(gdef.get_effective_gallery_tags().size(), 0)
		var ts2: Dictionary = gdef.get_tier_stat(2)
		assert_eq(int(ts2.get("rank", 0)), 2)
		if gdef.tier_stats.is_empty():
			assert_gt(int(ts2.get("damage", 0)), 0, "%s 未精配默认回退伤害应 > 0" % gdef.id)
			assert_gt(float(ts2.get("cooldown", 0.0)), 0.0)
			uncurated_checked += 1
	assert_gt(uncurated_checked, 50, "应包含大量未精配蛊验证向后兼容默认回退")


func test_village_and_chapter_naming() -> void:
	var village: LocationDef = _tables.get_location("stone_reed_village")
	assert_not_null(village)
	assert_eq(village.name, "古月山寨")
	assert_true(village.description.contains("青茅山古月山寨"))


func test_survivor_data_loader_valid_and_broken_refs() -> void:
	var loader: SurvivorDataLoader = SurvivorDataLoader.new()
	var res: Dictionary = loader.load_from_dir("res://data", _tables)
	assert_true(bool(res["ok"]), "割草配置表应无错误：%s" % ", ".join(loader.errors))
	assert_eq(loader.enemies.size(), 8)
	assert_eq(loader.waves.size(), 15)
	assert_eq(loader.chapters.size(), 3)

	var sorted_ch: Array[ChapterDef] = loader.get_sorted_chapters()
	assert_eq(sorted_ch[0].id, "ch_qingmao")
	assert_eq(sorted_ch[0].name, "第1章·青茅山")
	assert_eq(sorted_ch[1].id, "ch_baigu")
	assert_eq(sorted_ch[1].name, "第2章·白骨山")
	assert_eq(sorted_ch[2].id, "ch_sanwang")
	assert_eq(sorted_ch[2].name, "第3章·三王山")
	assert_true(sorted_ch[2].description.contains("三叉山"))
	for ch: ChapterDef in sorted_ch:
		assert_true(ResourceLoader.exists(ch.bg_path) or FileAccess.file_exists(ch.bg_path), "章节背景图应存在：%s" % ch.bg_path)

	# 构造坏引用 fixture 验证跨表报错
	DirAccess.make_dir_recursive_absolute(TEST_BAD_DIR)
	_write_json_file(TEST_BAD_DIR.path_join("enemies.json"), [{"id": "e1", "name": "测试兽"}])
	_write_json_file(TEST_BAD_DIR.path_join("waves.json"), [{"id": "w1", "spawns": [{"enemy_id": "missing_enemy"}]}])
	_write_json_file(TEST_BAD_DIR.path_join("chapters.json"), [{
		"id": "c1",
		"unlock_chapter_id": "missing_ch",
		"normal_wave_ids": ["missing_wave"],
		"unlock_gu_on_clear": ["missing_gu"],
	}])
	var bad_loader: SurvivorDataLoader = SurvivorDataLoader.new()
	var bad_res: Dictionary = bad_loader.load_from_dir(TEST_BAD_DIR, _tables)
	assert_false(bool(bad_res["ok"]))
	assert_eq(bad_loader.errors.size(), 4, "应精准报告 4 处跨表坏引用")


func test_save_manager_v4_migration_and_meta_roundtrip() -> void:
	# v3 -> v4（局外）
	var v3_meta: Dictionary = {
		"save_version": 3,
		"rebirth_count": 2,
		"known_recipes": ["rec_flare_wasp"],
		"discovered_locations": ["fog_tomb"],
		"npc_intel": {},
		"known_events": {},
		"memory_cards": [{"id": "m1", "summary": "旧记忆"}],
		"last_talent_id": "talent_c",
	}
	var mig_v3: Dictionary = SaveManager.migrate_meta_data(v3_meta)
	assert_true(bool(mig_v3["ok"]))
	assert_eq(int(mig_v3["from_version"]), 3)
	var d3: Dictionary = mig_v3["data"] as Dictionary
	assert_eq(int(d3["save_version"]), 4)
	assert_eq(int(d3["meta_stones"]), 0)
	assert_eq(str(d3["default_main_gu_id"]), "lunar_blade_gu")
	assert_true((d3["unlocked_gu_ids"] as Array).has("lunar_blade_gu"))
	assert_true((d3["unlocked_gu_ids"] as Array).has("frost_needle"))
	assert_true((d3["settings"] as Dictionary).has("auto_aim"))

	# v1 -> v4 链式迁移（局外 + 局内）
	var v1_meta: Dictionary = {"save_version": 1, "rebirth_count": 1}
	var mig_v1_m: Dictionary = SaveManager.migrate_meta_data(v1_meta)
	assert_true(bool(mig_v1_m["ok"]))
	assert_eq(int((mig_v1_m["data"] as Dictionary)["save_version"]), 4)

	var v3_run: Dictionary = {"save_version": 3, "world_seed": "100", "ctx": {}, "player": {}}
	var mig_v3_r: Dictionary = SaveManager.migrate_run_data(v3_run)
	assert_true(bool(mig_v3_r["ok"]))
	assert_eq(int((mig_v3_r["data"] as Dictionary)["save_version"]), 4)
	assert_true((mig_v3_r["data"] as Dictionary).has("survivor_mode"))

	# MetaProgress v4 辅助方法与存读档往返
	var meta: MetaProgress = MetaProgress.new()
	assert_true(meta.is_gu_unlocked("lunar_blade_gu"))
	assert_true(meta.is_gu_unlocked("frost_needle"))
	assert_true(meta.is_gu_unlocked("crimson_blood_moon"))
	assert_true(meta.is_gu_unlocked("might_white_boar"))
	assert_false(meta.is_gu_unlocked("bone_spear_gu"))
	assert_false(meta.set_default_main_gu("bone_spear_gu"), "未解锁蛊不应设为默认主攻蛊")
	assert_true(meta.unlock_gu("bone_spear_gu"))
	assert_false(meta.unlock_gu("bone_spear_gu"), "重复解锁应幂等返回 false")
	assert_true(meta.set_default_main_gu("bone_spear_gu"))
	assert_eq(meta.add_meta_stones(120), 120)
	assert_eq(meta.add_meta_stones(-200), 0)
	meta.add_meta_stones(85)
	meta.record_chapter_clear("ch_qingmao", "normal")
	meta.record_chapter_clear("ch_qingmao", "endless", 195)
	meta.settings["auto_aim"] = false

	assert_true(bool(SaveManager.save_meta(meta, TEST_META_PATH)["ok"]))
	var loaded_res: Dictionary = SaveManager.load_meta(TEST_META_PATH)
	assert_true(bool(loaded_res["ok"]))
	var loaded: MetaProgress = loaded_res["meta"] as MetaProgress
	assert_true(loaded.is_gu_unlocked("bone_spear_gu"))
	assert_eq(loaded.default_main_gu_id, "bone_spear_gu")
	assert_eq(loaded.meta_stones, 85)
	assert_true(bool(loaded.get_chapter_progress("ch_qingmao")["normal_cleared"]))
	assert_eq(int(loaded.get_chapter_progress("ch_qingmao")["best_endless_sec"]), 195)
	assert_false(bool(loaded.settings["auto_aim"]))


func test_survivor_flow_state_machine() -> void:
	var flow: SurvivorFlow = SurvivorFlow.new()
	var events: Array[Array] = []
	flow.screen_changed.connect(func(old_s: int, new_s: int, payload: Dictionary) -> void:
		events.append([old_s, new_s, payload])
	)
	assert_eq(flow.current_screen, SurvivorFlow.Screen.TITLE)
	assert_false(flow.pause_battle(), "非战斗状态不允许暂停")
	assert_false(flow.resume_battle(), "非暂停状态不允许恢复")

	assert_true(flow.enter_lobby())
	assert_eq(flow.current_screen, SurvivorFlow.Screen.LOBBY)
	assert_true(flow.open_codex())
	assert_eq(flow.current_screen, SurvivorFlow.Screen.CODEX)
	assert_true(flow.open_mode_select("ch_baigu"))
	assert_eq(flow.active_chapter_id, "ch_baigu")
	assert_true(flow.start_run("normal", "ch_qingmao", "frost_needle"))
	assert_true(flow.is_in_battle())
	assert_eq(flow.selected_main_gu_id, "frost_needle")
	assert_true(flow.pause_battle())
	assert_eq(flow.current_screen, SurvivorFlow.Screen.PAUSE)
	assert_true(flow.resume_battle())
	assert_eq(flow.current_screen, SurvivorFlow.Screen.BATTLE_NORMAL)
	assert_true(flow.finish_battle({"kills": 42}))
	assert_eq(flow.current_screen, SurvivorFlow.Screen.RESULT)
	assert_eq(int(flow.last_payload["kills"]), 42)
	assert_true(flow.start_run("endless", "ch_sanwang", "lunar_blade_gu"))
	assert_eq(flow.current_screen, SurvivorFlow.Screen.BATTLE_ENDLESS)
	assert_true(flow.start_run("range"))
	assert_eq(flow.current_screen, SurvivorFlow.Screen.RANGE)
	assert_true(flow.enter_lobby())
	assert_gt(events.size(), 8)


func _write_json_file(path: String, data: Variant) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
