extends GutTest

var p: GuPractice

func before_each() -> void:
	p = GuPractice.new()


func test_full_atlas_and_food() -> void:
	var atlas: GuAtlas = GuAtlas.new()
	assert_true(atlas.build(VillageWalk.new().world.places))
	for entry: Dictionary in atlas.entries:
		assert_true(p.ids.has(entry.title),entry.title)
	var id: String = p.ids["月光蛊"]
	assert_eq(p.manage("equip",id),p.ui.ok)
	for i: int in int(p.b.grain):
		p.tick_day(false)
	assert_eq(p.count(id),0)
	assert_eq(p.manage("feed",id),p.ui.ok)
	assert_eq(p.count(id),1)
	for i: int in int(p.b.grain+p.b.starve):
		p.tick_day()
	assert_false(p.bag.has(id))
	assert_eq(p.slots[0],"")


func test_all_formulas_and_combos() -> void:
	for killer: bool in [true,false]:
		var table: Array = p.book.moves if killer else p.book.recipes
		for i: int in table.size():
			p = GuPractice.new()
			p.rank = 9
			p.money = 9999
			p.beads = 1
			p.bag.clear()
			var before: Dictionary = p.snapshot()
			assert_eq(p.combine(i,killer),p.ui.missing)
			assert_eq(before,p.snapshot())
			var row: Dictionary = table[i]
			for id: String in row.parts:
				for j: int in int(row.parts[id]):
					assert_eq(p.manage("buy",id),p.ui.ok)
					assert_eq(p.manage("refine",id),p.ui.ok)
			assert_true(p.meets(row.parts))
			assert_eq(p.combine(i,killer),p.ui.ok)
			assert_eq(p.meets(row.parts),killer or row.has("catalyst"))
			if not killer:
				assert_eq(p.count(row.out),int(row.get("quantity",1)))


func test_realms_save_and_rank_gate() -> void:
	assert_ne(p.manage("buy",p.ids["春秋蝉"]),p.ui.ok)
	var walk: VillageWalk = _inner_walk()
	p.money = 9999
	for i: int in 40:
		if p.crystal():
			walk.power = 44
			walk.wash()
			for pulse: int in 8:
				if not p.crystal():
					break
				walk.wash(true)
			assert_eq(p.stage,0)
		elif p.train()==p.ui.condition:
			p.reward()
		if p.rank==9:
			break
	assert_eq(p.rank,9)
	assert_eq(p.train(),p.ui.end)
	var id: String = p.ids["春秋蝉"]
	assert_eq(p.manage("buy",id),p.ui.ok)
	assert_eq(p.manage("buy",id),p.ui.unique)
	p.manage("refine",id)
	p.manage("equip",id)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(p.snapshot()))))
	assert_eq(copy.snapshot(),p.snapshot())
	var invalid: Dictionary = p.snapshot()
	invalid.bag[id].raw = -1
	assert_false(copy.restore(invalid))
	assert_eq(copy.snapshot(),p.snapshot())


func test_every_gu_and_move_can_resolve_in_a_real_match() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.pos = v.point("yard")
	v.facing = Vector2.UP
	v.step = int(v.world.abilities.trial)
	v.strikes = 3
	v.practice = p
	p.rank = 9
	p.money = 900000
	p.bag.clear()
	for id: String in p.items:
		p.rank = p.items[id].rank
		assert_eq(p.manage("buy",id),p.ui.ok)
		assert_eq(p.manage("refine",id),p.ui.ok)
		if p.items[id].effect=="relic":
			p.stage = 0
			p.train(true)
			assert_eq(p.stage,1)
			continue
		if p.items[id].get("passive",false):
			assert_eq(p.manage("equip",id),p.ui.sloterr)
			continue
		p.stage = 0
		p.years = 1
		assert_eq(p.manage("equip",id),p.ui.ok)
		v.spar.active = false
		v.pos = v.point("yard")
		v.facing = Vector2.UP
		v.spar.begin(v.world.arena,v.rules,v.pos)
		if p.items[id].get("close",false) or p.items[id].get("swap",false):
			v.spar.rival = v.pos+Vector2.UP*0.5
		if p.items[id].get("extract",false):
			v.spar.status.chain = 2
		if p.items[id].get("predict",false):
			v.spar.status.luck = 1
		v.power = 44
		v.middle = 0
		p.beads = 6
		if p.items[id].get("outside",false):
			assert_eq(v.spar.invoke(v,0),p.ui.fieldonly)
			assert_eq(v.power,44.0)
			continue
		v.spar.invoke(v,0)
		assert_eq(v.spar.effect,p.items[id].effect,id)
	p.rank = 9
	for key: String in p.items:
		if p.count(key)==0:
			p.call("_add",key,true)
	p.marks.add(p.marks.cfg.soul,4000)
	for i: int in p.book.moves.size():
		for part: String in p.book.moves[i].parts:
			for j: int in maxi(0,int(p.book.moves[i].parts[part])-p.count(part)):
				p.call("_add",part,true)
		assert_eq(p.combine(i,true),p.ui.ok)
		v.spar.active = false
		v.pos = v.point("yard")
		v.facing = Vector2.UP
		v.spar.begin(v.world.arena,v.rules,v.pos)
		p.beads = 6
		p.mind = 100
		v.power = 44
		if p.book.moves[i].get("outside",false):
			assert_eq(v.spar.invoke(v,3),p.ui.fieldonly)
			assert_eq(v.power,44.0)
			assert_eq(p.mind,100)
			continue
		v.spar.invoke(v,3)
		assert_eq(v.spar.effect,p.book.moves[i].effect)


