extends GutTest
## 五域外景的美术清单需要覆盖全部游历点，包括尚未解锁的章节。


func test_all_site_paintings() -> void:
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/region_art.json"))
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	var sites: Dictionary = v.south.catalog.duplicate()
	sites.merge(v.south.layers.sites)
	assert_eq(plans.size(),sites.size())
	var seen: Dictionary = {}
	for id: String in sites:
		var plan: Dictionary = plans[id]
		assert_eq(plan.anchors.size(),sites[id].objects.size(),id)
		assert_eq(plan.signs.size(),3,id)
		assert_eq(plan.ridge.size(),4,id)
		assert_true(plan.ground in ["moss","clay","rock","town","jade","stone","snow","dune","beach"],id)
		var key: String = JSON.stringify(plan.scenery)
		assert_false(seen.has(key),id)
		seen[key] = true
		var cells: Array = plan.anchors+plan.signs
		for item: Array in plan.scenery+plan.ridge:
			assert_true(item.size()==4 and item[3]>0,id)
			cells.append(item[0])
		for cell: float in cells:
			assert_true(cell>=0 and cell<16 and floorf(cell)==cell,id)
		v.south.site = id
		v.south._configure(id)
		v.south.face = Vector2.UP
		var stage: Node3D = preload("res://scenes/village/south_stage.gd").new()
		scene.add_child(stage)
		var cam: Camera3D = scene.get("cam")
		cam.size = 13.4
		stage.call("begin",v,scene.get("art"),cam)
		var hero: Sprite3D = stage.get("avatar")
		if plan.has("offshore"):
			var water: Vector2 = Vector2(plan.offshore[0],plan.offshore[1])
			assert_false(v.south.walkable(water),id)
			for bridge: float in sites[id].bridge:
				assert_true(absf(water.x-bridge)>plan.vista[2]*0.5+1.2,id)
		for code: float in plan.studio.get("spans",[]):
			var deck: Sprite3D = stage.get_node("Crossing%d"%int(code))
			assert_not_null(deck)
			assert_true(deck.position.x in sites[id].bridge,id)
			assert_true(deck.scale.y*deck.texture.get_height()>7.0,id)
			assert_true(v.south.walkable(Vector2(deck.position.x,0)),id)
		assert_eq(hero.texture,VillageArt.HERO,id)
		assert_eq(hero.frame,2,id)
		assert_true(is_equal_approx(cam.size,13.4),id)
		stage.call("_pose",Vector2.UP*0.4,0.1)
		assert_eq(hero.texture,VillageArt.WALK,id)
		stage.free()


func test_landmarks_and_transparent_margins() -> void:
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/region_art.json"))
	var used: Dictionary = {}
	const Art = preload("res://scenes/village/landmark_art.gd")
	for id: String in plans:
		var plan: Dictionary = plans[id]
		var index: int = plan.landmark[0]
		assert_false(used.has(index),id)
		used[index] = true
		assert_true(index>=0 and index<64,id)
		assert_true(plan.landmark[1]>=0 and plan.landmark[1]<plan.anchors.size(),id)
		assert_true(plan.landmark[2]>0,id)
		var panel: AtlasTexture = Art.piece(index)
		assert_true(panel.region.size.x>250 and panel.region.size.y>250,id)
	var west: Image = Art.sheet("west").get_image()
	assert_true(west.get_pixel(11,60).a<0.02)
	assert_true(west.get_pixel(155,185).a>0.85)


func test_each_remaining_site_has_distinct_scenery() -> void:
	const Relief = preload("res://scenes/village/region_relief.gd")
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/region_art.json"))
	var seen: Dictionary = {}
	for id: String in plans:
		if id in ["lake","yellow","red","jade"]:
			continue
		var plan: Dictionary = plans[id]
		assert_true(plan.has("vista"),id)
		if not plan.has("vista"):
			continue
		var view: Array = plan.vista
		assert_false(seen.has(view[0]),id)
		seen[view[0]] = true
		assert_true(view[0]>=0 and view[0]<58 and view[2]>0,id)
		assert_true(view[1]>=0 and view[1]<plan.anchors.size(),id)
		assert_ne(view[1],plan.landmark[1])
		assert_eq(plan.relief.size(),5,id)
		assert_true(plan.relief[0] in Relief.TYPES,id)
		assert_true(Relief.piece(view[0]).region.size.x>250,id)
		for prop: Array in plan.margins:
			assert_true(prop[0]>=58 and prop[0]<64 and prop[3]>0,id)
		for tree: Array in plan.get("grove",[]):
			assert_true(tree[0]>=0 and tree[0]<plan.anchors.size() and tree[1]>0,id)
			assert_ne(tree[0],plan.landmark[1])
			assert_ne(tree[0],view[1])
	assert_eq(seen.size(),58)


func test_local_paintings_and_crossings() -> void:
	const Studio = preload("res://scenes/village/region_studio.gd")
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/region_art.json"))
	var sites: Dictionary = {}
	for file: String in ["south_trails","regional_trails","world_layers"]:
		var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/"+file+".json"))
		sites.merge(source.sites)
	var unique: Dictionary = {}
	var bridges: Dictionary = {}
	for id: String in plans:
		var plan: Dictionary = plans[id]
		assert_true(plan.has("studio"),id)
		if not plan.has("studio"):
			continue
		var art: Dictionary = plan.studio
		assert_false(unique.has(art.cell),id)
		unique[art.cell] = true
		var painting: AtlasTexture = Studio.cell_from("scenes", art.cell)
		var plants: AtlasTexture = Studio.cell_from("plants", art.cell)
		assert_ne(painting.atlas,plants.atlas)
		assert_true(painting.region.size.x>=300 and plants.region.size.y>=300,id)
		assert_true(art.cell>=0 and art.cell<62,id)
		assert_ne(art.structure[0],art.foliage[0])
		for slot: Array in [art.structure,art.foliage]:
			assert_true(slot[0]>=0 and slot[0]<plan.anchors.size() and slot[1]>0,id)
			if not plan.has("water_feature"):
				assert_ne(slot[0],plan.landmark[1])
			if plan.has("vista") and not plan.has("offshore"):
				assert_ne(slot[0],plan.vista[1])
			for tree: Array in plan.get("grove",[]):
				assert_ne(slot[0],tree[0])
		assert_eq(art.get("spans",[]).size(),sites[id].get("bridge",[]).size(),id)
		for span: float in art.get("spans",[]):
			assert_false(bridges.has(span),id)
			bridges[span] = true
			assert_true(span>=0 and span<54,id)
	assert_eq(unique.size(),62)
	assert_eq(bridges.size(),54)
