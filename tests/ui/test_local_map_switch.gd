extends GutTest
## 总览舆图 ↔ 局部详图切换与数据完整性测试。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func test_all_nine_locations_have_valid_detail_maps_and_landmarks() -> void:
	var lmv: LocalMapView = LocalMapView.new()
	add_child_autofree(lmv)
	var details: Dictionary = lmv.load_details(true)
	var all_locs: Array[LocationDef] = _tables.get_all_locations()
	assert_eq(all_locs.size(), 9)
	for loc: LocationDef in all_locs:
		assert_true(details.has(loc.id), "缺少局部详图配置: %s" % loc.id)
		var cfg: Dictionary = details[loc.id] as Dictionary
		var bg_path: String = str(cfg.get("bg_path", ""))
		assert_true(ResourceLoader.exists(bg_path), "局部底图不存在: %s -> %s" % [loc.id, bg_path])
		var lms: Array = cfg.get("landmarks", []) as Array
		assert_gte(lms.size(), 4, "每个地点应至少有 4 个地标: %s" % loc.id)
		for lm_v: Variant in lms:
			var lm: Dictionary = lm_v as Dictionary
			assert_false(str(lm.get("name", "")).is_empty())
			var pos_arr: Array = lm.get("pos", []) as Array
			assert_eq(pos_arr.size(), 2)
			assert_between(float(pos_arr[0]), 0.0, 1.0)
			assert_between(float(pos_arr[1]), 0.0, 1.0)


func test_clicking_current_adjacent_and_far_nodes_opens_detail_and_returns() -> void:
	var w: WorldState = WorldState.create_new(20261224, _tables, "测图", "talent_c", [], true)
	for loc: LocationDef in _tables.get_all_locations():
		w.discover_location(loc.id)

	var map_view: NodeMapView = NodeMapView.new()
	map_view.size = Vector2(900, 520)
	add_child_autofree(map_view)
	map_view.refresh(w)
	assert_false(map_view.is_showing_detail())

	# 1. 当前地点（stone_reed_village）应可点击并打开详图
	var cur_btn: Button = map_view.get_node_button("stone_reed_village")
	assert_not_null(cur_btn)
	assert_false(cur_btn.disabled, "当前地点印记不得禁用，须支持点击查看详图")
	cur_btn.pressed.emit()
	assert_true(map_view.is_showing_detail())
	assert_eq(map_view.get_detail_location_id(), "stone_reed_village")
	assert_gte(map_view.get_local_map_view().get_landmark_count(), 4)

	# 返回总览
	map_view.close_local_map()
	assert_false(map_view.is_showing_detail())
	assert_true(cur_btn.visible)

	# 2. 相邻地点（rime_creek）应可点击并打开详图
	var adj_btn: Button = map_view.get_node_button("rime_creek")
	assert_false(adj_btn.disabled)
	adj_btn.pressed.emit()
	assert_true(map_view.is_showing_detail())
	assert_eq(map_view.get_detail_location_id(), "rime_creek")

	# 3. 远端地点（cinder_pit）应同样可点击预览详图
	map_view.close_local_map()
	var far_btn: Button = map_view.get_node_button("cinder_pit")
	assert_false(far_btn.disabled, "远端已发现地点亦应支持点击预览详图")
	far_btn.pressed.emit()
	assert_true(map_view.is_showing_detail())
	assert_eq(map_view.get_detail_location_id(), "cinder_pit")
	assert_true(map_view.get_local_map_view().select_landmark_by_id("magma_core"))