func test_upgrade_damage_and_no_overspending() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.pos = v.point("yard")
	v.facing = Vector2.UP
	v.practice = p
	v.spar.begin(v.world.arena,v.rules,v.pos)
	p.rank = 2
	var id: String = p.ids["月芒蛊"]
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	v.power = 10
	v.spar.invoke(v,0)
	assert_eq(v.spar.enemy_guard,22)
	assert_eq(v.spar.invoke(v,0),p.ui.power)
	assert_eq(v.spar.enemy_guard,22)
	var save: Dictionary = v.snapshot()
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(save))))
	assert_eq(copy.practice.snapshot(),p.snapshot())


func test_market_from_empty_query_to_live_killer() -> void:
	var scene: Node3D = load("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	var v: VillageWalk = scene.get("v")
	v.step = 9
	v.strikes = 3
	v.power = 44.0
	v.stones = 21
	v.pos = v.point("yard")
	v.facing = Vector2.UP
	add_child_autofree(scene)
	var panel: PracticeBook = scene.get("book")
	scene.call("_practice")
	assert_true(panel.mode)
	assert_eq(panel.tab,1)
	panel.call("_activate","tab0")
	assert_eq(panel.rows.size(),v.practice.items.size())
	panel.call("_activate","tab2")
	panel.call("_activate","part"+str(v.practice.ids["小光蛊"]))
	for key: String in ["buy","refine","slot0","tab3","row2","combine","close"]:
		panel.call("_activate",key)
	assert_eq(v.practice.move,2)
	scene.call("_action","spar")
	scene.call("_invoke",3)
	assert_eq(v.spar.enemy_guard,22)
	assert_eq(v.practice.mind,68)
	assert_eq(v.power,6.0) # 炼化 20，杀招 18


func test_resistance_cost_and_hungry_move() -> void:
	var id: String = p.ids["小光蛊"]
	var same: int = p.resistance(id)
	p.rank = 2
	assert_lt(p.resistance(id),same)
	p.rank = 1
	p.manage("buy",id)
	p.reserve = 0
	p.money = 0
	assert_eq(p.manage("refine",id),p.ui.short)
	assert_eq(p.bag[id].raw,1)
	p.money = p.price("refine",id)
	assert_eq(p.manage("refine",id),p.ui.ok)
	assert_eq(p.money,0)
	p.combine(2,true)
	for i: int in int(p.b.grain):
		p.tick_day()
	assert_false(p.meets(p.book.moves[p.move].parts))
	assert_eq(p.reserve,44)


func test_exact_rations_for_wine_and_moonlight() -> void:
	for name_text: String in ["酒虫","月光蛊"]:
		var id: String = p.ids[name_text]
		var prior: int = p.bag[id].food
		var money: int = p.money
		p.manage("feed",id)
		assert_eq(money-p.money,2)
		assert_eq(p.bag[id].food-prior,4 if name_text=="酒虫" else 5)


func test_patrol_uses_mainline_inventory_and_clock() -> void:
	var scene: Node3D = load("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	var v: VillageWalk = scene.get("v")
	v.step = 9
	v.strikes = 3
	v.power = 44
	v.pos = v.point("patrol")
	add_child_autofree(scene)
	scene.call("_interact")
	assert_true(v.spar.active)
	assert_true(v.spar.patrol)
	v.practice.grow_leaf()
	v.practice.grow_leaf()
	v.practice.manage("equip",v.practice.book.leaf,0)
	v.spar.guard = 1
	v.spar.invoke(v,0)
	assert_gt(v.spar.guard,1)
	assert_eq(v.practice.count(v.practice.book.leaf),1)
	assert_eq(v.spar.invoke(v,0),v.practice.ui.leaf_wait)
	assert_eq(v.power,34.0)
	v.spar.active = false
	v.stones = 7
	v.practice.reward()
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(v.snapshot()))
	assert_eq(copy.stones,7+int(v.practice.b.reward))
	assert_eq(copy.practice.leaf_until,v.hours+1.0)
	var food: int = copy.practice.bag[copy.practice.book.blade].food
	copy.call("_elapse",24.0)
	assert_eq(copy.practice.bag[copy.practice.book.blade].food,food-1)


func test_lifespan_and_seal_have_distinct_consequences() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.step = 9
	v.power = 44
	v.practice = p
	p.rank = 4
	p.money = 3000
	for title: String in ["十年寿蛊","月影蛊"]:
		var id: String = p.ids[title]
		p.manage("buy",id)
		p.manage("refine",id)
		p.manage("equip",id,0)
		if title=="十年寿蛊":
			v.explore(0)
			assert_eq(p.count(id),0)
			assert_eq(p.years,10)
		else:
			v.pos = v.point("patrol")
			v.spar.begin(v.world.patrol,v.rules,v.pos)
			v.spar.invoke(v,0)
			assert_eq(v.spar.energy,0)
			assert_eq(v.spar.phase,"idle")


func test_blood_swarm_feed_split_and_famine() -> void:
	var id: String = p.book.blood
	p.rank = 5
	p.manage("buy",id)
	p.manage("refine",id)
	assert_eq(p.manage("feed",id),p.ui.ok)
	assert_eq(p.count(id),2)
	assert_eq(p.manage("feed",id),p.ui.blood)
	var restored: GuPractice = GuPractice.new()
	assert_true(restored.restore(p.snapshot()))
	assert_eq(restored.manage("feed",id),p.ui.blood)
	restored.bag[id].food = 1
	restored.tick_day(false)
	assert_eq(restored.count(id),1)


func test_distinct_actions_and_food() -> void:
	var programs: Dictionary = {}
	for id: String in p.items:
		var item: Dictionary = p.items[id]
		if item.has("actions"):
			var code: String = JSON.stringify(item.actions)
			assert_false(programs.has(code),id)
			programs[code] = id
		else:
			assert_true(item.effect in ["moon","far","arc","moonpower","light","wine","relic"] or item.get("passive",false),id)
	assert_eq(int(p.items[p.ids["玉皮蛊"]].days),10)
	assert_eq(p.items[p.ids["螺旋骨枪蛊"]].food,"奶水")


func test_permanent_strength_and_patrol_reset() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.pos = v.point("patrol")
	var id: String = p.ids["白豕蛊"]
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	v.spar.begin(v.world.patrol,v.rules,v.pos)
	v.power = 44
	v.spar.invoke(v,0)
	assert_eq(v.spar.muscle,1)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(p.snapshot()))))
	v.spar.active = false
	v.spar.begin(v.world.patrol,v.rules,v.pos)
	v.spar.scale_trial(copy)
	assert_eq(v.spar.muscle,1)


