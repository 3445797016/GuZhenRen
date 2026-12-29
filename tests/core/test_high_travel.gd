extends GutTest

const Arts = preload("res://core/sim/border_arts.gd")


func _bind(p: GuPractice, id: String) -> void:
	assert_eq(p.manage("buy",id),p.ui.ok)
	assert_eq(p.manage("refine",id),p.ui.ok)


func _setup() -> VillageWalk:
	var v: VillageWalk = VillageWalk.new()
	v.pos = v.point("gate")
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	v.power = 44
	var p: GuPractice = v.practice
	p.rank = 7
	p.money = 5000
	p.beads = 6
	_bind(p,p.book.border.travel)
	assert_true(v.roads.arrive("bone"))
	assert_true(v.roads.arrive("vale"))
	return v


func _move(p: GuPractice, title: String) -> int:
	for i: int in p.book.moves.size():
		if p.book.moves[i].name==title:
			return i
	fail_test(title)
	return -1


func test_promotion_and_starvation() -> void:
	var v: VillageWalk = _setup()
	var p: GuPractice = v.practice
	var id: String = p.book.border.travel
	assert_eq(p.manage("equip",id),p.ui.ok)
	var food: int = p.bag[id].food
	p.beads = 1
	var before: Dictionary = p.snapshot()
	assert_eq(p.manage("promote",id),p.ui.immortal)
	assert_eq(p.snapshot(),before)
	p.beads = 6
	assert_eq(p.manage("promote",id),p.ui.ok)
	assert_eq(p.beads,4)
	assert_eq(p.bag[id].food,food)
	assert_eq(p.slots[0],id)
	assert_eq(p.travel_rank(),7)
	assert_eq(p.manage("promote",id),p.ui.unique)
	assert_eq(Arts.land(v,"home"),"")
	assert_eq(p.beads,3)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_eq(copy.practice.travel_rank(),7)
	var bad: Dictionary = p.snapshot()
	bad.rank = 6
	assert_false(copy.practice.restore(bad))
	assert_eq(copy.practice.travel_rank(),7)
	p.bag[id].food = 1-int(p.b.starve)
	p.tick_day()
	assert_eq(p.travel_rank(),6)
	assert_false(p.bag.has(id))


func test_higher_moves_and_blocked_targets() -> void:
	var v: VillageWalk = _setup()
	var p: GuPractice = v.practice
	var cfg: Dictionary = p.book.border
	p.rank = 8
	_bind(p,"flight_06")
	_bind(p,"sense_05")
	assert_eq(p.combine(_move(p,"翠流珠"),true),p.ui.ok)
	assert_eq(Arts.check_jump(v,"home"),cfg.ui.need_seven)
	assert_eq(p.manage("promote",cfg.travel),p.ui.ok)
	var days: int = v.roads.days
	assert_eq(Arts.land(v,"home"),"")
	assert_eq(v.roads.days,days)
	assert_eq(p.beads,2)
	assert_eq(p.mind,68)
	p.rank = 9
	assert_eq(Arts.land(v,"vale"),cfg.ui.further)
	assert_eq(p.combine(_move(p,"天地游"),true),p.ui.ok)
	assert_eq(Arts.land(v,"vale"),cfg.ui.require_era)
	v.south.progress.trench = 3
	v.south.progress.union = 3
	assert_eq(Arts.land(v,"vale"),p.ui.immortal)
	p.beads = 6
	assert_eq(Arts.land(v,"shang"),cfg.ui.seen)
	p.frozen.sense_05 = 1
	assert_eq(Arts.land(v,"vale"),p.ui.missing)
	p.frozen.clear()
	p.mind = 0
	assert_eq(Arts.land(v,"vale"),p.ui.focus)
	p.mind = 100
	assert_eq(Arts.land(v,"vale"),"")
	assert_eq(p.beads,3)
	assert_eq(p.mind,68)
	assert_eq(v.roads.days,days)


func test_live_promotion_and_interruption() -> void:
	var v: VillageWalk = _setup()
	var p: GuPractice = v.practice
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	assert_true(v.roads.arrive("bone"))
	assert_true(v.roads.arrive("home"))
	scene.set("v",v)
	add_child_autofree(scene)
	scene.call("_practice")
	var panel: Control = scene.get("book")
	panel.call("_activate","tab0")
	panel.call("_refresh",p.book.border.travel)
	await get_tree().process_frame
	await get_tree().process_frame
	var zones: Dictionary = panel.get("_zones")
	assert_true(zones.has("promote"))
	panel.call("_activate","promote")
	assert_eq(p.travel_rank(),7)
	panel.call("_activate","close")
	p.rank = 8
	_bind(p,"flight_06")
	assert_eq(p.combine(_move(p,"翠流珠"),true),p.ui.ok)
	scene.call("_regions")
	var atlas: Control = scene.get("atlas")
	atlas.call("choose","vale")
	atlas.call("_action","jump")
	assert_eq(atlas.get("_focus"),2.0)
	atlas.call("_process",1.0)
	p.bag.flight_06.food = 0
	atlas.call("_process",1.1)
	assert_eq(v.roads.at,"home")
	assert_eq(p.beads,4)
	assert_eq(p.mind,100)
	p.bag.flight_06.food = 1
	atlas.call("_action","jump")
	atlas.call("_process",2.1)
	assert_eq(v.roads.at,"vale")
	assert_eq(p.beads,2)
	assert_eq(p.mind,68)
