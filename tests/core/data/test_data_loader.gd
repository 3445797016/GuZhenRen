extends GutTest
## 配置加载器、跨表校验器与 DataDB 类型化查询测试。

const VALID_DIR: String = "res://data"
const TEMP_DIR: String = "user://test_data_fixture"
const ALL_FILES: Array[String] = [
	"paths.json",
	"talents.json",
	"items.json",
	"gu.json",
	"combos.json",
	"recipes.json",
	"locations.json",
	"npcs.json",
	"events.json",
	"balance.json",
	"quests.json",
	"location_details.json",
]


func after_each() -> void:
	_remove_temp_dir()


func test_mvp_data_loads_cleanly_with_expected_counts() -> void:
	var loader: DataLoader = DataLoader.new()
	var result: DataLoader.LoadResult = loader.load_from_dir(VALID_DIR)
	assert_true(result.ok, "MVP 配置应无错误加载，实际错误: %s" % [result.errors])
	assert_eq(result.errors.size(), 0)

	var t: DataTables = result.tables
	assert_eq(t.get_all_paths().size(), 48, "应完整收录原著 48 大流派")
	assert_eq(t.get_path("charm").parent_path, "mind", "魅情道应为智道分支")
	assert_eq(t.get_path("void").parent_path, "edict", "虚道应为律道分支")
	assert_eq(t.get_path("restriction").parent_path, "edict", "禁道应为律道分支")
	assert_eq(t.get_gu("metal_sword_shadow").path_id, "sword", "寒锋剑影应归入剑道")
	assert_eq(t.get_gu("edict_sovereign_embryo").path_id, "human", "玄胎大道茧应归入人道")
	assert_eq(t.get_all_talents().size(), 4, "应有 4 档资质")
	assert_eq(t.get_all_items().size(), 27, "应有 27 种物品（含黄金蜂蜜酒、新流派食料、薄釉裂片与 3 件证物）")
	assert_eq(t.get_all_gu().size(), 78, "应有 78 种蛊（67 凡蛊 + 春秋蝉 + 10 高转图鉴蛊）")
	assert_eq(t.get_all_combos().size(), 12, "应有 12 个合击")
	assert_eq(t.get_all_recipes().size(), 23, "应有 23 个炼方")
	assert_eq(t.get_all_locations().size(), 9, "应有 9 个地点")
	assert_eq(t.get_all_npcs().size(), 8, "应有 8 名 NPC")
	assert_eq(t.get_all_events().size(), 18, "应有 18 个事件（含山脊听蝉）")

	var spark: GuDef = t.get_gu("ember_spark")
	assert_not_null(spark)
	assert_eq(spark.rank, 1, "JSON 整值数字应转换为 int")
	assert_eq(spark.path_id, "ember")
	assert_eq(spark.food_item_id, "item_sulfur_crumb")
	assert_eq(t.get_balance().starting_lifespan_days, 450, "绝地短命初始寿元应为 450 天")
	assert_eq(t.get_path("ember").conflict_paths, ["frost", "tide"])
	assert_true(t.get_path("light").conflict_paths.has("gloom"))
	for pdef: PathDef in t.get_all_paths():
		for cid: String in pdef.conflict_paths:
			var other: PathDef = t.get_path(cid)
			assert_not_null(other)
			assert_true(other.conflict_paths.has(pdef.id), "流派冲突须对称：%s <-> %s" % [pdef.id, cid])


func test_location_graph_is_symmetric_and_connected() -> void:
	var result: DataLoader.LoadResult = DataLoader.new().load_from_dir(VALID_DIR)
	assert_true(result.ok)
	var t: DataTables = result.tables
	var all_locs: Array[LocationDef] = t.get_all_locations()

	for loc: LocationDef in all_locs:
		for edge: LocationDef.EdgeDef in loc.neighbors:
			var other: LocationDef = t.get_location(edge.location_id)
			assert_not_null(other, "邻接地点应存在: %s -> %s" % [loc.id, edge.location_id])
			var found_reverse: bool = false
			for rev: LocationDef.EdgeDef in other.neighbors:
				if rev.location_id == loc.id:
					assert_eq(rev.days, edge.days, "双向边天数应一致: %s <-> %s" % [loc.id, other.id])
					found_reverse = true
					break
			assert_true(found_reverse, "地点图应为无向对称图，缺少 %s -> %s" % [other.id, loc.id])

	# BFS 检查全部 9 个节点均从古月山寨可达。
	var visited: Dictionary = {}
	var queue: Array[String] = [t.get_balance().starting_location_id]
	visited[queue[0]] = true
	while not queue.is_empty():
		var cur_id: String = queue.pop_front()
		var cur: LocationDef = t.get_location(cur_id)
		for edge: LocationDef.EdgeDef in cur.neighbors:
			if not visited.has(edge.location_id):
				visited[edge.location_id] = true
				queue.append(edge.location_id)
	assert_eq(visited.size(), all_locs.size(), "全部地点应从起始山寨可达")