func test_seal_and_stone_aperture() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.step = 9
	v.strikes = 3
	v.power = 44
	p.rank = 4
	p.money = 300
	var id: String = p.ids["皓珠蛊"]
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	p.manage("equip",p.book.blade,1)
	var food: int = p.bag[p.book.blade].food
	assert_eq(v.explore(0),p.ui.frozen)
	p.tick_day(false)
	assert_eq(p.bag[p.book.blade].food,food)
	assert_eq(p.count(p.book.blade),0)
	assert_eq(v.explore(1),p.ui.release)
	id = p.ids["石窍蛊"]
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	assert_eq(v.explore(0),p.ui.stone)
	assert_false(p.stone)
	v.explore(0)
	assert_true(p.stone)
	assert_eq(p.stage,3)
	assert_eq(p.train(),p.ui.stone_lock)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(v.snapshot()))
	assert_eq(copy.cultivate("rest"),"stone_locked")
	var before: float = copy.power
	copy.advance(2)
	assert_eq(copy.power,before)


func test_wisdom_needs_a_real_lifespan_gu() -> void:
	p.rank = 9
	p.money = 900
	var wisdom: String = p.ids["智慧蛊"]
	p.manage("buy",wisdom)
	var before: Dictionary = p.snapshot()
	assert_eq(p.manage("feed",wisdom),p.ui.need_life)
	assert_eq(p.snapshot(),before)
	for title: String in ["百年寿蛊","十年寿蛊"]:
		var id: String = p.ids[title]
		p.manage("buy",id)
		p.manage("refine",id)
	var cost: int = p.money
	assert_eq(p.lifespan_meal(),p.ids["十年寿蛊"])
	assert_eq(p.manage("feed",wisdom),p.ui.ok)
	assert_eq(p.lifespan_meal(),p.ids["百年寿蛊"])
	assert_eq(p.count(p.ids["十年寿蛊"]),0)
	assert_eq(p.count(p.ids["百年寿蛊"]),1)
	assert_eq(p.money,cost)
	assert_eq(p.years,0)


func test_lotus_and_sunlight_with_freeze() -> void:
	p.rank = 3
	p.money = 500
	var grass: String = p.ids["九叶生机草"]
	for id: String in [grass,p.book.lotus]:
		p.manage("buy",id)
		p.manage("refine",id)
	p.frozen[grass] = 1
	p.frozen[p.book.lotus] = 1
	var before: int = p.money
	p.tick_day(false)
	assert_eq(p.count(grass),1)
	assert_eq(p.money,before)
	p.tick_day(false)
	assert_gt(p.money,before)
	assert_eq(p.manage("feed",grass),p.ui.auto)
	assert_eq(int(p.items[p.ids["白玉蛊"]].days),20)


func test_fixed_tunnel_cost_and_round_trip() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.step = 9
	v.strikes = 3
	v.power = 44
	p.rank = 5
	p.money = 10000
	var id: String = p.book.tunnel
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	assert_eq(p.price("feed",id),3835)
	p.manage("feed",id)
	assert_eq(p.annual_days,7)
	v.pos = v.point("patrol")
	assert_eq(v.explore(0),p.ui.tunnel_first)
	assert_eq(v.explore(0),p.ui.tunnel_near)
	v.pos = v.point("academy")
	assert_eq(v.explore(0),p.ui.tunnel_set)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	var before: int = copy.stones
	copy.explore(0)
	assert_eq(copy.pos,v.point("patrol"))
	assert_eq(copy.stones,before-30)
	var bad: Dictionary = copy.snapshot()
	bad.practice.gates[0] = "spring"
	assert_false(copy.migrate_save(bad))


