extends GutTest


func _walk(wins: int = 0) -> VillageWalk:
	var v: VillageWalk = VillageWalk.new()
	# 固定成功序列，失败与运道差异由 test_theft.gd 覆盖。
	v.spar.theft_rng.seed = 9
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	v.pos = v.point("patrol")
	var p: GuPractice = v.practice
	p.rank = 8
	p.total = wins
	p.beads = 6
	p.mind = 100
	for id: String in p.book.moves[35].parts:
		p.call("_add",id,true)
	assert_eq(p.combine(35,true),p.ui.ok)
	assert_true(p.book.moves[35].ghost_hand)
	return v


func _start(v: VillageWalk) -> void:
	assert_true(v.spar.begin(v.world.patrol,v.rules,v.pos))
	v.spar.scale_trial(v.practice)


func test_living_loadout() -> void:
	var v: VillageWalk = _walk()
	var p: GuPractice = v.practice
	var s: VillageSpar = v.spar
	_start(v)
	assert_eq(s.loot.held,"flight_08")
	assert_gt(s.loot.pace(2.0),2.0)
	assert_eq(s.loot.impact(10,false),10)
	assert_false(p.claim_patrol("fixed_travel"))
	s.active = false
	p.total = 1
	_start(v)
	assert_eq(s.loot.held,"strength_qi")
	assert_gt(s.loot.impact(10,false),10)
	assert_eq(s.loot.impact(10,true),10)
	s.active = false
	p.total = 2
	_start(v)
	s.enemy_guard = 1
	s.advance(0.01,v.pos)
	assert_eq(s.enemy_guard,s.maximum)
	assert_eq(s.loot.recover(1,s.maximum),1)
	assert_eq(s.loot.recover(0,s.maximum),0)


func test_charge_and_support_are_independent() -> void:
	var v: VillageWalk = _walk()
	_start(v)
	var p: GuPractice = v.practice
	var s: VillageSpar = v.spar
	var raw: int = p.bag[p.book.blade].raw
	s.phase = "charge"
	assert_eq(s.invoke(v,3),p.ui.seized)
	assert_eq(p.bag[p.book.blade].raw,raw+1)
	assert_eq(s.level("stripped"),1)
	assert_eq(s.loot.held,"flight_08")
	s.invoke(v,3)
	assert_eq(s.loot.pending,"flight_08")
	assert_eq(s.loot.pace(2.0),2.0)
	assert_false(p.bag.has("flight_08"))
	s.invoke(v,3)
	assert_eq(p.beads,1)
	assert_eq(p.mind,36)
	assert_eq(p.bag.flight_08.raw,1)
	assert_eq(p.count("flight_08"),0)
	var before: Dictionary = p.snapshot()
	assert_eq(s.invoke(v,3),p.ui.no_target)
	assert_eq(p.snapshot(),before)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(before))))
	assert_eq(copy.bag.flight_08.raw,1)
	assert_false(copy.claim_patrol("flight_08"))
	copy.money = 5000
	assert_eq(copy.manage("refine","flight_08"),copy.ui.ok)
	assert_eq(copy.count("flight_08"),1)


func test_escape_no_spend_and_no_duplicate() -> void:
	var v: VillageWalk = _walk()
	_start(v)
	var p: GuPractice = v.practice
	var s: VillageSpar = v.spar
	p.beads = 2
	s.invoke(v,3)
	assert_eq(s.level("stripped"),0)
	assert_eq(s.invoke(v,3),p.ui.immortal)
	assert_eq(p.beads,0)
	assert_eq(s.channel(v,5.99),"")
	assert_eq(s.channel(v,0.02),p.book.patrol_gu.ui.escaped)
	assert_eq(s.loot.held,"flight_08")
	assert_eq(s.loot.pending,"")
	assert_false(p.bag.has("flight_08"))
	p.beads = 6
	s.invoke(v,3)
	assert_true(p.claim_patrol("flight_08"))
	assert_eq(s.invoke(v,3),p.ui.unique)
	assert_eq(p.beads,4)
	s.active = false
	assert_eq(s.loot.pending,"")
	_start(v)
	assert_eq(s.loot.held,"strength_qi")
	s.invoke(v,3)
	s.active = false
	assert_false(p.bag.has("strength_qi"))
	assert_eq(s.loot.pending,"")


func test_owned_pool_uses_mortal_fallback() -> void:
	var v: VillageWalk = _walk()
	var p: GuPractice = v.practice
	for id: String in p.book.patrol_gu.pool:
		assert_true(p.claim_patrol(id))
	_start(v)
	assert_eq(v.spar.loot.held,"light_01")
	assert_gt(v.spar.loot.impact(10,true),10)
	v.spar.invoke(v,3)
	assert_eq(v.spar.loot.pending,"")
	assert_eq(p.bag.light_01.raw,1)
	assert_eq(p.beads,4)
	assert_eq(v.spar.loot.impact(10,true),10)


func test_live_seal_button_during_cooldown() -> void:
	var v: VillageWalk = _walk()
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	scene.set("v",v)
	add_child_autofree(scene)
	scene.call("_interact")
	assert_true(v.spar.active)
	scene.call("_invoke",3)
	assert_eq(v.spar.loot.pending,"flight_08")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(scene.get("_cooldown"),0.0)
	var hud: Control = scene.get("hud")
	hud.emit_signal("invoke",3)
	assert_eq(v.practice.beads,3)
	assert_eq(v.practice.bag.flight_08.raw,1)
	assert_eq(v.spar.loot.pending,"")
	assert_gt(scene.get("_cooldown"),0.0)
