extends GutTest
## 任务导航只读、道路耗时及重新规划。

var world: WorldState


func before_each() -> void:
	var data: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(data.ok, str(data.errors))
	world = WorldState.create_new(123, data.tables, "行者", "talent_c", [], true)


func test_plan_is_read_only_and_recalculates_after_travel_and_load() -> void:
	var before: Dictionary = world.to_dict()
	var route: TravelRoute = TravelRoute.plan(world, "quarry_market")
	assert_eq(route.stops, ["stone_reed_village", "ash_kiln_slope", "quarry_market"])
	assert_eq(route.next_days, 1)
	assert_eq(route.total_days, 3)
	assert_eq(world.to_dict(), before)
	assert_true(bool(WorldActions.travel(world, route.stops[1])["ok"]))
	var loaded: WorldState = WorldState.from_dict(world.to_dict(), world.ctx.tables)
	route = TravelRoute.plan(loaded, "quarry_market")
	assert_eq(route.stops, ["ash_kiln_slope", "quarry_market"])
	assert_eq(route.total_days, 2)
	assert_eq(route.next_days, 2)
	assert_true(bool(WorldActions.travel(loaded, route.stops[1])["ok"]))
	route = TravelRoute.plan(loaded, "quarry_market")
	assert_eq(route.stops, ["quarry_market"])
	assert_eq(route.next_days, 0)
	assert_eq(route.total_days, 0)


func test_uses_days_instead_of_fewest_edges_and_breaks_ties_consistently() -> void:
	var village: LocationDef = world.ctx.tables.get_location(world.player.location_id)
	for edge: LocationDef.EdgeDef in village.neighbors:
		if edge.location_id == "ash_kiln_slope":
			edge.days = 10
	var route: TravelRoute = TravelRoute.plan(world, "quarry_market")
	assert_eq(route.total_days, 5)
	assert_eq(route.stops, ["stone_reed_village", "rime_creek", "iron_bamboo_ridge", "quarry_market"])
	assert_eq(route.stops, TravelRoute.plan(world, "quarry_market").stops)


func test_unknown_or_unreachable_stops_are_excluded() -> void:
	assert_true(TravelRoute.plan(world, "missing").stops.is_empty())
	assert_true(TravelRoute.plan(world, "fog_tomb").stops.is_empty())
	world.discover_location("fog_tomb")
	assert_eq(TravelRoute.plan(world, "fog_tomb").total_days, 3)
	world.discovered_locations.erase("ash_kiln_slope")
	assert_eq(TravelRoute.plan(world, "quarry_market").total_days, 5)
	world.discovered_locations.erase("iron_bamboo_ridge")
	assert_true(TravelRoute.plan(world, "quarry_market").stops.is_empty())


func test_quest_guidance_covers_config_and_follows_auto_tracking() -> void:
	for quest: Dictionary in QuestService.load_quests():
		var target: String = str(quest.get("target_location_id", ""))
		if target.is_empty():
			assert_false(str(quest.get("route_note", "")).is_empty())
		else:
			assert_false(TravelRoute.plan(world, target).stops.is_empty())
	var summary: Dictionary = QuestService.get_tracked_summary(world)
	assert_false(str(summary["route_note"]).is_empty())
	assert_true(bool(QuestService.resolve_choice(world, str(summary["id"]), "accept_demon_heart")["ok"]))
	summary = QuestService.get_tracked_summary(world)
	assert_eq(summary["target_location_id"], world.player.location_id)
	assert_eq(summary["target_landmark_id"], "spring_mouth")