func test_seizure_requires_uninterrupted_patrol_channel() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	p.rank = 2
	p.money = 200
	v.pos = v.point("patrol")
	v.power = 44
	var id: String = p.ids["强取蛊"]
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	v.spar.begin(v.world.patrol,v.rules,v.pos)
	assert_eq(v.spar.invoke(v,0),p.ui.pending)
	v.spar.phase = "charge"
	v.spar.timer = 0.01
	v.spar.origin = v.pos
	v.spar.end = v.pos+Vector2.UP
	assert_eq(v.advance(0.1),p.ui.break_seize)
	assert_eq(p.bag[p.book.blade].raw,0)
	v.spar.timer = 5
	v.spar.invoke(v,0)
	assert_eq(v.advance(3.01),p.ui.seized)
	assert_eq(p.bag[p.book.blade].raw,1)
	assert_eq(v.spar.energy,0)
	assert_eq(v.spar.invoke(v,0),p.ui.no_target)


func test_dual_fire_dragon_requires_full_set() -> void:
	p.rank = 4
	p.money = 500
	var i: int = -1
	for index: int in p.book.moves.size():
		if p.book.moves[index].name=="火海双蛟杀":
			i = index
	assert_true(i>=0)
	var snake: String = p.ids["火蛇蛊"]
	var claw: String = p.ids["火爪蛊"]
	for part: String in [snake,snake,claw,claw,claw]:
		p.manage("buy",part)
		p.manage("refine",part)
	assert_eq(p.combine(i,true),p.ui.missing)
	p.manage("buy",claw)
	p.manage("refine",claw)
	assert_eq(p.combine(i,true),p.ui.ok)
	assert_eq(p.count(claw),4)


func test_hungry_butterfly_returns_to_unrefined_liquor() -> void:
	p.rank = 3
	p.money = 200
	var id: String = p.book.butterfly
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	p.bag[id].food = 1-int(p.b.starve)
	p.tick_day(false)
	assert_eq(p.slots[0],"")
	assert_false(p.bag.has(id))
	assert_eq(p.bag[p.book.liquor].raw,1)


func test_pair_wheel_and_landscape_sources() -> void:
	p.rank = 6
	p.money = 600
	var pair: String = p.ids["阴阳转生蛊"]
	var wheel: String = p.ids["战骨车轮"]
	assert_eq(p.items[wheel].food,"战场白骨")
	assert_eq(p.items[p.ids["江如故"]].rank,5)
	assert_eq(p.items[p.ids["山如故"]].rank,5)
	p.manage("buy",pair)
	p.manage("refine",pair)
	for i: int in 12:
		p.tick_day(false)
	assert_eq(p.count(pair),1)
	assert_eq(p.manage("feed",pair),p.ui.auto)
	assert_true(p.restore(p.snapshot()))
	assert_eq(p.count(pair),1)


func test_wheel_repair_and_star_armor() -> void:
	var v: VillageWalk = VillageWalk.new()
	p = v.practice
	p.rank = 6
	p.money = 900
	for title: String in ["战骨车轮","鬼火蛊","骨竹蛊"]:
		var id: String = p.ids[title]
		p.manage("buy",id)
		p.manage("refine",id)
		p.manage("equip",id,p.slots.find(""))
	v.pos = v.point("yard")
	v.facing = Vector2.UP
	v.power = 44
	var s: VillageSpar = v.spar
	s.begin(v.world.arena,v.rules,v.pos)
	s.rival = v.pos+Vector2.DOWN*7
	assert_eq(s.invoke(v,0),p.ui.wheel_miss)
	v.power = 44
	assert_eq(s.invoke(v,0),p.ui.cracked)
	assert_eq(v.power,44.0)
	s.invoke(v,1)
	assert_eq(s.level("cracked"),0)
	assert_eq(p.count(p.ids["骨竹蛊"]),0)
	assert_eq(p.count(p.ids["鬼火蛊"]),1)
	for i: int in p.book.moves.size():
		var row: Dictionary = p.book.moves[i]
		if row.name!="灿烂星甲":
			continue
		for id: String in row.parts:
			for j: int in int(row.parts[id]):
				p.call("_add",id,true)
		assert_eq(p.combine(i,true),p.ui.ok)
		s.invoke(v,3)
		assert_gt(s.shield,0)
		assert_gt(s.armor,0)
		return
	assert_true(false,"缺少灿烂星甲")



func test_old_wolf_smoke_and_material_slots() -> void:
	var saved: Dictionary = p.snapshot()
	var smoke: String = p.ids["狼烟蛊"]
	var bamboo: String = p.ids["骨竹蛊"]
	for key: String in [smoke,bamboo]:
		saved.bag[key] = {"raw":0,"bound":1,"food":1}
	saved.slots = [smoke,bamboo,""]
	assert_true(p.restore(saved))
	assert_eq(p.slots,["","",""])
	assert_eq(p.count(smoke),1)
	assert_eq(p.count(bamboo),1)
	assert_eq(p.manage("feed",smoke),p.ui.ok)
	assert_ne(p.manage("equip",smoke),p.ui.ok)
	p.rank = 4
	assert_eq(p.manage("equip",smoke),p.ui.ok)


