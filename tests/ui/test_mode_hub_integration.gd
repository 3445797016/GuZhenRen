extends GutTest
## 跨分支集成验收测试：验证四大玩法入口互通、任务最短路线数据与美术资源链路在 main 共存且 0 孤儿节点。

const SCENE_VILLAGE: String = "res://scenes/village/guyue.tscn"
const SCENE_STORY: String = "res://scenes/qingmao/qingmao.tscn"
const SCENE_LOBBY_3D: String = "res://scenes/render3d/lobby_3d.tscn"
const SCENE_LOBBY_2D: String = "res://scenes/lobby/survivor_lobby.tscn"
const SCENE_WORLD: String = "res://ui/main.tscn"


func test_all_four_mode_entry_scenes_exist() -> void:
	assert_eq(str(ProjectSettings.get_setting("application/run/main_scene")), SCENE_VILLAGE)
	for path: String in [SCENE_VILLAGE, SCENE_STORY, SCENE_LOBBY_3D, SCENE_LOBBY_2D, SCENE_WORLD]:
		assert_true(ResourceLoader.exists(path), "模式入口场景应存在：%s" % path)


func test_village_hud_cross_mode_buttons_normal_and_map() -> void:
	var scene: Node3D = (load(SCENE_VILLAGE) as PackedScene).instantiate() as Node3D
	scene.set("persist", false)
	add_child_autofree(scene)
	var hud: VillageHud = scene.get("hud") as VillageHud
	assert_not_null(hud)
	var requested: Array[String] = []
	hud.scene_requested.connect(func(p: String) -> void: requested.append(p))

	await get_tree().process_frame
	await get_tree().process_frame
	var hot: Dictionary = hud.get("_hot") as Dictionary
	assert_true(hot.has("_go_story"), "主界面右上应存在重生剧情快捷入口")
	assert_true(hot.has("_go_trial"), "主界面右上应存在试炼图鉴快捷入口")
	assert_true(hot.has("_go_world"), "主界面右上应存在南疆大地图快捷入口")
	assert_true(hud.click((hot["_go_story"] as Rect2).get_center()))
	assert_true(hud.click((hot["_go_trial"] as Rect2).get_center()))
	assert_true(hud.click((hot["_go_world"] as Rect2).get_center()))
	assert_eq(requested, [SCENE_STORY, SCENE_LOBBY_3D, SCENE_WORLD])

	requested.clear()
	scene.call("_map")
	await get_tree().process_frame
	await get_tree().process_frame
	var map_hot: Dictionary = hud.get("_hot") as Dictionary
	assert_true(map_hot.has("_go_story"), "展开舆图底栏应存在青茅山重生篇入口")
	assert_true(map_hot.has("_go_trial"), "展开舆图底栏应存在试炼营地入口")
	assert_true(map_hot.has("_go_world"), "展开舆图底栏应存在南疆大地图入口")
	assert_true(hud.click((map_hot["_go_world"] as Rect2).get_center()))
	assert_eq(requested, [SCENE_WORLD])


func test_qingmao_menu_exposes_all_sibling_modes() -> void:
	var ui: Control = (load(SCENE_STORY) as PackedScene).instantiate() as Control
	ui.set("persist", false)
	add_child_autofree(ui)
	ui.call("_open", "menu")
	await get_tree().process_frame
	var buttons: Array[Node] = ui.find_children("*", "Button", true, false)
	var texts: Array[String] = []
	for node: Node in buttons:
		texts.append((node as Button).text)
	assert_true(texts.any(func(t: String) -> bool: return t.contains("古月山寨")))
	assert_true(texts.any(func(t: String) -> bool: return t.contains("试炼营地")))
	assert_true(texts.any(func(t: String) -> bool: return t.contains("南疆大地图")))


func test_lobby_modals_and_title_overlay_cross_links() -> void:
	var modals: LobbyInfoModals = LobbyInfoModals.new()
	add_child_autofree(modals)
	var fired: Array[String] = []
	modals.village_mode_requested.connect(func() -> void: fired.append("village"))
	modals.story_mode_requested.connect(func() -> void: fired.append("story"))
	modals.legacy_mode_requested.connect(func() -> void: fired.append("world"))
	modals.show_heart_stele([], 78, "3d")
	var m_btns: Array[Node] = modals.find_children("*", "Button", true, false)
	for node: Node in m_btns:
		var btn: Button = node as Button
		if btn.text == UiTexts.BTN_MODE_VILLAGE or btn.text == UiTexts.BTN_MODE_STORY or btn.text == UiTexts.BTN_MODE_WORLD:
			btn.pressed.emit()
	assert_eq(fired, ["village", "story", "world"])

	var title: TitleOverlay = TitleOverlay.new()
	add_child_autofree(title)
	var paths: Array[String] = []
	title.scene_requested.connect(func(p: String) -> void: paths.append(p))
	var t_btns: Array[Node] = title.find_children("*", "Button", true, false)
	for node: Node in t_btns:
		var btn: Button = node as Button
		if btn.text == UiTexts.BTN_MODE_VILLAGE or btn.text == UiTexts.BTN_MODE_STORY:
			btn.pressed.emit()
	assert_eq(paths, [SCENE_VILLAGE, SCENE_STORY])


func test_merged_quest_route_and_hero_assets_coexist() -> void:
	var data: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(data.ok, str(data.errors))
	var loc: LocationDef = data.tables.get_location("stone_reed_village")
	assert_not_null(loc)
	assert_eq(loc.name, "古月山寨")
	var world: WorldState = WorldState.create_new(20261223, data.tables, "方源", "talent_c", [], true)
	var quests: Array[Dictionary] = QuestService.load_quests()
	assert_gt(quests.size(), 0)
	var route: TravelRoute = TravelRoute.plan(world, "quarry_market")
	assert_eq(route.stops, ["stone_reed_village", "ash_kiln_slope", "quarry_market"])

	assert_not_null(SurvivorAssetLoader.get_hero_portrait_texture())
	assert_gte(SurvivorAssetLoader.get_hero_walk_frames().size(), 4)
	assert_not_null(SurvivorAssetLoader.get_hero_texture())
	assert_not_null(SurvivorAssetLoader.get_hero_walk_texture())


func test_village_atlas_button_and_modal_input() -> void:
	var scene: Node3D = (load(SCENE_VILLAGE) as PackedScene).instantiate() as Node3D
	scene.set("persist",false)
	add_child_autofree(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: VillageHud = scene.get("hud")
	var atlas: VillageGuAtlas = scene.get("book")
	var buttons: Dictionary = hud.get("_hot")
	var button: Rect2 = buttons["_atlas"]
	for key: String in ["_map","_go_story","_go_trial","_go_world"]:
		assert_false(button.intersects(buttons[key]))
	assert_false(atlas.visible)
	assert_true(hud.click(button.get_center()))
	assert_true(atlas.visible)
	assert_eq(atlas.cards.size(),37)
	var event: InputEventKey = InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_M
	scene.call("_unhandled_input",event)
	assert_false(hud.expanded)
	atlas.closed.emit()
	assert_false(atlas.visible)
