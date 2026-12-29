extends GutTest

func _walk(v: VillageWalk, id: String) -> void:
	assert_true(v.route(v.point(id)), id)
	for i: int in 1200:
		if v.trail.is_empty():
			break
		v.move(Vector2.ZERO,0.19)
		if not v.walkable(v.pos):
			fail_test(id)
			break
	assert_eq(v.nearest(),id,"当前位置 %s" % v.pos)


func test_walk_every_street_without_teleporting() -> void:
	var v: VillageWalk = VillageWalk.new()
	for id: String in v.world.places:
		if v.local(id) and v.revealed(id):
			_walk(v,id)
	_walk(v,"hall")
	v.interact()
	assert_true(v.inside)
	_walk(v,"spring")
	v.interact()
	assert_eq(int(v.power),44)
	_walk(v,"stairs")
	v.interact()
	assert_false(v.inside)


func test_full_task_and_reward_loop() -> void:
	var v: VillageWalk = VillageWalk.new()
	assert_eq(v.cast(),-1)
	for i: int in 10:
		_walk(v,v.goal())
		assert_ne(v.interact(),"")
	assert_eq(v.step,9)
	assert_eq(v.stones,11)
	assert_eq(v.goal(),"")
	for i: int in 4:
		assert_gte(v.cast(),0)
	assert_eq(v.cast(),-1)
	assert_eq(v.stones,21)
	assert_eq(int(v.power),4)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_eq(copy.stones,v.stones)
	assert_eq(copy.step,v.step)
	assert_eq(copy.seen,v.seen)


func test_collision_interrupt_and_bad_save() -> void:
	var v: VillageWalk = VillageWalk.new()
	assert_true(v.route(v.point("family")))
	v.move(Vector2.UP,12)
	assert_true(v.trail.is_empty())
	assert_gt(v.pos.y,-1.0)
	assert_true(v.walkable(v.pos))
	var data: Dictionary = v.snapshot()
	data.pos = [0,-2]
	assert_false(v.migrate_save(data))
	assert_false(v.migrate_save({}))
	assert_false(v.migrate_save(null))


func test_exploration_scene_navigation_and_skill() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate() as Node3D
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	var hud: VillageHud = scene.get("hud")
	var art: VillageArt = scene.get("art")
	var cam: Camera3D = scene.get("cam")
	assert_true(cam.current)
	assert_true(art.hero.visible)
	art.set_close_up(true)
	art.punch(Vector2.RIGHT)
	art.update_actor(v,Vector2.RIGHT*0.2,0.05)
	assert_true(art.model.visible)
	assert_false(art.hero.visible)
	assert_eq(art.model.position,art.hero.position)
	art.set_close_up(false)
	scene.call("_map")
	assert_true(hud.expanded)
	var start: Vector2 = v.pos
	scene.call("_process",0.1)
	assert_eq(v.pos,start)
	hud.navigate.emit("hall")
	assert_false(hud.expanded)
	assert_gt(v.trail.size(),0)
	for i: int in 26:
		scene.call("_process",0.05)
	assert_eq(v.nearest(),"hall")
	hud.use.emit()
	assert_true(v.inside)
	assert_eq(v.step,1)
	for i: int in 9:
		scene.set("_entrance_time",0.0)
		_walk(v,v.goal())
		hud.use.emit()
	assert_eq(v.step,9)
	assert_false(v.inside)
	hud.blade.emit()
	assert_eq(v.strikes,1)
	assert_eq(int(v.power),34)
	hud.blade.emit()
	assert_eq(v.strikes,1)
	art.update_actor(v,Vector2.ZERO,0.1)
	assert_eq(art.hero.frame,3)
	art.update_actor(v,Vector2.ZERO,0.3)
	assert_eq(art.hero.frame,2)
	assert_eq(art.hero.texture,art.HERO)
	art.update_actor(v,Vector2.UP*0.4,0.08)
	assert_eq(art.hero.texture,art.WALK)
	assert_eq(art.hero.frame,2)
	assert_eq(art.hero.texture.get_width(),1254)
	assert_eq(art.boar.texture.get_width(),521)
	v.paid = true
	v.strikes = int(v.rules.hits)
	v.relic = 4
	v.hunt = 3
	_walk(v,"tracks")
	art.update_actor(v,Vector2.ZERO,0.1)
	assert_true(art.boar.visible)
	scene.set("_cooldown",0.0)
	hud.blade.emit()
	assert_eq(v.hunt,4)
	scene.set("_cooldown",0.0)
	hud.blade.emit()
	assert_eq(v.hunt,5)


