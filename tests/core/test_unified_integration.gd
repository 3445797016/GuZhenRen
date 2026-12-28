extends GutTest
## 统一大融合核心逻辑与场景测试：覆盖 VillageBridge、VillageStory、VillageExpedition、春秋蝉轮回与 0 孤儿节点。


func test_village_bridge_gu_sync_and_battle_rewards() -> void:
	var walk: VillageWalk = VillageWalk.new()
	var meta: MetaProgress = MetaProgress.new()
	meta.unlocked_gu_ids.clear()
	meta.unlock_gu("lunar_blade_gu")

	# 持有并装配三转血月蛊时，自动同步解锁并优先出战 crimson_blood_moon。
	walk.practice.rank = 3
	walk.practice.bag["bleed_01"] = {"raw": 0, "bound": 1, "food": 10}
	walk.practice.slots[0] = "bleed_01"
	var chosen: String = VillageBridge.sync_practice_to_meta(walk.practice, meta)
	assert_eq(chosen, "crimson_blood_moon")
	assert_true(meta.is_gu_unlocked("crimson_blood_moon"))
	assert_eq(meta.default_main_gu_id, "crimson_blood_moon")

	# 兽潮凯旋奖励双向回流至山寨元石与实战胜绩。
	var bridge: VillageBridge = VillageBridge.new()
	var before_stones: int = walk.stones
	var before_wins: int = walk.practice.wins
	bridge.record_battle_result({"victory": true, "stones_earned": 85, "kills": 42, "elapsed_sec": 120}, "normal", "ch_qingmao")
	assert_true(bridge.has_pending_reward())
	var toast: String = bridge.consume_battle_reward(walk)
	assert_false(bridge.has_pending_reward())
	assert_eq(walk.stones, before_stones + 85)
	assert_eq(walk.practice.wins, before_wins + 1)
	assert_true(toast.contains("元石 +85"))
	assert_true(toast.contains("实战胜绩 +1"))

	# 试蛊靶场不凭空刷元石或胜绩。
	bridge.record_battle_result({"victory": false, "stones_earned": 999, "kills": 10, "elapsed_sec": 30}, "range", "ch_qingmao")
	var range_toast: String = bridge.consume_battle_reward(walk)
	assert_eq(walk.stones, before_stones + 85)
	assert_eq(walk.practice.wins, before_wins + 1)
	assert_true(range_toast.contains("试蛊靶场"))

	# SurvivorFlow 正确携带返回场景路径。
	var flow: SurvivorFlow = SurvivorFlow.new()
	flow.start_run("normal", "ch_qingmao", "lunar_blade_gu", VillageBridge.VILLAGE_SCENE_PATH)
	assert_eq(flow.return_scene_path, VillageBridge.VILLAGE_SCENE_PATH)


func test_village_story_milestones_and_past_life_archive() -> void:
	var story: VillageStory = VillageStory.new()
	var walk: VillageWalk = VillageWalk.new()

	var hdr: Dictionary = story.get_origin_header()
	assert_true(str(hdr.get("title", "")).contains("六转血道"))
	assert_eq(story.get_knowledge_archive().size(), 5, "前世记忆应包含五大典藏库")
	assert_eq(story.get_memory_cards().size(), 9, "前世记忆应包含 9 张关键记忆卡")

	# 关键节点触发检测且不重复弹窗。
	walk.step = 2
	assert_eq(story.detect_new_milestone(1, false, walk), "step_2")
	var open_pages: Array[Dictionary] = story.get_milestone_pages("step_2")
	assert_eq(open_pages.size(), 2)
	story.mark_seen(walk, "step_2")
	assert_eq(story.detect_new_milestone(1, false, walk), "")

	# 舅父家分家抉择包含推演失败分支 house。
	var offer_pages: Array[Dictionary] = story.get_milestone_pages("step_4")
	assert_eq(offer_pages.size(), 1)
	var fail_page: Dictionary = story.get_page("house")
	assert_true(bool(fail_page.get("fail", false)))


