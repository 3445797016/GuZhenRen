extends GutTest

const Arts = preload("res://core/sim/border_arts.gd")


func test_paths_and_resonance() -> void:
	var p: GuPractice = GuPractice.new()
	var cfg: Dictionary = p.marks.cfg
	for id: String in p.items:
		assert_true(cfg.names.has(cfg.gu[id]),id)
	for row: Dictionary in p.book.moves:
		assert_true(cfg.names.has(cfg.moves[row.name]),row.name)
	for path: String in cfg.names:
		assert_eq(p.marks.factor(path,false),1.0)
	for path: String in cfg.names:
		p.marks.add(path,1000)
		assert_eq(p.marks.factor(path,true),2.0)
	assert_eq(p.marks.total(),40000)
	assert_lt(p.marks.factor(cfg.first,false),1.0)
	p.marks.add("?",100)
	p.marks.add(cfg.first,-20)
	assert_eq(p.marks.total(),40000)


func test_trial_and_atomic_restore() -> void:
	var p: GuPractice = GuPractice.new()
	p.rank = 5
	p.stage = p.book.stages.size()-1
	p.money = 5000
	p.marks.focus = p.marks.cfg.strength
	p.train()
	assert_eq(p.marks.total(),0)
	p.total = 1
	p.wins = 1
	p.train()
	assert_eq(p.rank,6)
	assert_eq(p.marks.total(),1320)
	p.train()
	assert_eq(p.marks.total(),2640)
	var before: Dictionary = p.snapshot()
	assert_true(p.restore(JSON.parse_string(JSON.stringify(before))))
	assert_eq(p.snapshot(),before)
	for n: Variant in [-1,1.2,NAN,INF,true,"1",100000001]:
		var bad: Dictionary = p.snapshot()
		bad.marks.counts[p.marks.focus] = n
		assert_false(p.restore(bad))
		assert_eq(p.snapshot(),before)
	var legacy: Dictionary = p.snapshot()
	legacy.erase("marks")
	assert_true(p.restore(legacy))
	assert_eq(p.marks.total(),0)


func test_exploration_once_and_wall() -> void:
	var v: VillageWalk = VillageWalk.new()
	var p: GuPractice = v.practice
	var cfg: Dictionary = p.marks.cfg
	for site: String in v.south.catalog.keys()+v.south.layers.sites.keys():
		assert_true(cfg.names.has(cfg.sites[site]),site)
	assert_true(v.south.enter("bone"))
	for i: int in 3:
		v.south.pos = v.south.point(i)
		v.investigate(int(v.south.area.get("answer",-1)))
	assert_eq(p.marks.total(),40)
	assert_eq(v.investigate().stones,0)
	assert_eq(p.marks.total(),40)
	assert_true(v.south.enter("miasma"))
	p.rank = 6
	v.power = 100
	p.slots[0] = p.book.blade
	p.marks.add(cfg.first,1000)
	var wall: Arts = Arts.new()
	v.south.pos = Vector2.ZERO
	wall.cast(v,0)
	assert_gt(p.shock,0)
	assert_gt(wall.boost,float(p.book.border.boost))
	assert_lt(wall.boost,float(p.book.border.boost)*2.0)


func _bind(p: GuPractice, id: String) -> void:
	assert_eq(p.manage("buy",id),p.ui.ok)
	assert_eq(p.manage("refine",id),p.ui.ok)


func test_damage_and_combo() -> void:
	var v: VillageWalk = VillageWalk.new()
	var p: GuPractice = v.practice
	p.money = 5000
	v.power = 100
	p.slots[0] = p.book.blade
	_bind(p,"light_01")
	assert_eq(p.combine(2,true),p.ui.ok)
	var a: Array = v.world.arena.opponent
	v.pos = Vector2(a[0],a[1])
	assert_true(v.spar.begin(v.world.arena,v.rules,v.pos))
	v.spar.rival = v.pos+Vector2.RIGHT
	v.facing = Vector2.RIGHT
	v.spar.enemy_guard = 10000
	p.marks.add(p.marks.cfg.first,1000)
	v.spar.invoke(v,0)
	assert_eq(10000-v.spar.enemy_guard,int(p.b.moon)*2)
	var before: int = v.spar.enemy_guard
	p.marks.add(p.marks.cfg.strength,6000)
	v.spar.invoke(v,3)
	assert_eq(before-v.spar.enemy_guard,int(p.b.moon)*3)
	before = v.spar.enemy_guard
	p.sovereign = true
	p.mind = 100
	v.power = 100
	v.spar.invoke(v,3)
	assert_eq(before-v.spar.enemy_guard,int(p.b.moon)*6)


