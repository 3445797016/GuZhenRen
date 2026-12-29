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


func test_village_hud_unified_tools_and_no_mode_clutter() -> void:
	var scene: Node3D = (load(SCENE_VILLAGE) as PackedScene).instantiate() as Node3D
	scene.set("persist", false)
	add_child_autofree(scene)
	var hud: VillageHud = scene.get("hud") as VillageHud
	var panels: VillagePanels = scene.get("panels") as VillagePanels
	var walk: VillageWalk = scene.get("v") as VillageWalk
	assert_not_null(hud)
	assert_not_null(panels)

	await get_tree().process_frame
	await get_tree().process_frame
	var hot: Dictionary = hud.get("_hot") as Dictionary
	# 旧割裂多模式切换按钮已彻底移除。
	for legacy_key: String in ["_go_story", "_go_trial", "_go_world"]:
		assert_false(hot.has(legacy_key), "统一主界面不应再出现割裂模式按钮：%s" % legacy_key)
	for unified_key: String in ["_map", "_atlas", "_practice", "_regions", "_journal", "_menu"]:
		assert_true(hot.has(unified_key), "统一主界面右上应存在：%s" % unified_key)

	# 点击前世卷宗打开统一记忆与轮回面板。
	assert_true(hud.click((hot["_journal"] as Rect2).get_center()))
	assert_true(panels.journal_overlay.visible)
	panels.close_top()
	assert_false(panels.journal_overlay.visible)

	# 点击菜单打开精简统一标题页（无多模式切换按钮）。
	assert_true(hud.click((hot["_menu"] as Rect2).get_center()))
	assert_true(panels.title_overlay.visible)
	var title_btns: Array[Node] = panels.title_overlay.find_children("*", "Button", true, false)
	for bnode: Node in title_btns:
		var bt: String = (bnode as Button).text
		assert_false(bt.contains("重生剧情") or bt.contains("南疆大地图") or bt.contains("旧版回合制"))
	panels.title_overlay.visible = false

	# 展开舆图含「五域舆图」与「南疆舆图 · 出寨远行」标签页，无底部割裂模式栏；且全部已显露室外地标铭牌互不重叠。
	scene.call("_map")
	await get_tree().process_frame
	await get_tree().process_frame
	var map_hot: Dictionary = hud.get("_hot") as Dictionary
	assert_true(map_hot.has("_regions"), "展开舆图顶栏应提供五域舆图入口")
	assert_true(map_hot.has("_map_tab_world"), "展开舆图顶栏应提供南疆舆图切换页签")
	for legacy_key: String in ["_go_story", "_go_trial", "_go_world"]:
		assert_false(map_hot.has(legacy_key), "展开舆图底栏不应再出现割裂模式按钮：%s" % legacy_key)
	var place_rects: Array[Rect2] = []
	for pid: String in walk.world.places:
		if walk.local(pid) and walk.revealed(pid):
			assert_true(map_hot.has(pid), "展开水墨舆图应包含已显露室外地标：%s" % pid)
			var pr: Rect2 = map_hot[pid] as Rect2
			for other: Rect2 in place_rects:
				assert_false(pr.intersects(other), "水墨舆图地标铭牌不应重叠：%s" % pid)
			place_rects.append(pr)
	assert_false(map_hot.has("red_soil"), "花酒遗藏甬道尽头未探查前不应提前暴露在舆图上")
	assert_true(hud.click((map_hot["_map_tab_world"] as Rect2).get_center()))
	assert_true(panels.expedition_overlay.visible)
	panels.close_top()
	assert_false(panels.expedition_overlay.visible)

	# 考核通过后走到南寨门，弹出「出寨兽潮」与「南疆远行」情境入口；走到演武场弹出「试蛊靶场」。
	walk.step = int(walk.world.abilities.trial)
	walk.strikes = int(walk.rules.hits)
	walk.pos = walk.point("gate")
	await get_tree().process_frame
	await get_tree().process_frame
	var gate_hot: Dictionary = hud.get("_hot") as Dictionary
	assert_true(gate_hot.has("_beast_tide"), "南寨门应弹出出寨兽潮入口")
	assert_true(gate_hot.has("_expedition"), "南寨门应弹出南疆远行入口")
	assert_true(hud.click((gate_hot["_beast_tide"] as Rect2).get_center()))
	assert_true(panels.mode_select.visible)
	panels.close_top()

	walk.pos = walk.point("yard")
	await get_tree().process_frame
	await get_tree().process_frame
	var yard_hot: Dictionary = hud.get("_hot") as Dictionary
	assert_true(yard_hot.has("_range"), "演武场应弹出试蛊靶场入口")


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
	for key: String in ["_map","_practice","_regions","_journal","_menu"]:
		assert_false(button.intersects(buttons[key]), "右上按钮不应与图鉴按钮重叠：%s" % key)
	assert_false(atlas.visible)
	assert_true(hud.click(button.get_center()))
	assert_true(atlas.visible)
	assert_eq(atlas.cards.size(),39)
	var event: InputEventKey = InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_M
	scene.call("_unhandled_input",event)
	assert_false(hud.expanded)
	atlas.closed.emit()
	assert_false(atlas.visible)