func test_village_expedition_travel_explore_and_rebirth() -> void:
	var data: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(data.ok)
	var exp_a: VillageExpedition = VillageExpedition.new(data.tables, 20261223)
	var exp_b: VillageExpedition = VillageExpedition.new(data.tables, 20261223)
	var walk_a: VillageWalk = VillageWalk.new()
	var walk_b: VillageWalk = VillageWalk.new()
	walk_a.step = int(walk_a.world.abilities.blade)
	walk_b.step = int(walk_b.world.abilities.blade)

	# 最短天数路径与 TravelRoute 完全一致。
	var route: Dictionary = exp_a.plan_route("quarry_market")
	assert_true(bool(route["ok"]))
	assert_eq(route["stops"], ["stone_reed_village", "ash_kiln_slope", "quarry_market"])
	assert_eq(int(route["total_days"]), 3)

	# 赶往碎石墟耗时 3 日，同步推进山寨日历并消耗蛊虫口粮。
	var food_before: int = int(walk_a.practice.bag["moon_01"].food)
	var trav_a: Dictionary = exp_a.travel_to("quarry_market", walk_a)
	var trav_b: Dictionary = exp_b.travel_to("quarry_market", walk_b)
	assert_true(bool(trav_a["ok"]))
	assert_eq(int(trav_a["days"]), 3)
	assert_eq(walk_a.practice.day, 4)
	assert_eq(int(walk_a.practice.bag["moon_01"].food), food_before - 3)

	# 异地探索具有严格确定性（同种子 -> 同元石收益）。
	var res_a: Dictionary = exp_a.explore_here(walk_a)
	var res_b: Dictionary = exp_b.explore_here(walk_b)
	assert_true(bool(res_a["ok"]))
	assert_eq(int(res_a["stones_gain"]), int(res_b["stones_gain"]))
	assert_eq(walk_a.stones, walk_b.stones)
	assert_gt(walk_a.stones, 0)

	# 连续探索可探明秘地无名雾冢，且轮回后跨世保留。
	var meta: MetaProgress = MetaProgress.new()
	exp_a.explore_here(walk_a, meta)
	assert_true(exp_a.is_discovered(VillageExpedition.SECRET_TOMB_ID))
	walk_a.seen.append("hall")
	walk_a.seen_stories.append("step_2")

	var rebirth: Dictionary = exp_a.perform_rebirth(walk_a, meta)
	assert_true(bool(rebirth["ok"]))
	assert_eq(walk_a.rebirth_count, 1)
	assert_eq(walk_a.step, 0)
	assert_eq(walk_a.stones, 0)
	assert_eq(exp_a.current_location_id, VillageExpedition.HOME_ID)
	assert_true(walk_a.seen.has("hall"), "春秋蝉轮回应保留已探山寨足迹")
	assert_true(walk_a.seen_stories.has("step_2"), "春秋蝉轮回应保留已阅剧情")
	assert_true(exp_a.is_discovered(VillageExpedition.SECRET_TOMB_ID), "春秋蝉轮回应保留已探南疆秘地")


func test_village_walk_unified_snapshot_and_legacy_v2_compatibility() -> void:
	var walk: VillageWalk = VillageWalk.new()
	walk.rebirth_count = 2
	walk.seen_stories = ["prologue", "step_2"]
	walk.expedition_data = {"current_location_id": "ash_kiln_slope", "discovered_locations": ["stone_reed_village", "ash_kiln_slope", "fog_tomb"], "completed_expeditions": 3}

	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(walk.snapshot()))))
	assert_eq(copy.rebirth_count, 2)
	assert_eq(copy.seen_stories, ["prologue", "step_2"])
	assert_eq(str(copy.expedition_data.get("current_location_id", "")), "ash_kiln_slope")

	# 去掉新增可选字段模拟旧版 v2 存档，仍须无损加载。
	var legacy_v2: Dictionary = JSON.parse_string(JSON.stringify(walk.snapshot()))
	legacy_v2.erase("rebirth_count")
	legacy_v2.erase("seen_stories")
	legacy_v2.erase("expedition")
	var old_copy: VillageWalk = VillageWalk.new()
	assert_true(old_copy.migrate_save(legacy_v2))
	assert_eq(old_copy.rebirth_count, 0)
	assert_true(old_copy.seen_stories.is_empty())
	assert_true(old_copy.expedition_data.is_empty())


func test_guyue_unified_panels_lifecycle_zero_orphans() -> void:
	var scene: Node3D = (load("res://scenes/village/guyue.tscn") as PackedScene).instantiate() as Node3D
	scene.set("persist", false)
	add_child_autofree(scene)
	var panels: VillagePanels = scene.get("panels") as VillagePanels
	var walk: VillageWalk = scene.get("v") as VillageWalk

	await get_tree().process_frame
	assert_false(panels.is_blocking(), "persist=false 模式下不应阻塞测试自动弹标题页")

	# 依次打开全部统一子面板并关闭。
	panels.open_title(true, walk)
	assert_true(panels.title_overlay.visible)
	panels.title_overlay.visible = false

	assert_true(panels.play_story(walk, "prologue"))
	assert_true(panels.story_overlay.visible)
	assert_true(panels.close_top())
	assert_false(panels.story_overlay.visible)

	panels.open_journal(walk, 0)
	assert_true(panels.journal_overlay.visible)
	panels.open_journal(walk, 2)
	assert_false(panels.journal_overlay.visible)
	panels.open_journal(walk, 2)
	assert_true(panels.journal_overlay.visible)
	assert_true(panels.close_top())

	panels.open_expedition(walk)
	assert_true(panels.expedition_overlay.visible)
	assert_true(panels.close_top())

	panels.open_beast_tide(walk, "ch_qingmao")
	assert_true(panels.mode_select.visible)
	assert_true(panels.close_top())
	assert_false(panels.is_blocking())


