extends GutTest

const Roads = preload("res://core/sim/five_roads.gd")
const Field = preload("res://core/sim/south_trail.gd")


func test_border_days_and_pace() -> void:
	var roads: Roads = Roads.new()
	var last: int = -1
	var previous: float = 2.0
	for rank: int in range(1,10):
		roads.rank = rank
		assert_gt(roads.delay("bone","vale"),last)
		assert_true(roads.pace(1.0)<previous)
		last = roads.delay("bone","vale")
		previous = roads.pace(1.0)
		assert_eq(roads.delay("home","bone"),0)
		assert_eq(roads.pace(0.0),1.0)
		roads.at = "home"
		var path: Array[String] = roads.plan("cloud")
		var before: int = roads.days
		var estimate: int = roads.duration(path)
		for i: int in range(1,path.size()):
			assert_true(roads.arrive(path[i]))
		assert_eq(roads.days-before,estimate)
	assert_gt(last,roads.delay("vale","bone"))
	for phase: int in [0,1]:
		roads.era = phase
		for a: String in roads.links:
			for b: String in roads.links[a]:
				if roads.data.sites[a][0]==roads.data.sites[b][0]:
					continue
				var prior: int = -1
				for r: int in range(1,10):
					roads.rank = r
					assert_gt(roads.cost_between(a,b),prior)
					prior = roads.cost_between(a,b)
	roads.era = 1
	assert_gt(last,roads.delay("bone","vale"))
	assert_gt(roads.pace(1.0),previous)
	roads.era = 2
	assert_eq(roads.delay("bone","vale"),0)
	assert_eq(roads.pace(1.0),1.0)
	assert_eq(roads.cost_between("bone","vale"),7)


func test_chronicle_in_main_scene() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	var map: Control = scene.get("atlas")
	v.pos = v.point("gate")
	scene.call("_regions")
	assert_false(v.south.available("dark_sky"))
	assert_false(v.south.enter("union"))
	var corrupt: Dictionary = v.south.snapshot()
	corrupt.progress.union = 3
	var visits: Array[String] = ["home","river"]
	assert_false(v.south.restore(corrupt,visits))
	for id: String in v.south.layers.sites:
		assert_eq(v.south.chapter(),id)
		map.call("_action","layers")
		await get_tree().process_frame
		await get_tree().process_frame
		var boxes: Dictionary = map.get("_buttons")
		assert_true(boxes.has("realm_"+id))
		if not boxes.has("realm_"+id):
			return
		map.call("_hit",boxes["realm_"+id].get_center())
		assert_eq(map.get("layer_id"),id)
		if v.roads.at!=v.south.layers.sites[id].gate:
			map.call("_action","go")
			for t: int in 32:
				map.call("_process",10.0)
		assert_eq(v.roads.at,v.south.layers.sites[id].gate)
		map.call("_action","go")
		var stage: Node3D = scene.get("excursion")
		assert_not_null(stage)
		if stage==null:
			return
		await get_tree().process_frame
		assert_eq(v.south.site,id)
		for i: int in 3:
			stage.call("_go",i)
			for frame: int in 700:
				scene.call("_process",0.08)
				if v.south.trail.is_empty():
					break
			assert_eq(v.south.nearby(),i,id)
			stage.call("_use")
			if i==1:
				stage.call("_use",int(v.south.area.answer))
		assert_eq(v.south.progress.get(id),3)
		assert_eq(v.south.inspect().stones,0)
		var restored: VillageWalk = VillageWalk.new()
		assert_true(restored.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))),id)
		assert_eq(restored.south.era(),v.south.era())
		assert_eq(restored.roads.era,v.south.era())
		assert_eq(restored.roads.rank,v.practice.rank)
		assert_eq(restored.south.chapter(),v.south.chapter())
		stage.emit_signal("leave",stage.call("_next"))
		assert_eq(v.roads.era,v.south.era())
		await get_tree().process_frame
	assert_eq(v.south.era(),4)
	assert_eq(v.south.chapter(),"")
	for retired: String in ["miasma","white_sky","black_sky","chaos"]:
		assert_false(v.south.available(retired))
	assert_true(v.south.available("dark_sky"))
	map.call("_action","go")
	for t: int in 32:
		map.call("_process",10.0)
	assert_eq(v.roads.at,"home")
