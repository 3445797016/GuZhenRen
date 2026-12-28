extends GutTest

const Arts = preload("res://core/sim/border_arts.gd")


func _immortal() -> VillageWalk:
	var v: VillageWalk = VillageWalk.new()
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	v.pos = v.point("gate")
	v.power = 44
	var p: GuPractice = v.practice
	p.rank = 6
	p.money = 5000
	p.beads = 6
	v.roads.rank = p.rank
	assert_true(v.south.enter("miasma"))
	v.south.pos = Vector2.ZERO
	return v


func _bind(p: GuPractice, id: String) -> void:
	assert_eq(p.manage("buy",id),p.ui.ok)
	assert_eq(p.manage("refine",id),p.ui.ok)


func test_shock_and_recovery() -> void:
	var v: VillageWalk = _immortal()
	var p: GuPractice = v.practice
	var a: Arts = Arts.new()
	_bind(p,"flight_08")
	assert_eq(p.manage("equip","flight_08"),p.ui.ok)
	assert_true(a.inside(v))
	p.beads = 0
	assert_eq(a.cast(v,0),p.ui.immortal)
	assert_eq(p.shock,0)
	p.beads = 6
	a.cast(v,0)
	var first: int = p.shock
	assert_gt(first,0)
	assert_eq(p.beads,5)
	assert_eq(a.cast(v,0),p.book.border.ui.busy)
	assert_eq(p.shock,first)
	assert_gt(a.tick(v,1,true),1.0)
	assert_eq(p.shock,first)
	a.cast(v,0)
	a.tick(v,1,true)
	var mind: int = p.mind
	assert_eq(a.cast(v,0),p.book.border.ui.hurt)
	assert_eq(p.shock,int(p.book.border.limit))
	assert_lt(v.power,44.0)
	assert_lt(p.mind,mind)
	assert_lt(a.tick(v,0.1,true),1.0)
	assert_eq(a.cast(v,0),p.book.border.ui.stop)
	assert_eq(p.beads,3)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(p.snapshot()))))
	assert_eq(copy.shock,p.shock)
	v.south.pos = Vector2(0,6)
	assert_false(a.inside(v))
	a.tick(v,12,true)
	assert_eq(p.shock,0)
	a.cast(v,0)
	assert_eq(p.shock,0)
	p.tick_day()
	assert_eq(p.shock,0)


func test_move_mortal_and_thin_wall() -> void:
	var v: VillageWalk = _immortal()
	var p: GuPractice = v.practice
	var a: Arts = Arts.new()
	assert_eq(p.manage("equip",p.book.blade),p.ui.ok)
	p.rank = 1
	a.cast(v,0)
	assert_eq(p.shock,0)
	a.tick(v,2,true)
	p.rank = 6
	a.cast(v,0)
	var single: int = p.shock
	assert_gt(single,0)
	a.tick(v,2,true)
	assert_eq(a.cast(v,3),p.ui.noitem)
	assert_eq(p.shock,single)
	var idx: int = 0
	while p.book.moves[idx].name!="万我":
		idx += 1
	for id: String in p.book.moves[idx].parts:
		for n: int in int(p.book.moves[idx].parts[id]):
			_bind(p,id)
	assert_eq(p.combine(idx,true),p.ui.ok)
	v.south.progress.trench = 3
	a.cast(v,3)
	var thin: int = p.shock-single
	assert_gt(thin,0)
	assert_eq(p.beads,5)
	assert_eq(p.mind,100-int(p.b.mind_cost))
	v.south.progress.erase("trench")
	a.tick(v,3,false)
	p.shock = 0
	a.cast(v,3)
	assert_gt(p.shock,thin)
	assert_gt(p.shock,single)
	p.shock = 0
	p.rank = 9
	_bind(p,p.book.border.fetus)
	assert_eq(Arts.transform(v),"")
	a.tick(v,3,false)
	a.cast(v,3)
	assert_eq(p.shock,0)
	assert_eq(p.beads,2)