func test_data_db_autoload_typed_queries() -> void:
	assert_true(DataDB.load_from_dir(VALID_DIR), "DataDB 应成功加载 MVP 数据")
	assert_true(DataDB.is_loaded())
	assert_not_null(DataDB.get_path_def("frost"))
	assert_not_null(DataDB.get_gu("frost_mirror_moth"))
	assert_not_null(DataDB.get_combo("combo_steam_rift"))
	assert_not_null(DataDB.get_recipe("rec_clear_powder"))
	assert_not_null(DataDB.get_location("fog_tomb"))
	assert_not_null(DataDB.get_npc("npc_shao_duyan"))
	assert_not_null(DataDB.get_event("evt_final_crisis"))
	assert_null(DataDB.get_gu("nonexistent_gu"), "不存在的 id 应返回 null")
	assert_null(DataDB.get_path_def("nonexistent_path"))


func test_missing_fields_and_invalid_int_float_collected() -> void:
	_copy_valid_data_to_temp()
	var gu_rows: Array = _read_json(TEMP_DIR + "/gu.json") as Array
	(gu_rows[0] as Dictionary).erase("name")
	(gu_rows[0] as Dictionary)["rank"] = 1.5
	(gu_rows[0] as Dictionary)["essence_cost"] = 8.0001
	_write_json(TEMP_DIR + "/gu.json", gu_rows)

	var bal: Dictionary = _read_json(TEMP_DIR + "/balance.json") as Dictionary
	bal.erase("starting_stones")
	_write_json(TEMP_DIR + "/balance.json", bal)

	var result: DataLoader.LoadResult = DataLoader.new().load_from_dir(TEMP_DIR)
	assert_false(result.ok)
	assert_true(_has_error_matching(result.errors, "[gu.json] ember_spark.name:"), "应报告 gu 缺少 name: %s" % [result.errors])
	assert_true(_has_error_matching(result.errors, "[gu.json] ember_spark.rank:"), "应拒绝小数 rank: %s" % [result.errors])
	assert_true(_has_error_matching(result.errors, "[gu.json] ember_spark.essence_cost:"), "应拒绝微小数 essence_cost: %s" % [result.errors])
	assert_true(_has_error_matching(result.errors, "[balance.json] balance.starting_stones:"), "应报告 balance 缺少字段: %s" % [result.errors])


func test_duplicate_ids_within_and_across_tables_and_bad_case() -> void:
	_copy_valid_data_to_temp()
	var gu_rows: Array = _read_json(TEMP_DIR + "/gu.json") as Array
	var dup_gu: Dictionary = (gu_rows[4] as Dictionary).duplicate(true) # frost_needle
	gu_rows.append(dup_gu)
	_write_json(TEMP_DIR + "/gu.json", gu_rows)

	var items_rows: Array = _read_json(TEMP_DIR + "/items.json") as Array
	var cross_dup: Dictionary = (items_rows[0] as Dictionary).duplicate(true)
	cross_dup["id"] = "ember_spark"
	items_rows.append(cross_dup)
	var bad_case: Dictionary = (items_rows[0] as Dictionary).duplicate(true)
	bad_case["id"] = "BadCamelId"
	items_rows.append(bad_case)
	_write_json(TEMP_DIR + "/items.json", items_rows)

	var result: DataLoader.LoadResult = DataLoader.new().load_from_dir(TEMP_DIR)
	assert_false(result.ok)
	assert_true(_has_error_matching(result.errors, "[gu.json] frost_needle.id:"), "应报告同表重复 id: %s" % [result.errors])
	assert_true(_has_error_matching(result.errors, "[gu.json] ember_spark.id:"), "应报告跨表重复 id（items.json 先加载，gu.json 检出冲突）: %s" % [result.errors])
	assert_true(_has_error_matching(result.errors, "[items.json] BadCamelId.id:"), "应报告非 snake_case id: %s" % [result.errors])


