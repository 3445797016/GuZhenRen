extends GutTest


func _fight(yama: bool = false, sovereign: bool = false) -> VillageWalk:
	var v: VillageWalk = VillageWalk.new()
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	v.pos = v.point("patrol")
	v.power = 44
	var p: GuPractice = v.practice
	p.rank = 9 if sovereign else 8
	p.sovereign = sovereign
	p.money = 5000
	p.beads = 6
	p.mind = 100
	var move: int = 37 if yama else 35
	for id: String in p.book.moves[move].parts:
		p.call("_add",id,true)
	assert_eq(p.combine(move,true),p.ui.ok)
	assert_true(v.spar.begin(v.world.patrol,v.rules,v.pos))
	v.spar.scale_trial(p)
	v.spar.theft_rng.seed = 20
	return v


func test_identical_roll_luck_and_failures() -> void:
	var plain: VillageWalk = _fight()
	var p: GuPractice = plain.practice
	var s: VillageSpar = plain.spar
	var state: int = s.theft_rng.state
	assert_eq(s.theft_rate(p),64)
	assert_eq(s.theft_rate(p),64)
	assert_eq(s.theft_rng.state,state)
	p.beads = 1
	assert_eq(s.invoke(plain,3),p.ui.immortal)
	assert_eq(s.theft_rng.state,state)
	p.beads = 6
	assert_eq(s.invoke(plain,3),p.book.theft.ui.miss % 64)
	assert_eq(p.beads,4)
	assert_eq(p.mind,68)
	assert_eq(s.loot.held,"flight_08")
	assert_eq(s.loot.pending,"")
	assert_eq(s.level("stripped"),0)
	var lucky: VillageWalk = _fight()
	p = lucky.practice
	p.call("_add","fortune_07",true)
	p.slots[0] = "fortune_07"
	lucky.spar.invoke(lucky,0)
	assert_eq(lucky.spar.theft_rate(p),82)
	lucky.spar.invoke(lucky,3)
	assert_eq(lucky.spar.loot.pending,"flight_08")
	var marked: VillageWalk = _fight()
	marked.practice.marks.add("运",4500)
	assert_eq(marked.spar.theft_rate(marked.practice),82)
	marked.spar.status.luck = 8
	assert_eq(marked.spar.theft_rate(marked.practice),96)
	marked.spar.phase = "charge"
	assert_eq(marked.spar.theft_rate(marked.practice),100)


func test_yama_and_followup() -> void:
	var v: VillageWalk = _fight(true)
	var p: GuPractice = v.practice
	var s: VillageSpar = v.spar
	p.beads = 0
	assert_eq(s.invoke(v,3),p.book.theft.ui.start)
	assert_eq(p.soul,45)
	assert_eq(p.beads,0)
	assert_eq(p.marks.total(),0)
	assert_eq(s.theft_rate(p),80)
	assert_gt(s.level("summon"),0)
	s.channel(v,1.1)
	assert_eq(p.soul,43)
	p.beads = 6
	s.invoke(v,3)
	assert_eq(s.loot.pending,"flight_08")
	assert_eq(p.beads,4)
	assert_eq(p.move,37)
	s.invoke(v,3)
	assert_eq(p.bag.flight_08.raw,1)
	s.channel(v,5.1)
	assert_eq(s.level("yama"),0)
	assert_eq(p.soul,33)
	p.soul = 1
	p.mind = 100
	var before: Dictionary = p.snapshot()
	assert_eq(s.invoke(v,3),p.book.theft.ui.low)
	assert_eq(p.snapshot(),before)
	p.call("_add","focus_02",true)
	p.slots[0] = "focus_02"
	s.invoke(v,0)
	assert_eq(p.soul,26)


func test_armor_reduces_a_real_blow() -> void:
	var hits: Array[int] = []
	for protected: bool in [false,true]:
		var v: VillageWalk = _fight(true)
		var s: VillageSpar = v.spar
		if protected:
			s.invoke(v,3)
		s.phase = "palm"
		s.origin = v.pos-Vector2.RIGHT
		s.end = v.pos+Vector2.RIGHT
		s.timer = 0
		var initial: int = s.guard
		s.advance(0.01,v.pos)
		hits.append(initial-s.guard)
	assert_gt(hits[1],0)
	assert_lt(hits[1],hits[0])


func _capture() -> VillageWalk:
	var v: VillageWalk = _fight(false,true)
	v.spar.theft_rng.seed = 9
	v.spar.invoke(v,3)
	assert_eq(v.spar.loot.pending,"flight_08")
	v.spar.invoke(v,3)
	assert_eq(v.practice.prisoner,"flight_08")
	assert_eq(v.practice.holding_days,3)
	assert_eq(v.practice.beads,4)
	v.spar.active = false
	return v


func test_mountain_expiration_uniqueness_and_atomic_save() -> void:
	var v: VillageWalk = _capture()
	var p: GuPractice = v.practice
	assert_eq(p.manage("buy","flight_08"),p.ui.unique)
	assert_false(p.claim_patrol("flight_08"))
	assert_eq(p.count("flight_08"),0)
	p.tick_day()
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(p.snapshot()))))
	assert_eq(copy.holding_days,2)
	var before: Dictionary = copy.snapshot()
	for key: String in ["soul","prisoner","formation","holding_days","sovereign"]:
		var bad: Dictionary = p.snapshot()
		bad[key] = {"soul":-1,"prisoner":"moon_01","formation":1,"holding_days":0,"sovereign":false}[key]
		assert_false(copy.restore(bad))
		assert_eq(copy.snapshot(),before)
	copy.tick_day()
	copy.tick_day()
	assert_eq(copy.prisoner,"")
	assert_false(copy.bag.has("flight_08"))
	assert_ne(copy.mountain_news,"")
	assert_eq(copy.manage("buy","flight_08"),copy.ui.ok)
	var legacy: Dictionary = GuPractice.new().snapshot()
	for key: String in ["soul","formation","prisoner","holding_days"]:
		legacy.erase(key)
	assert_true(copy.restore(legacy))
	assert_eq(copy.soul,60)
	assert_eq(copy.build_peak(),copy.ui.missing)


func test_mountain_live_build_and_refine() -> void:
	var v: VillageWalk = _capture()
	var p: GuPractice = v.practice
	p.beads = 1
	var before: Dictionary = p.snapshot()
	assert_eq(p.build_peak(),p.ui.immortal)
	assert_eq(p.snapshot(),before)
	p.beads = 4
	v.pos = v.point("gate")
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	scene.set("v",v)
	add_child_autofree(scene)
	scene.call("_practice")
	var panel: Control = scene.get("book")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(panel.get("_zones").has("peak"))
	panel.call("_activate","peak")
	assert_true(p.formation)
	assert_eq(p.money,4940)
	assert_eq(p.beads,2)
	p.build_peak()
	assert_eq(p.beads,2)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_true(copy.practice.formation)
	assert_eq(copy.practice.prisoner,"flight_08")
	panel.call("_activate","day")
	assert_eq(p.prisoner,"")
	assert_eq(p.count("flight_08"),1)
	assert_eq(p.bag.flight_08.raw,0)
	assert_eq(p.manage("buy","flight_08"),p.ui.unique)
