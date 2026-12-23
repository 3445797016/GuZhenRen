extends GutTest
## 阶段 8 测试：存读档往返一致、读档继续模拟确定性、轮回情报保留/世界重置、版本迁移与损坏文件防护。

const RUN_SAVE_PATH: String = "user://test_save_run.json"
const META_SAVE_PATH: String = "user://test_save_meta.json"

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func after_each() -> void:
	SaveManager.delete_run(RUN_SAVE_PATH)
	if FileAccess.file_exists(META_SAVE_PATH):
		DirAccess.remove_absolute(META_SAVE_PATH)


func test_save_load_roundtrip_and_post_load_determinism() -> void:
	var baseline: WorldState = WorldState.create_new(424242, _tables, "先知", "talent_b")
	EventService.apply_choice(baseline, "evt_awakening", "pick_ember")
	DayRunner.advance_days(baseline.player, 15, baseline.ctx, false)
	baseline.discover_location("fog_tomb")
	baseline.ctx.learn_recipe("rec_flare_wasp")

	var save_res: Dictionary = SaveManager.save_run(baseline, RUN_SAVE_PATH)
	assert_true(bool(save_res["ok"]))
	var load_res: Dictionary = SaveManager.load_run(_tables, RUN_SAVE_PATH)
	assert_true(bool(load_res["ok"]))
	var restored: WorldState = load_res["world"] as WorldState
	assert_eq(restored.to_dict(), baseline.to_dict(), "存读档往返后世界状态必须完全一致")

	# 读档后继续模拟 25 天，须与未存档一直跑下去完全一致。
	DayRunner.advance_days(baseline.player, 25, baseline.ctx, false)
	DayRunner.advance_days(restored.player, 25, restored.ctx, false)
	assert_eq(restored.to_dict(), baseline.to_dict(), "读档后继续推进 25 天结果必须与连续模拟一致")


func test_rebirth_keeps_intel_only_and_resets_world() -> void:
	var meta: MetaProgress = MetaProgress.new()
	var w1: WorldState = WorldState.create_new(999111, _tables, "重修", "talent_c")
	EventService.apply_choice(w1, "evt_awakening", "pick_ember")
	w1.ctx.learn_recipe("rec_mirror_moth")
	w1.discover_location("fog_tomb")
	w1.reveal_npc_secret("npc_wen_zhilu")
	w1.player.add_stones(150, w1.ctx)
	w1.player.rank = 2
	DayRunner.advance_days(w1.player, 35, w1.ctx, false)

	var summary: Dictionary = RebirthService.settle_run(w1, meta, "lifespan_exhausted")
	assert_eq(int(summary["rebirth_count"]), 1)
	assert_gt((summary["new_intel"] as Array).size(), 0)
	assert_true(bool(SaveManager.save_meta(meta, META_SAVE_PATH)["ok"]))

	var meta_loaded: MetaProgress = SaveManager.load_meta(META_SAVE_PATH)["meta"] as MetaProgress
	var w2: WorldState = RebirthService.start_next_life(w1.world_seed, meta_loaded, _tables, "重修", "talent_c")

	# 情报保留，世界重置，物质资源（灵石、境界、蛊）不保留。
	assert_eq(w2.world_seed, w1.world_seed)
	assert_eq(w2.ctx.calendar.total_days, 1)
	assert_eq(w2.player.rank, 1)
	assert_eq(w2.player.spirit_stones, _tables.get_balance().starting_stones)
	assert_eq(w2.player.get_alive_gu_count(), 0)
	assert_true(w2.ctx.is_recipe_known("rec_mirror_moth"), "轮回后应保留已知炼方")
	assert_true(w2.ctx.is_recipe_known("rec_flare_wasp"), "温执炉底细解锁的炼方也应保留")
	assert_true(w2.is_location_discovered("fog_tomb"), "轮回后应保留已发现秘地")
	assert_true(w2.knows_npc_secret("npc_wen_zhilu"), "轮回后应保留 NPC 底细")


func test_save_migration_v1_to_v2_and_corrupted_file_handling() -> void:
	var v1_meta: Dictionary = {
		"save_version": 1,
		"rebirth_count": 3,
		"known_recipes": ["rec_flare_wasp"],
		"discovered_locations": ["fog_tomb"],
		"npc_intel": {},
		"known_events": {},
	}
	var mig_meta: Dictionary = SaveManager.migrate_meta_data(v1_meta)
	assert_true(bool(mig_meta["ok"]))
	assert_eq(int(mig_meta["from_version"]), 1)
	assert_eq(int((mig_meta["data"] as Dictionary)["save_version"]), SaveManager.CURRENT_SAVE_VERSION)
	assert_true((mig_meta["data"] as Dictionary).has("endings_reached"))

	var v1_run: Dictionary = {
		"save_version": 1,
		"world_seed": "123",
		"ctx": {},
		"player": {},
	}
	var mig_run: Dictionary = SaveManager.migrate_run_data(v1_run)
	assert_true(bool(mig_run["ok"]))
	assert_true((mig_run["data"] as Dictionary).has("recorded_event_intel"))

	# 损坏文件不崩溃，返回 ok=false
	var f: FileAccess = FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
	f.store_string("{ corrupted!!!")
	f.close()
	var bad_load: Dictionary = SaveManager.load_run(_tables, RUN_SAVE_PATH)
	assert_false(bool(bad_load["ok"]), "损坏存档应返回 ok=false 且不得崩溃")
	assert_false(str(bad_load["error"]).is_empty())
