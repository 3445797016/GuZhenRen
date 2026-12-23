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