func test_star_rain_requires_crop_and_grows_for_three_days() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	v.power = 44
	p.rank = 5
	var index: int = -1
	for j: int in p.book.moves.size():
		if p.book.moves[j].name=="春星雨":
			index = j
	assert_true(index>=0)
	if index<0:
		return
	var parts: Dictionary = p.book.moves[index].parts
	for id: String in parts:
		for j: int in int(parts[id]):
			p.call("_add",id,true)
	assert_eq(p.combine(index,true),p.ui.ok)
	assert_eq(v.explore(3),p.ui.no_grass)
	assert_eq(v.power,44.0)
	p.call("_add",p.ids["九叶生机草"],true)
	assert_eq(v.explore(3),p.ui.raining)
	assert_eq(v.explore(3),p.ui.rain_busy)
	assert_eq(v.power,44.0-p.b.move_cost)
	assert_eq(p.mind,int(p.b.mind-p.b.mind_cost))
	var restored: GuPractice = GuPractice.new()
	assert_true(restored.restore(p.snapshot()))
	for i: int in 4:
		restored.tick_day(false)
	assert_eq(restored.count(p.book.leaf),3)
	var invalid: Dictionary = restored.snapshot()
	invalid.rain_days = 4
	assert_false(restored.restore(invalid))


func test_short_lived_gu_do_not_buy_rations() -> void:
	p.rank = 5
	p.money = 900
	for title: String in ["言而无信蛊","胆识蛊"]:
		var id: String = p.ids[title]
		assert_eq(p.manage("buy",id),p.ui.ok)
		assert_eq(p.manage("refine",id),p.ui.ok)
		var before: Dictionary = p.snapshot()
		assert_eq(p.manage("feed",id),p.ui.special_storage)
		assert_eq(before,p.snapshot())
	p.tick_day(false)
	assert_false(p.bag.has(p.ids["言而无信蛊"]))
	assert_eq(p.count(p.ids["胆识蛊"]),1)


func test_iron_chain_then_extraction() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	p.rank = 5
	p.money = 900
	for title: String in ["镇魔铁索蛊","釜底抽薪蛊"]:
		var id: String = p.ids[title]
		p.manage("buy",id)
		p.manage("refine",id)
		p.manage("equip",id,p.slots.find(""))
	v.pos = v.point("yard")
	v.power = 44
	var s: VillageSpar = v.spar
	s.begin(v.world.arena,v.rules,v.pos)
	assert_eq(s.invoke(v,1),p.ui.chain_first)
	assert_eq(v.power,44.0)
	s.invoke(v,0)
	assert_gt(s.level("chain"),0)
	s.invoke(v,1)
	assert_eq(s.level("stripped"),1)
	assert_eq(s.energy,0)
	assert_eq(s.invoke(v,1),p.ui.no_target)



func test_ten_breaths_survive_save_but_cannot_be_refreshed() -> void:
	p.rank = 4
	var id: String = p.ids["言而无信蛊"]
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	assert_false(p.advance_breaths(7.5))
	assert_eq(p.manage("buy",id),p.ui.brief_full)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(p.snapshot()))
	assert_eq(copy.breaths,2.5)
	assert_false(copy.advance_breaths(2))
	assert_true(copy.advance_breaths(0.5))
	assert_eq(copy.slots[0],"")
	assert_false(copy.bag.has(id))


func test_frog_carries_stones_across_save() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	p.rank = 3
	p.manage("buy",p.book.frog)
	p.manage("refine",p.book.frog)
	p.manage("equip",p.book.frog)
	v.power = 44
	var initial: int = v.stones
	v.explore(0)
	assert_eq(v.stones,initial-20)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(p.snapshot()))
	v.practice = copy
	v.explore(0)
	assert_eq(v.stones,initial)
	assert_eq(copy.frog_stones,0)


func test_gaze_swap_and_ice_range() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	p.money = 900
	p.rank = 4
	for title: String in ["换位蛊","冰刀蛊","目击蛊"]:
		var id: String = p.ids[title]
		p.manage("buy",id)
		p.manage("refine",id)
		p.manage("equip",id,p.slots.find(""))
	v.pos = v.point("yard")
	v.power = 44
	var s: VillageSpar = v.spar
	s.begin(v.world.arena,v.rules,v.pos)
	var before: Vector2 = v.pos
	var other: Vector2 = s.rival
	assert_eq(s.invoke(v,0),p.ui.swap_near)
	assert_eq(v.power,44.0)
	var guard_before: int = s.enemy_guard
	s.invoke(v,1)
	assert_eq(s.enemy_guard,guard_before)
	for i: int in p.book.moves.size():
		if p.book.moves[i].name=="目击换位":
			assert_eq(p.combine(i,true),p.ui.ok)
			v.facing = v.pos.direction_to(other)
			s.invoke(v,3)
			assert_eq(v.pos,other)
			assert_eq(s.rival,before)
			return
	assert_true(false,"缺少目击换位")


func test_three_cranes_used_and_no_recraft_refresh() -> void:
	p.rank = 4
	p.money = 1000
	var crane: String = p.ids["纸鹤蛊"]
	for i: int in p.book.recipes.size():
		var recipe: Dictionary = p.book.recipes[i]
		if recipe.out!=p.book.oath:
			continue
		assert_eq(int(recipe.parts[crane]),3)
		for id: String in recipe.parts:
			for j: int in int(recipe.parts[id])*2:
				p.call("_add",id,true)
		assert_eq(p.combine(i,false),p.ui.ok)
		assert_eq(p.count(crane),3)
		p.advance_breaths(4.0)
		var before: Dictionary = p.snapshot()
		assert_eq(p.combine(i,false),p.ui.brief_full)
		assert_eq(before,p.snapshot())
		return
	assert_true(false,"缺少言而无信炼方")


