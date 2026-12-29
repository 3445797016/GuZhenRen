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
