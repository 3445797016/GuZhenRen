extends GutTest
## 阶段 9 端到端冒烟测试：新游戏 -> 启灵 -> 行动 -> 战斗 -> 死亡结算 -> 同种子轮回第二世保留情报。

var _scene: PackedScene = load("res://ui/main.tscn") as PackedScene


func after_each() -> void:
	SaveManager.delete_run()
	if FileAccess.file_exists(SaveManager.DEFAULT_META_PATH):
		DirAccess.remove_absolute(SaveManager.DEFAULT_META_PATH)
	GameState.reset_shell()


func test_main_scene_full_life_to_rebirth_flow() -> void:
	var main: Control = _scene.instantiate() as Control
	add_child_autofree(main)
	await get_tree().process_frame

	# 1. 新开一局（固定种子）
	main.call("_on_new_game", 202699)
	assert_not_null(GameState.world)
	assert_true(GameState.world.pending_events.has("evt_awakening"))

	# 2. 选择启灵虫（灰烬虫）
	main.call("_on_event_choice", "evt_awakening", "pick_ember")
	assert_eq(GameState.world.player.get_alive_gu_count(), 1)

	# 3. 执行闭关、移动、采集与揭露情报
	WorldActions.cultivate_days(GameState.world, 3, false)
	WorldActions.travel(GameState.world, "ash_kiln_slope")
	WorldActions.gather(GameState.world)
	GameState.world.ctx.learn_recipe("rec_flare_wasp")
	GameState.world.discover_location("fog_tomb")
	GameState.world.reveal_npc_secret("npc_wen_zhilu")

	# 4. 触发模拟死亡 -> 结算进入轮回面板 -> 进入第二世
	GameState.world.player.set_hp(0, GameState.world.ctx, "combat_defeat")
	main.call("_refresh_all")
	assert_eq(GameState.meta.rebirth_count, 1)

	main.call("_on_rebirth_confirmed")
	assert_eq(GameState.world.world_seed, 202699)
	assert_eq(GameState.world.ctx.calendar.total_days, 1)
	assert_eq(GameState.world.player.get_alive_gu_count(), 0)
	assert_true(GameState.world.ctx.is_recipe_known("rec_flare_wasp"), "第二世应保留炼方")
	assert_true(GameState.world.is_location_discovered("fog_tomb"), "第二世应保留秘地")
	assert_true(GameState.world.knows_npc_secret("npc_wen_zhilu"), "第二世应保留 NPC 底细")


func test_tracked_quest_opens_correct_tab_and_guides_one_leg_at_a_time() -> void:
	var main: Control = _scene.instantiate() as Control
	add_child_autofree(main)
	await get_tree().process_frame
	main.call("_on_new_game", 202699)
	main.call("_on_event_choice", "evt_awakening", "pick_ember")
	var world: WorldState = GameState.world
	var target: Button = main.get("_target_button") as Button
	assert_false(target.visible, "任意地点的任务不应显示导航按钮")
	assert_true(bool(QuestService.accept_quest(world, "q_act_gamble_season")["ok"]))
	main.call("_refresh_all")
	var tracker: Label = main.get("_tracker_label") as Label
	assert_true(tracker.text.contains("废窑坡") and tracker.text.contains("共3天"))
	var panel: QuestPanel = main.get("_quest_panel") as QuestPanel
	main.call("_toggle_panel", panel)
	assert_eq(panel.get("_active_category"), "activity")
	assert_eq(panel.get("_selected_id"), "q_act_gamble_season")
	assert_true((panel.get("_detail_label") as RichTextLabel).text.contains("共3天"))
	var choices: VBoxContainer = panel.get("_choices_box") as VBoxContainer
	var locate: Button = choices.get_child(0).get_child(0) as Button
	assert_eq(locate.text, UiTexts.BTN_SHOW_TARGET)
	locate.pressed.emit()
	assert_false(panel.visible)
	assert_true((main.get("_map_view") as NodeMapView).is_showing_detail())
	(main.get("_map_view") as NodeMapView).close_local_map()
	assert_true(target.visible)
	target.pressed.emit()
	var map: NodeMapView = main.get("_map_view") as NodeMapView
	assert_eq(map.get_detail_location_id(), "quarry_market")
	var detail: LocalMapView = map.get_local_map_view()
	assert_eq(detail.get("_selected_landmark_id"), "gamble_pile")
	assert_eq(world.ctx.calendar.total_days, 1, "定位目标不能直接出发")
	var travel: Button = detail.get("_travel_btn") as Button
	assert_false(travel.disabled)
	assert_true(travel.text.contains("废窑坡"))
	world.pending_events.append("evt_awakening")
	detail.refresh_state(world)
	assert_true(travel.disabled, "待处理事件期间不能连续赶路")
	world.pending_events.pop_back()
	detail.refresh_state(world)
	travel.pressed.emit()
	assert_eq(world.player.location_id, "ash_kiln_slope")
	assert_eq(world.ctx.calendar.total_days, 2)
	assert_true(tracker.text.contains("共2天"))
	assert_eq(map.get_detail_location_id(), "quarry_market")
	assert_false(travel.disabled)
	travel.pressed.emit()
	assert_eq(world.player.location_id, "quarry_market")
	assert_eq(world.ctx.calendar.total_days, 4)
	assert_true(travel.disabled)
	assert_true(tracker.text.contains("无需赶路"))