func test_borrow_needs_a_partner_and_bones_are_consumed() -> void:
	p.rank = 5
	p.money = 999
	var borrow: String = p.ids["借力蛊"]
	p.manage("buy",borrow)
	p.manage("refine",borrow)
	assert_eq(p.manage("equip",borrow),p.ui.sloterr)
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.pos = v.point("yard")
	v.power = 44
	v.spar.begin(v.world.arena,v.rules,v.pos)
	var bone: String = p.ids["铁骨蛊"]
	p.manage("buy",bone)
	p.manage("refine",bone)
	p.manage("equip",bone)
	v.spar.invoke(v,0)
	assert_eq(p.count(bone),0)
	assert_eq(p.slots[0],"")



func test_slurry_price_cap_cooldown_save_and_atomicity() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	p.rank = 6
	p.money = 900
	var food: String = p.ids["净魂仙蛊"]
	var snack: String = p.ids["小吃仙蛊"]
	for id: String in [food,snack]:
		p.manage("buy",id)
		p.manage("refine",id)
	p.manage("equip",snack)
	p.bag[snack].food = 42
	p.bag[food].food = 42
	p.beads = 4
	assert_false(p.can_substitute(snack))
	assert_false(p.can_substitute(p.ids["春秋蝉"]))
	assert_true(p.can_substitute(food))
	for i: int in 7:
		if i>0:
			for j: int in 3:
				p.tick_day(false)
		var before: int = p.beads
		v.explore(0)
		assert_eq(p.beads,before-1)
		assert_eq(p.slurry,mini(40,6*(i+1)))
		v.explore(0)
		assert_eq(p.beads,before-1)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(p.snapshot()))))
	assert_eq(copy.price("feed",food),6)
	copy.money = 5
	var old: Dictionary = copy.snapshot()
	assert_eq(copy.manage("feed",food),copy.ui.short)
	assert_eq(copy.snapshot(),old)
	copy.money = 6
	assert_eq(copy.manage("feed",food),copy.ui.ok)
	assert_eq(copy.money,0)
	assert_eq(copy.slurry,0)
	old.slurry = 41
	assert_false(copy.restore(old))


func test_fractional_credit_and_unrelated_feed() -> void:
	p.rank = 6
	p.money = 999
	var id: String = p.ids["净魂仙蛊"]
	p.manage("buy",id)
	p.slurry = 6
	p.manage("feed",p.book.blade)
	assert_eq(p.slurry,6)
	assert_eq(p.price("feed",id),10)
	p.manage("feed",id)
	assert_eq(p.credit,60)
	p.slurry = 6
	assert_eq(p.price("feed",id),9)
	p.manage("feed",id)
	assert_eq(p.credit,20)


func test_temper_threshold_and_battle_reset() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	p.rank = 5
	p.money = 900
	var id: String = p.ids["精铁骨蛊"]
	p.manage("buy",id)
	p.manage("refine",id)
	p.manage("equip",id)
	v.pos = v.point("yard")
	v.spar.begin(v.world.arena,v.rules,v.pos)
	for i: int in 5:
		v.power = 44
		assert_eq(p.toughness(),0)
		v.spar.invoke(v,0)
	assert_eq(p.toughness(),2)
	assert_eq(v.spar.invoke(v,0),p.ui.forged)
	assert_eq(v.power,34.0)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(p.snapshot()))
	v.spar.active = false
	v.spar.begin(v.world.arena,v.rules,v.pos)
	v.spar.scale_trial(copy)
	assert_eq(v.spar.body_guard,2)
	var bad: Dictionary = copy.snapshot()
	bad.temper.fine = 6
	assert_false(copy.restore(bad))


func test_myriad_feeds_group_strength() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.pos = v.point("yard")
	p.rank = 6
	p.beads = 2
	var id: String = p.ids["群力蛊"]
	p.call("_add",id,true)
	p.manage("equip",id)
	for i: int in p.book.moves.size():
		var row: Dictionary = p.book.moves[i]
		if row.name!="万我":
			continue
		for part: String in row.parts:
			p.call("_add",part,true)
		assert_eq(p.combine(i,true),p.ui.ok)
		v.spar.begin(v.world.arena,v.rules,v.pos)
		v.spar.invoke(v,3)
		assert_eq(p.beads,1)
		v.spar.advance(1.0,v.pos)
		assert_eq(v.spar.level("shades"),3)
		v.power = 44
		v.spar.invoke(v,0)
		assert_eq(v.spar.strength,4)
		assert_eq(v.spar.level("myriad"),0)
		assert_eq(v.spar.level("shades"),0)
		return
	assert_true(false,"缺少万我")



func test_weight_capacity_and_ice_jade_combination() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	p.rank = 5
	p.money = 900
	v.pos = v.point("yard")
	v.spar.begin(v.world.arena,v.rules,v.pos)
	var id: String = p.ids["十钧之力蛊"]
	for i: int in 4:
		p.call("_add",id,true)
	p.manage("equip",id)
	for i: int in 3:
		v.power = 44
		v.spar.invoke(v,0)
	var before: float = v.power
	assert_eq(v.spar.invoke(v,0),p.ui.heavy_cap)
	assert_eq(v.power,before)
	assert_eq(p.count(id),1)
	for title: String in ["玉骨蛊","冰肌蛊"]:
		var part: String = p.ids[title]
		p.call("_add",part,true)
		p.manage("equip",part,1)
		v.power = 44
		v.spar.invoke(v,1)
		assert_false(p.bag.has(part))
	assert_eq(p.toughness(),3)
	assert_eq(p.weight_limit(),6)
	v.spar.invoke(v,0)
	assert_eq(p.physique[id],4)
	assert_false(p.bag.has(id))
	assert_true(p.restore(p.snapshot()))


