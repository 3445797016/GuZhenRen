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
		if v.local(id):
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
	assert_eq(art.hero.frame,8)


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
