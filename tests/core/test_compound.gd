extends GutTest

const Arts = preload("res://core/sim/border_arts.gd")


func _equip(v: VillageWalk, title: String) -> Dictionary:
	var p: GuPractice = v.practice
	p.rank = 9
	p.beads = 6
	p.mind = 100
	for i: int in p.book.moves.size():
		var row: Dictionary = p.book.moves[i]
		if row.name==title:
			for id: String in row.parts:
				if p.count(id)==0:
					p.call("_add",id,true)
			assert_eq(p.combine(i,true),p.ui.ok)
			return row
	fail_test(title)
	return {}


func test_body_and_internal_loss_are_separate() -> void:
	var v: VillageWalk = VillageWalk.new()
	var p: GuPractice = v.practice
	var row: Dictionary = _equip(v,"万年剑瀑")
	var single: Dictionary = p.book.moves[2]
	p.marks.add("剑",1000)
	p.marks.add("智",1000)
	p.marks.add("火",6000)
	assert_eq(p.marks.profile(single,false).power,p.marks.factor("月",false))
	var ordinary: Dictionary = p.marks.profile(row,false)
	var free: Dictionary = p.marks.profile(row,true)
	assert_almost_eq(ordinary.power,1.2,0.001)
	assert_almost_eq(free.power,2.4,0.001)
	assert_eq(free.loss,ordinary.loss)
	p.marks.add("天",3000)
	assert_almost_eq(p.marks.profile(row,true).loss,0.25,0.001)
	assert_gt(p.marks.profile(row,true).power,free.power)
	assert_false(p.marks.pay_soul(-1))
	assert_false(p.marks.pay_soul(1))
	assert_eq(p.marks.total(),11000)
	var pearl: Dictionary = _equip(v,"翠流珠")
	assert_eq(p.marks.capacity(p.book.moves[32],true),216000)
	var limit: int = p.marks.capacity(pearl,true)
	p.marks.add("炼",1000)
	assert_gt(p.marks.capacity(pearl,true),limit)


func _battle(v: VillageWalk) -> void:
	v.pos = v.point("yard")
	assert_true(v.spar.begin(v.world.arena,v.rules,v.pos))
	v.facing = Vector2.RIGHT
	v.spar.rival = v.pos+Vector2.RIGHT
	v.spar.enemy_guard = 100000


func test_soul_cost_preflight_and_snapshot() -> void:
	var v: VillageWalk = VillageWalk.new()
	var p: GuPractice = v.practice
	var row: Dictionary = _equip(v,"万剑鬼蛟")
	_battle(v)
	p.sovereign = true
	p.marks.add("魂",3999)
	var before: Dictionary = p.snapshot()
	assert_eq(v.spar.invoke(v,3),p.marks.cfg.ui.short_soul % 4000)
	assert_eq(before,p.snapshot())
	assert_eq(v.spar.enemy_guard,100000)
	p.marks.add("天",3000)
	p.beads = 0
	before = p.snapshot()
	assert_eq(v.spar.invoke(v,3),p.ui.immortal)
	assert_eq(before,p.snapshot())
	p.beads = 6
	var info: Dictionary = p.marks.profile(row,true)
	assert_eq(info.cost,2000)
	v.spar.invoke(v,3)
	assert_eq(p.marks.counts["魂"],1999)
	assert_eq(p.beads,4)
	assert_eq(p.mind,68)
	assert_eq(100000-v.spar.enemy_guard,roundi(5*p.b.drain*info.power))
	assert_true(p.restore(JSON.parse_string(JSON.stringify(p.snapshot()))))
	assert_eq(p.marks.counts["魂"],1999)


func test_wall_and_disarm() -> void:
	var v: VillageWalk = VillageWalk.new()
	var p: GuPractice = v.practice
	var row: Dictionary = _equip(v,"万剑鬼蛟")
	var wall: Arts = Arts.new()
	assert_true(v.south.enter("miasma"))
	v.south.pos = Vector2.ZERO
	var before: Dictionary = p.snapshot()
	assert_eq(wall.cast(v,3),p.marks.cfg.ui.short_soul % 4000)
	assert_eq(p.snapshot(),before)
	p.marks.add("魂",4000)
	var info: Dictionary = p.marks.profile(row,false)
	wall.cast(v,3)
	assert_eq(p.marks.counts["魂"],0)
	assert_almost_eq(wall.boost,p.book.border.boost*1.5*info.power,0.001)
	assert_gt(p.shock,0)
	_equip(v,"大盗鬼手")
	_battle(v)
	v.spar.patrol = true
	var stock: int = p.bag[p.book.blade].raw
	assert_eq(v.spar.invoke(v,3),p.ui.seized)
	assert_eq(p.bag[p.book.blade].raw,stock+1)
	assert_eq(v.spar.level("stripped"),1)
	before = p.snapshot()
	assert_eq(v.spar.invoke(v,3),p.ui.no_target)
	assert_eq(p.snapshot(),before)


func test_aim_summon_and_real_panel() -> void:
	var v: VillageWalk = VillageWalk.new()
	var p: GuPractice = v.practice
	_equip(v,"万年剑瀑")
	_battle(v)
	v.facing = Vector2.LEFT
	v.spar.invoke(v,3)
	assert_eq(v.spar.effect,"miss")
	assert_eq(v.spar.dot,0.0)
	v.facing = Vector2.RIGHT
	v.spar.invoke(v,3)
	assert_gt(v.spar.dot,0.0)
	_equip(v,"万蛟")
	v.spar.invoke(v,3)
	assert_gt(v.spar.level("summon"),0)
	assert_gt(v.spar.level("decoy"),0)
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	scene.set("v",v)
	v.spar.active = false
	v.pos = v.point("gate")
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	add_child_autofree(scene)
	scene.call("_practice")
	var panel: Control = scene.get("book")
	panel.call("_activate","tab3")
	panel.call("_activate","row36")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(panel.get("index"),36)
	assert_true(panel.get("_zones").has("combine"))
	panel.call("_activate","close")
	_battle(v)
	for title: String in ["万年剑瀑","万蛟","大盗鬼手","万剑鬼蛟"]:
		_equip(v,title)
		p.marks.add("魂",4000)
		scene.set("_cooldown",0.0)
		scene.call("_invoke",3)
		assert_eq(p.beads,4)
		await get_tree().process_frame