func test_multiple_broken_cross_references_collected_in_one_pass() -> void:
	_copy_valid_data_to_temp()
	var gu_rows: Array = _read_json(TEMP_DIR + "/gu.json") as Array
	(gu_rows[0] as Dictionary)["food_item_id"] = "missing_food"
	_write_json(TEMP_DIR + "/gu.json", gu_rows)

	var combos_rows: Array = _read_json(TEMP_DIR + "/combos.json") as Array
	((combos_rows[1] as Dictionary)["slots"][0] as Dictionary)["gu_id"] = "missing_gu"
	_write_json(TEMP_DIR + "/combos.json", combos_rows)

	var recipes_rows: Array = _read_json(TEMP_DIR + "/recipes.json") as Array
	((recipes_rows[0] as Dictionary)["outputs"][0] as Dictionary)["ref_id"] = "missing_output_gu"
	_write_json(TEMP_DIR + "/recipes.json", recipes_rows)

	var locs_rows: Array = _read_json(TEMP_DIR + "/locations.json") as Array
	((locs_rows[0] as Dictionary)["neighbors"][0] as Dictionary)["location_id"] = "missing_loc"
	_write_json(TEMP_DIR + "/locations.json", locs_rows)

	var events_rows: Array = _read_json(TEMP_DIR + "/events.json") as Array
	((events_rows[1] as Dictionary)["choices"][0] as Dictionary)["outcomes"]["start_combat_npc_id"] = "missing_npc"
	_write_json(TEMP_DIR + "/events.json", events_rows)

	var bal: Dictionary = _read_json(TEMP_DIR + "/balance.json") as Dictionary
	bal["starting_location_id"] = "missing_start"
	_write_json(TEMP_DIR + "/balance.json", bal)

	var result: DataLoader.LoadResult = DataLoader.new().load_from_dir(TEMP_DIR)
	assert_false(result.ok)
	assert_true(result.errors.size() >= 6, "应一次性收集全部跨表错误，实际仅 %d 条: %s" % [result.errors.size(), result.errors])
	assert_true(_has_error_matching(result.errors, "[gu.json] ember_spark.food_item_id:"))
	assert_true(_has_error_matching(result.errors, "[combos.json] combo_frost_lock.slots[0].gu_id:"))
	assert_true(_has_error_matching(result.errors, "[recipes.json] rec_flare_wasp.outputs[0].ref_id:"))
	assert_true(_has_error_matching(result.errors, "[locations.json] stone_reed_village.neighbors[0].location_id:"))
	assert_true(_has_error_matching(result.errors, "[events.json] evt_monthly_spar.choices[0].outcomes.start_combat_npc_id:"))
	assert_true(_has_error_matching(result.errors, "[balance.json] balance.starting_location_id:"))


func test_invalid_json_syntax_reported_without_crash() -> void:
	_copy_valid_data_to_temp()
	var f: FileAccess = FileAccess.open(TEMP_DIR + "/paths.json", FileAccess.WRITE)
	f.store_string("{ bad json")
	f.close()

	var result: DataLoader.LoadResult = DataLoader.new().load_from_dir(TEMP_DIR)
	assert_false(result.ok)
	assert_true(_has_error_matching(result.errors, "[paths.json] <json>"), "应报告 JSON 语法错误")


func test_quest_route_references_report_location_and_landmark_paths() -> void:
	_copy_valid_data_to_temp()
	_write_json(TEMP_DIR + "/quests.json", [
		{"id": "bad_loc", "target_location_id": "missing"},
		{"id": "bad_pin", "target_location_id": "stone_reed_village", "target_landmark_id": "waterfall"},
	])
	var result: DataLoader.LoadResult = DataLoader.new().load_from_dir(TEMP_DIR)
	assert_false(result.ok)
	assert_true(_has_error_matching(result.errors, "[quests.json] bad_loc.target_location_id"))
	assert_true(_has_error_matching(result.errors, "[quests.json] bad_pin.target_landmark_id"))


func _copy_valid_data_to_temp() -> void:
	_remove_temp_dir()
	DirAccess.make_dir_recursive_absolute(TEMP_DIR)
	for file_name: String in ALL_FILES:
		var src: FileAccess = FileAccess.open("%s/%s" % [VALID_DIR, file_name], FileAccess.READ)
		var dst: FileAccess = FileAccess.open("%s/%s" % [TEMP_DIR, file_name], FileAccess.WRITE)
		dst.store_string(src.get_as_text())
		src.close()
		dst.close()


func _remove_temp_dir() -> void:
	if not DirAccess.dir_exists_absolute(TEMP_DIR):
		return
	for file_name: String in ALL_FILES:
		var p: String = "%s/%s" % [TEMP_DIR, file_name]
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(TEMP_DIR)


func _read_json(path: String) -> Variant:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = f.get_as_text()
	f.close()
	return JSON.parse_string(text)


func _write_json(path: String, data: Variant) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func _has_error_matching(errors: Array[String], prefix: String) -> bool:
	for e: String in errors:
		if e.begins_with(prefix):
			return true
	return false
