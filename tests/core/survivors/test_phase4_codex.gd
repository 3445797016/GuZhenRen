extends GutTest
## Phase 4 测试：三维组合筛选、78 只蛊全量兼容、流派/标签计数、装配校验与图鉴面板挂载冒烟。

const TEST_META_PATH: String = "user://test_phase4_codex_meta.json"

var _tables: DataTables = null
var _sdata: SurvivorDataLoader = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables
	_sdata = SurvivorDataLoader.new()
	var sres: Dictionary = _sdata.load_from_dir("res://data", _tables)
	assert_true(bool(sres["ok"]))


func after_each() -> void:
	if FileAccess.file_exists(TEST_META_PATH):
		DirAccess.remove_absolute(TEST_META_PATH)


func test_all_78_gu_safe_for_codex_and_preview() -> void:
	assert_eq(_tables.gu.size(), 78)
	var meta: MetaProgress = MetaProgress.new()
	var all_list: Array[GuDef] = GuCodexFilter.filter_gu(_tables, meta)
	assert_eq(all_list.size(), 78)

	# 验证精配蛊排在列表前面
	assert_false(all_list[0].tier_stats.is_empty(), "精配蛊应优先展示")
	var archetypes: Dictionary = {}
	for g: GuDef in all_list:
		assert_true(g.get_effective_role() in ["main", "support", "passive", "special"])
		assert_gt(g.get_effective_gallery_tags().size(), 0)
		var arch: String = GuCodexFilter.get_preview_archetype(g)
		assert_true(arch in ["projectile", "summon", "shield", "heal", "passive", "special"])
		archetypes[arch] = true
		for r: int in range(1, 5):
			var st: Dictionary = g.get_tier_stat(r)
			assert_eq(int(st.get("rank", 0)), r)
	assert_true(archetypes.has("projectile"))
	assert_true(archetypes.has("summon"))
	assert_true(archetypes.has("shield"))
	assert_true(archetypes.has("heal"))
	assert_true(archetypes.has("passive"))
	assert_true(archetypes.has("special"))


func test_three_dimensional_filter_counts_and_empty_reset() -> void:
	var meta: MetaProgress = MetaProgress.new()
	var path_counts: Array[Dictionary] = GuCodexFilter.collect_path_counts(_tables)
	assert_eq(path_counts.size(), 21, "应只包含实际有蛊虫的 21 个流派")
	var sum_p: int = 0
	for pd: Dictionary in path_counts:
		assert_gt(int(pd["count"]), 0)
		sum_p += int(pd["count"])
	assert_eq(sum_p, 78, "流派计数总和应等于 78 只蛊")

	var tag_counts: Array[Dictionary] = GuCodexFilter.collect_tag_counts(_tables)
	assert_gte(tag_counts.size(), 10)

	# 三维叠加交集：主攻 + 穿透 + 月道 → 月光蛊
	var hit: Array[GuDef] = GuCodexFilter.filter_gu(_tables, meta, "main", "穿透", "lunar")
	assert_eq(hit.size(), 1)
	assert_eq(hit[0].id, "lunar_blade_gu")

	# 召唤筛选 → 驭犬蛊
	var summons: Array[GuDef] = GuCodexFilter.filter_gu(_tables, meta, "all", "召唤", "all")
	assert_eq(summons.size(), 1)
	assert_eq(summons[0].id, "enslave_hound_tame")

	# 不可能的组合 → 空结果
	var empty: Array[GuDef] = GuCodexFilter.filter_gu(_tables, meta, "special", "穿透", "ember")
	assert_eq(empty.size(), 0)

	# 关键词搜索
	var kw: Array[GuDef] = GuCodexFilter.filter_gu(_tables, meta, "all", "all", "all", "春秋")
	assert_eq(kw.size(), 1)
	assert_eq(kw[0].id, "chronicle_dormant_cicada")


func test_equip_validation_and_persistence() -> void:
	var meta: MetaProgress = MetaProgress.new()
	var chapters: Array[ChapterDef] = _sdata.get_sorted_chapters()
	var frost: GuDef = _tables.get_gu("frost_needle")
	var boar: GuDef = _tables.get_gu("might_white_boar")
	var bone: GuDef = _tables.get_gu("bone_spear_gu")
	var cicada: GuDef = _tables.get_gu("chronicle_dormant_cicada")

	assert_true(GuCodexFilter.can_equip_as_main(frost, meta))
	assert_false(GuCodexFilter.can_equip_as_main(boar, meta), "被动蛊不可设为主攻")
	assert_false(GuCodexFilter.can_equip_as_main(bone, meta), "未解锁蛊不可设为主攻")
	assert_false(GuCodexFilter.can_equip_as_main(cicada, meta), "特殊彩蛋蛊不可设为主攻")
	assert_true(GuCodexFilter.get_unlock_text(bone, meta, chapters).contains("白骨山"))

	assert_true(meta.set_default_main_gu("frost_needle"))
	assert_true(bool(SaveManager.save_meta(meta, TEST_META_PATH)["ok"]))
	var loaded: MetaProgress = SaveManager.load_meta(TEST_META_PATH)["meta"] as MetaProgress
	assert_eq(loaded.default_main_gu_id, "frost_needle")


func test_codex_panel_and_lobby_integration_smoke() -> void:
	var lobby_packed: PackedScene = load("res://scenes/lobby/survivor_lobby.tscn") as PackedScene
	var lobby: SurvivorLobby = lobby_packed.instantiate() as SurvivorLobby
	add_child_autofree(lobby)
	await get_tree().process_frame

	assert_not_null(lobby._codex_panel)
	lobby._interact_with(lobby._facilities[1]) # codex stele
	assert_true(lobby._codex_panel.visible)
	assert_eq(lobby._codex_panel._list_box.get_child_count(), 78)

	# 切到空筛选再重置
	lobby._codex_panel._role_filter = "special"
	lobby._codex_panel._tag_filter = "穿透"
	lobby._codex_panel._refresh_list()
	assert_eq(lobby._codex_panel._list_box.get_child_count(), 1, "空状态应展示 1 行提示文案")
	lobby._codex_panel.reset_filters()
	assert_eq(lobby._codex_panel._list_box.get_child_count(), 78)

	# 验证 1~4 转预览切换无报错
	var detail: GuCodexDetail = lobby._codex_panel._detail
	for r: int in range(1, 5):
		detail._select_rank(r)
	assert_eq(detail._selected_rank, 4)

	# 测试前往靶场信号转发
	lobby._codex_panel._detail.range_test_requested.emit("frost_needle")
	await get_tree().process_frame