func test_burden_and_sovereign() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.pos = v.point("gate")
	assert_true(v.roads.arrive("bone"))
	var p: GuPractice = v.practice
	p.rank = 6
	p.money = 5000
	p.beads = 6
	_bind(p,p.book.border.travel)
	var cfg: Dictionary = p.marks.cfg
	p.marks.add(cfg.first,int(cfg.single[0]))
	assert_eq(Arts.check_jump(v,"home"),"")
	p.marks.add(cfg.strength,1)
	assert_eq(Arts.land(v,"home"),cfg.ui.over)
	assert_eq(p.beads,6)
	assert_eq(v.roads.at,"bone")
	p.rank = 7
	assert_eq(p.manage("promote",p.book.border.travel),p.ui.ok)
	p.marks.add(cfg.strength,int(cfg.single[1]))
	assert_eq(Arts.check_jump(v,"home"),cfg.ui.over)
	p.rank = 8
	_bind(p,"flight_06")
	p.move = 31
	assert_eq(p.book.moves[p.move].name,"翠流珠")
	assert_eq(Arts.journey(p).move,p.move)
	assert_eq(Arts.check_jump(v,"home"),"")
	p.rank = 9
	_bind(p,p.book.border.fetus)
	assert_eq(Arts.transform(v),"")
	assert_true(p.sovereign)
	p.move += 1
	_bind(p,"sense_05")
	v.south.progress.trench = 3
	v.south.progress.union = 3
	p.marks.add(cfg.strength,210001-p.marks.total())
	var before: Dictionary = p.snapshot()
	assert_eq(Arts.land(v,"home"),cfg.ui.over)
	assert_eq(p.snapshot(),before)
	p.marks.add(cfg.heaven,2)
	assert_eq(Arts.land(v,"home"),"")
	assert_eq(p.marks.total(),210003)


func test_map_select_and_save() -> void:
	var v: VillageWalk = VillageWalk.new()
	v.pos = v.point("gate")
	var atlas: Control = preload("res://scenes/village/five_map.gd").new()
	add_child_autofree(atlas)
	atlas.set("walk",v)
	atlas.call("open",v.roads)
	atlas.call("_action","marks")
	await get_tree().process_frame
	await get_tree().process_frame
	var zones: Dictionary = atlas.get("_buttons")
	assert_eq(zones.size(),41)
	var path: String = v.practice.marks.cfg.strength
	var rect: Rect2 = zones["dao_"+path]
	atlas.call("_hit",rect.get_center())
	assert_eq(v.practice.marks.focus,path)
	atlas.call("_action","leave")
	assert_false(atlas.get("reading"))
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	assert_eq(copy.practice.marks.focus,path)


func test_body_limit_and_regeneration_snapshot() -> void:
	var v: VillageWalk = VillageWalk.new()
	var p: GuPractice = v.practice
	var a: Array = v.world.arena.opponent
	v.pos = Vector2(a[0],a[1])
	assert_true(v.spar.begin(v.world.arena,v.rules,v.pos))
	p.money = 5000
	v.power = 100
	_bind(p,"heal_01")
	_bind(p,"strength_03")
	p.slots[0] = "heal_01"
	p.slots[1] = "strength_03"
	p.marks.add(p.marks.cfg.gu.heal_01,1000)
	v.spar.guard = 10
	v.spar.invoke(v,0)
	p.marks.add(p.marks.cfg.strength,6000)
	v.spar.advance(0.5,v.pos)
	assert_eq(v.spar.guard,16)
	for i: int in 3:
		v.power = 100
		v.spar.invoke(v,1)
	assert_eq(p.marks.total(),7040)