func test_map_jump_cancel_and_cost() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	var v: VillageWalk = _immortal()
	scene.set("v",v)
	add_child_autofree(scene)
	var atlas: Control = scene.get("atlas")
	var p: GuPractice = v.practice
	var id: String = p.book.border.travel
	_bind(p,id)
	assert_eq(Arts.land(v,"vale"),p.book.border.ui.seen)
	for dest: String in ["bone","vale"]:
		assert_true(v.roads.arrive(dest))
	scene.call("_regions")
	atlas.call("choose","home")
	var days: int = v.roads.days
	await get_tree().process_frame
	await get_tree().process_frame
	var buttons: Dictionary = atlas.get("_buttons")
	assert_true(buttons.has("jump"))
	atlas.call("_hit",buttons.jump.get_center())
	atlas.call("_process",1.0)
	atlas.call("_action","leave")
	assert_eq(p.beads,6)
	assert_eq(v.roads.at,"vale")
	assert_eq(atlas.get("_focus"),0.0)
	atlas.call("_action","jump")
	atlas.call("_process",2.9)
	assert_eq(v.roads.at,"vale")
	atlas.call("_process",0.2)
	assert_eq(v.roads.at,"home")
	assert_eq(p.beads,5)
	assert_eq(v.roads.days,days)
	p.rank = 7
	assert_eq(Arts.land(v,"vale"),p.book.border.ui.heavy)
	p.rank = 6
	p.bag[id].food = 0
	assert_eq(Arts.land(v,"vale"),p.ui.missing)
	assert_eq(p.manage("feed",id),p.ui.ok)
	assert_eq(p.beads,4)
	assert_eq(p.bag[id].food,2190)
	assert_true(VillageWalk.new().migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))


func test_sovereign_confirmation_and_old_save() -> void:
	var v: VillageWalk = _immortal()
	var p: GuPractice = v.practice
	var old: Dictionary = p.snapshot()
	old.erase("sovereign")
	old.erase("shock")
	assert_true(p.restore(old))
	assert_false(p.sovereign)
	p.rank = 9
	v.roads.rank = 9
	var id: String = p.book.border.fetus
	_bind(p,id)
	p.shock = 70
	var map: Control = preload("res://scenes/village/five_map.gd").new()
	add_child_autofree(map)
	map.set("walk",v)
	map.call("open",v.roads)
	map.call("choose","vale")
	map.call("_action","body")
	assert_false(p.sovereign)
	assert_gt(v.roads.delay("bone","vale"),0)
	map.call("_action","body")
	assert_true(p.sovereign)
	assert_false(p.bag.has(id))
	assert_eq(p.shock,0)
	assert_eq(p.beads,5)
	assert_eq(v.roads.delay("bone","vale"),0)
	assert_eq(v.roads.pace(1.0),1.0)
	assert_eq(p.manage("buy",id),p.ui.unique)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_true(copy.roads.sovereign)
	var bad: Dictionary = p.snapshot()
	bad.shock = 101
	assert_false(copy.practice.restore(bad))
	assert_true(copy.practice.sovereign)


func test_wall_keys_and_touch() -> void:
	var v: VillageWalk = _immortal()
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	scene.set("v",v)
	_bind(v.practice,"flight_08")
	v.practice.manage("equip","flight_08")
	assert_true(v.roads.arrive("bone"))
	add_child_autofree(scene)
	var map: Control = scene.get("atlas")
	map.call("select_layer","miasma")
	map.call("_action","go")
	var stage: Node3D = scene.get("excursion")
	assert_not_null(stage)
	v.south.pos = Vector2.ZERO
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_1
	scene.call("_unhandled_input",key)
	assert_gt(v.practice.shock,0)
	assert_eq(v.practice.beads,5)
	for frame: int in 12:
		stage.call("tick",Vector2.ZERO,0.0,0.08)
	await get_tree().process_frame
	await get_tree().process_frame
	var buttons: Dictionary = stage.get("_buttons")
	assert_true(buttons.has("cast_0"))
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = buttons.cast_0.get_center()
	scene.call("_unhandled_input",tap)
	assert_eq(v.practice.beads,4)
	var saved: VillageWalk = VillageWalk.new()
	assert_true(saved.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_eq(saved.practice.shock,v.practice.shock)
