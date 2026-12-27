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
			assert_eq(p.meets(row.parts),killer)
			if not killer:
				assert_eq(p.count(row.out),1)


func test_realms_save_and_rank_gate() -> void:
	assert_ne(p.manage("buy",p.ids["春秋蝉"]),p.ui.ok)
	p.money = 9999
	for i: int in 40:
		if p.train()==p.ui.condition:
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
	for i: int in p.book.moves.size():
		assert_eq(p.combine(i,true),p.ui.ok)
		v.spar.active = false
		v.pos = v.point("yard")
		v.facing = Vector2.UP
		v.spar.begin(v.world.arena,v.rules,v.pos)
		p.beads = 6
		p.mind = 100
		v.power = 44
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