func test_southern_border_full_map_ranks_and_events() -> void:
	var exp: VillageExpedition = VillageExpedition.new(null, 20261223)
	var walk: VillageWalk = VillageWalk.new()
	var meta: MetaProgress = MetaProgress.new()
	walk.step = int(walk.world.abilities.blade)

	# 1. 全部 16 处南疆地点与专属手绘详图资源均有效。
	var ids: Array[String] = exp.get_location_ids()
	assert_eq(ids.size(), 16, "南疆全境应包含 16 处地点")
	for key: String in ["stone_reed_village", "bai_clan_village", "xiong_clan_village", "yellow_dragon_river", "bai_gu_mountain", "shang_clan_city", "san_cha_mountain", "yi_tian_mountain"]:
		assert_true(ids.has(key), "南疆全境应包含原著节点：%s" % key)
	for lid: String in ids:
		var loc: Dictionary = exp.get_location(lid)
		assert_true(ResourceLoader.exists(str(loc.get("preview_art", ""))), "地点手绘详图应存在：%s" % lid)

	# 2. 境界解锁校验：1转可访青茅三寨，不可越界入黄龙河/白骨山/三叉山/义天山。
	assert_true(bool(exp.can_enter("bai_clan_village", walk)["ok"]))
	assert_false(bool(exp.can_enter("yellow_dragon_river", walk)["ok"]))
	assert_false(bool(exp.can_enter("bai_gu_mountain", walk)["ok"]))
	assert_false(bool(exp.can_enter("san_cha_mountain", walk)["ok"]))
	assert_false(bool(exp.can_enter("yi_tian_mountain", walk)["ok"]))
	assert_false(bool(exp.travel_to("bai_gu_mountain", walk)["ok"]))

	# 3. 升至二转后可渡黄龙河闯白骨山与商家城，并触发白骨传承（一次性）与赌石坊（可重复）。
	walk.practice.rank = 2
	assert_true(bool(exp.can_enter("yellow_dragon_river", walk)["ok"]))
	assert_true(bool(exp.can_enter("bai_gu_mountain", walk)["ok"]))
	assert_true(bool(exp.can_enter("shang_clan_city", walk)["ok"]))
	assert_false(bool(exp.can_enter("san_cha_mountain", walk)["ok"]))

	var to_baigu: Dictionary = exp.travel_to("bai_gu_mountain", walk)
	assert_true(bool(to_baigu["ok"]))
	assert_eq(exp.current_location_id, "bai_gu_mountain")
	var stones_before: int = walk.stones
	var ev1: Dictionary = exp.trigger_landmark_event(walk, meta)
	assert_true(bool(ev1["ok"]))
	assert_eq(walk.stones, stones_before + 95)
	assert_true(meta.is_gu_unlocked("bone_spear_gu"))
	# 同世不可重复领取白骨传承。
	assert_false(bool(exp.trigger_landmark_event(walk, meta)["ok"]))

	# 商家城赌石（押 20 元石，首次结交商心慈得 65 元石净赚 +45）。
	assert_true(bool(exp.travel_to("shang_clan_city", walk)["ok"]))
	var before_shang: int = walk.stones
	var ev_shang: Dictionary = exp.trigger_landmark_event(walk, meta)
	assert_true(bool(ev_shang["ok"]))
	assert_eq(walk.stones, before_shang - 20 + 65)

	# 4. 三转入三叉山、四转登义天山。
	walk.practice.rank = 3
	assert_true(bool(exp.travel_to("san_cha_mountain", walk)["ok"]))
	assert_true(bool(exp.trigger_landmark_event(walk, meta)["ok"]))
	assert_true(meta.is_gu_unlocked("enslave_hound_tame"))
	walk.practice.rank = 4
	assert_true(bool(exp.travel_to("yi_tian_mountain", walk)["ok"]))
	assert_true(bool(exp.trigger_landmark_event(walk, meta)["ok"]))

	# 5. 春秋蝉轮回重置传承领取，保留已探南疆秘地。
	exp.perform_rebirth(walk, meta)
	assert_eq(exp.current_location_id, VillageExpedition.HOME_ID)
	assert_false(exp.is_event_claimed("evt_baigu_inheritance"))

	# 6. 南疆全境舆图 UI 16 节点按钮零重叠。
	var ov: VillageExpeditionOverlay = VillageExpeditionOverlay.new()
	ov.size = Vector2(1280, 720)
	add_child_autofree(ov)
	ov.open(exp, walk)
	await get_tree().process_frame
	await get_tree().process_frame
	var btns: Dictionary = ov.get("_node_btns") as Dictionary
	assert_eq(btns.size(), 16)
	var rects: Array[Rect2] = []
	for lid: String in btns:
		var b: Button = btns[lid] as Button
		var r: Rect2 = b.get_global_rect()
		for prev: Rect2 in rects:
			assert_false(r.intersects(prev), "南疆全境节点按钮不应重叠：%s" % lid)
		rects.append(r)