func test_wolf_soul_and_wolf_use_counts() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	p.rank = 5
	v.pos = v.point("yard")
	v.spar.begin(v.world.arena,v.rules,v.pos)
	v.power = 44
	for title: String in ["狼魂蛊","驭狼蛊"]:
		var id: String = p.ids[title]
		p.call("_add",id,true)
		p.manage("equip",id)
		v.spar.invoke(v,0)
		assert_eq(p.count(id),0)
	assert_eq(v.spar.level("wolves"),6)
	assert_eq(p.temper.wolf,1)


func _prepare_move(title: String) -> void:
	for i: int in p.book.moves.size():
		var row: Dictionary = p.book.moves[i]
		if row.name==title:
			for id: String in row.parts:
				if p.count(id)==0:
					p.call("_add",id,true)
			assert_eq(p.combine(i,true),p.ui.ok)
			return
	assert_true(false,title)


func test_air_sac_spends_qi_not_immortal_gu() -> void:
	p.rank = 6
	p.money = 5000
	p.call("_add","strength_qi",true)
	for i: int in p.book.recipes.size():
		if p.book.recipes[i].out!="air_sac":
			continue
		var before: Dictionary = p.snapshot()
		assert_eq(p.combine(i,false),p.ui.immortal)
		assert_eq(before,p.snapshot())
		p.beads = 1
		assert_eq(p.combine(i,false),p.ui.ok)
		assert_eq(p.count("strength_qi"),1)
		assert_eq(p.beads,0)
		assert_eq(p.count("air_sac"),1)
		return
	assert_true(false,"气囊蛊")


func test_field_cocoon_and_ripening() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	v.power = 44
	p.rank = 5
	_prepare_move("明珠暗投")
	p.slots[0] = ""
	assert_eq(v.explore(3),p.ui.dust_target)
	assert_eq(v.power,44.0)
	var id: String = p.ids["月光蛊"]
	p.manage("equip",id)
	assert_eq(v.explore(3),p.ui.dust_done % 10)
	assert_eq(p.count("hide_07"),0)
	assert_eq(p.count("hide_04"),0)
	assert_eq(p.count("heal_11"),1)
	assert_eq(p.count(id),0)
	assert_eq(v.explore(0),p.ui.release)
	p.call("_add","rewind_05",true)
	p.manage("equip","rewind_05")
	assert_eq(v.explore(0),p.ui.no_rain)
	assert_eq(p.count("rewind_05"),1)
	p.call("_add",p.book.grass,true)
	p.rain_days = 2
	var leaves: int = p.count(p.book.leaf)
	assert_eq(v.explore(0),p.ui.ripened)
	assert_eq(p.count("rewind_05"),0)
	assert_eq(p.rain_days,1)
	assert_eq(p.count(p.book.leaf),leaves+1)


func test_mortal_shades_decay_then_hand_collects() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.pos = v.point("yard")
	v.power = 44
	p.rank = 5
	_prepare_move("凡道万我")
	v.spar.begin(v.world.arena,v.rules,v.pos)
	v.spar.invoke(v,3)
	assert_eq(p.beads,0)
	assert_eq(v.spar.level("shades"),5)
	v.spar.advance(1.0,v.pos)
	assert_eq(v.spar.level("shades"),3)
	p.rank = 6
	p.beads = 1
	p.mind = int(p.b.mind)
	_prepare_move("力道大手印")
	var guard_before: int = v.spar.enemy_guard
	v.spar.invoke(v,3)
	assert_eq(p.beads,0)
	assert_eq(v.spar.level("shades"),0)
	assert_lt(v.spar.enemy_guard,guard_before)


func test_orbiting_shields_stop_three_attacks() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.pos = v.point("yard")
	p.rank = 3
	v.power = 44
	p.call("_add","ward_09",true)
	p.manage("equip","ward_09")
	v.spar.begin(v.world.arena,v.rules,v.pos)
	v.spar.invoke(v,0)
	var initial: int = v.spar.guard
	for i: int in 4:
		v.spar.phase = "palm"
		v.spar.origin = v.pos
		v.spar.end = v.pos+Vector2.UP
		v.spar.timer = 0.01
		v.spar.advance(0.05,v.pos)
		if i<3:
			assert_eq(v.spar.guard,initial)
	assert_eq(v.spar.level("orbit"),0)
	assert_lt(v.spar.guard,initial)