func test_exploration_scene_regions() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate() as Node3D
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	var map: Control = scene.get("atlas")
	scene.call("_regions")
	var point: Vector2 = map.call("marker","shang")
	map.call("magnify",point,2.0)
	assert_true(point.distance_to(map.call("marker","shang"))<0.1)
	map.call("_hit",point)
	assert_eq(map.get("selected"),"shang")
	map.emit_signal("depart")
	assert_false(map.visible)
	for i: int in 150:
		scene.call("_process",0.05)
	assert_eq(v.nearest(),"gate")
	assert_true(map.visible)
	map.call("_process",2.0)
	map.call("_action","leave")
	assert_eq(v.roads.at,"fork")
	assert_false(map.get("running"))
	map.call("_action","leave")
	map.emit_signal("depart")
	map.call("_process",2.0)
	assert_eq(v.roads.at,"home")
	assert_eq(v.roads.days,10)
	map.call("_action","leave")
	assert_false(map.visible)


func test_inheritance_saved_between_dig_and_open() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.step = v.world.tasks.size()
	v.strikes = int(v.rules.hits)
	_walk(v,v.world.arena.school)
	v.interact()
	assert_eq(v.destination(),"grove")
	var old: Dictionary = v.snapshot()
	old.erase("relic")
	assert_true(v.migrate_save(old))
	assert_false(v.revealed("red_soil"))
	for place: String in ["grove","grotto","red_soil"]:
		assert_eq(v.goal(),place)
		_walk(v,place)
		v.interact()
	var restored: VillageWalk = VillageWalk.new()
	assert_true(restored.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_eq(restored.relic,3)
	var invalid: Dictionary = restored.snapshot()
	invalid.relic = 3.5
	assert_false(restored.migrate_save(invalid))
	assert_eq(restored.relic,3)
	restored.interact()
	assert_eq(restored.practice.bag.strength_07.raw,1)
	assert_eq(restored.practice.count("strength_07"),0)
	assert_true(v.migrate_save(restored.snapshot()))
	v.interact()
	assert_eq(v.practice.bag.strength_07.raw,1)
	assert_eq(v.goal(),"")
	assert_eq(v.destination(),"patrol")


func test_boar_route_and_meal() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.step = v.world.tasks.size()
	v.strikes = int(v.rules.hits)
	v.paid = true
	v.relic = 4
	v.practice._add("strength_07",false)
	for place: String in ["gate","hamlet","camp","tracks"]:
		_walk(v,place)
		v.interact()
	assert_eq(v.hunt,3)
	v.power = 0
	assert_false(v.hunt_blade())
	assert_eq(v.hunt,3)
	v.power = 44
	assert_true(v.hunt_blade())
	assert_eq(int(v.power),34)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_eq(copy.hunt,4)
	assert_true(copy.hunt_blade())
	assert_false(copy.hunt_blade())
	var food: int = copy.practice.bag.strength_07.food
	assert_eq(copy.interact(),copy.world.hunt.fed)
	assert_eq(int(copy.practice.bag.strength_07.food),food+5)
	food = copy.practice.bag.strength_07.food
	copy.interact()
	assert_eq(copy.practice.bag.strength_07.food,food)
	assert_eq(copy.destination(),"patrol")
	var corrupt: Dictionary = copy.snapshot()
	corrupt.relic = 1
	assert_false(copy.migrate_save(corrupt))


func test_area_exit_before_awakening_and_reentry() -> void:
	var v: VillageWalk = VillageWalk.new()
	_walk(v,"hall")
	v.interact()
	_walk(v,"stairs")
	v.interact()
	assert_eq(v.goal(),"hall")
	_walk(v,"hall")
	v.interact()
	assert_eq(v.goal(),"spring")
	var c: VillageWalk = VillageWalk.new()
	assert_true(c.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_true(c.inside)
	_walk(c,"spring")
	c.interact()
	assert_eq(c.step,2)
	assert_eq(c.goal(),"stairs")


func test_region_roads_and_save() -> void:
	var v: VillageWalk = VillageWalk.new()
	var old: Dictionary = v.snapshot()
	old.erase("roads")
	assert_true(v.migrate_save(old))
	assert_eq(v.roads.at,"home")
	assert_true(v.roads.plan("unknown").is_empty())
	assert_eq(v.roads.duration(v.roads.plan("shang")),8)
	assert_false(v.roads.arrive("cloud"))
	for id: String in v.roads.links:
		var path: Array[String] = v.roads.plan(id)
		assert_eq(path.back(),id)
		assert_gte(v.roads.duration(path),0)
	v.pos = v.point("gate")
	assert_true(v.roads.arrive("bone"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(v.snapshot()))
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(saved))
	assert_eq(copy.roads.at,"bone")
	assert_eq(copy.roads.days,3)
	saved.roads.seen.append("unknown")
	assert_false(copy.migrate_save(saved))
	assert_eq(copy.roads.at,"bone")
	assert_true(copy.roads.arrive("home"))
	assert_eq(copy.roads.seen.size(),2)