func test_aperture_uses_only_owned_gu_and_tracks_pages() -> void:
	var scene: Node3D = load("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	var panel: PracticeBook = scene.get("book")
	scene.call("_practice")
	assert_true(panel.rows.is_empty())
	assert_true(panel.sea.visible)
	v.step = 9
	v.strikes = 3
	v.power = 30
	v.middle = 4
	var prev: Dictionary = v.practice.snapshot()
	panel.call("_activate","tab1")
	assert_eq(panel.rows.size(),2)
	assert_true(panel.rows.has(v.practice.book.blade))
	panel.call("_activate","row0")
	assert_true(panel.sea_detail)
	panel.call("_activate","back_sea")
	assert_false(panel.sea_detail)
	assert_eq(v.practice.snapshot(),prev)
	for id: String in ["armor_01","armor_02","armor_03","armor_04","armor_05"]:
		v.practice.call("_add",id,false)
	panel.call("_activate","tab1")
	panel.call("_activate","next")
	assert_eq(panel.index,6)
	panel.call("_activate","row6")
	assert_true(panel.sea_detail)
	panel.call("_activate","tab0")
	assert_false(panel.sea.visible)
	assert_eq(panel.rows.size(),v.practice.items.size())


func test_no_paid_shortcut_through_crystal() -> void:
	p.stage = 3
	p.money = 20
	var before: Dictionary = p.snapshot()
	p.train()
	assert_true(before==p.snapshot())


func _inner_walk() -> VillageWalk:
	var v: VillageWalk = VillageWalk.new()
	v.practice = p
	v.step = int(v.world.abilities.trial)
	v.strikes = int(v.rules.hits)
	v.power = 44
	p.money = 60
	return v


func test_liquor_and_washing_share_essence() -> void:
	var v: VillageWalk = _inner_walk()
	assert_eq(v.cultivate("brew"),"brewed")
	assert_eq(v.power,24.0)
	assert_eq(v.middle,5.0)
	v.wash()
	assert_eq(v.power,24.0)
	assert_eq(v.middle,0.0)
	assert_eq(p.wall,20)
	v.wash()
	assert_eq(p.wall,30)
	assert_eq(v.power,14.0)
	p.call("_add",p.ids["青铜舍利蛊"],true)
	p.train(true)
	assert_eq(p.stage,1)
	assert_eq(p.wall,0)
	p.rank = 2
	assert_eq(v.cultivate("brew"),"wrong_wine")
	p.call("_add","wine_02",true)
	v.power = 44
	assert_eq(v.cultivate("brew"),"brewed")


func test_crystal_window_and_continuous_stone_channel() -> void:
	var v: VillageWalk = _inner_walk()
	p.stage = 3
	v.wash()
	assert_eq(p.wall,44)
	assert_eq(v.power,0.0)
	var copy: GuPractice = GuPractice.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(p.snapshot()))))
	assert_eq(copy.wall,44)
	v.advance(v.rules.seconds_per_hour*0.24)
	assert_eq(p.wall,44)
	v.advance(v.rules.seconds_per_hour*0.011)
	assert_eq(p.wall,0)
	v.power = 44
	v.wash()
	p.money = 0
	var before: Dictionary = v.snapshot()
	assert_eq(v.wash(true),p.ui.short)
	assert_eq(v.snapshot(),before)
	p.money = 3
	v.hours = 23
	for i: int in 3:
		v.wash(true)
	assert_eq(p.money,0)
	assert_eq(p.rank,2)
	assert_eq(p.stage,0)
	assert_eq(p.wall,0)
	assert_eq(p.day,2)
	assert_eq(v.hours,41.0)
	assert_eq(v.power,1.0)


func test_wall_save_validation_and_lotus_rest() -> void:
	var v: VillageWalk = _inner_walk()
	var old: Dictionary = p.snapshot()
	old.erase("wall")
	old.erase("quiet")
	assert_true(p.restore(old))
	var before: Dictionary = p.snapshot()
	for field: String in ["wall","quiet"]:
		var invalid: Dictionary = before.duplicate(true)
		invalid[field] = 999
		assert_false(p.restore(invalid))
		assert_eq(p.snapshot(),before)
	p.rank = p.items[p.book.lotus].rank
	v.power = 4
	p.call("_add",p.book.lotus,true)
	assert_eq(v.cultivate("rest"),"rested")
	assert_eq(v.hours,5.0)
	p.stone = true
	var locked: Dictionary = v.snapshot()
	assert_eq(v.wash(),p.ui.stone_lock)
	assert_eq(locked,v.snapshot())


func test_sea_controls_no_double_charge_at_midnight() -> void:
	var v: VillageWalk = _inner_walk()
	v.hours = 23
	p.stage = 3
	var panel: PracticeBook = PracticeBook.new()
	panel.v = v
	add_child_autofree(panel)
	panel.toggle_practice(true)
	panel.call("_activate","wash")
	panel.call("_activate","channel")
	assert_eq(v.hours,29.0)
	assert_eq(p.day,2)
	assert_eq(v.power,0.0)
	assert_eq(p.wall,48)
	assert_eq(p.money,59)


func test_rest_rechecks_lotus_after_midnight() -> void:
	var v: VillageWalk = _inner_walk()
	p.rank = 3
	p.call("_add",p.book.lotus,true)
	p.bag[p.book.lotus].food = 1
	v.hours = 23
	v.power = 4
	assert_eq(v.cultivate("rest"),"rested")
	assert_eq(p.day,2)
	assert_eq(v.hours,32.0)
	assert_eq(v.power,44.0)
	assert_eq(p.count(p.book.lotus),0)


func test_crystal_keeps_short_pause_over_midnight_and_save() -> void:
	var v: VillageWalk = _inner_walk()
	p.stage = 3
	v.hours = 23.95
	v.wash()
	v.advance(v.rules.seconds_per_hour*0.1)
	assert_eq(p.wall,44)
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	copy.advance(v.rules.seconds_per_hour*0.16)
	assert_eq(copy.practice.wall,0)
