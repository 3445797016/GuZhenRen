extends GutTest

var v: VillageWalk


func before_each() -> void:
	v = VillageWalk.new()
	v.step = v.world.tasks.size()
	v.strikes = int(v.rules.hits)
	v.paid = true
	v.relic = v.world.inheritance.size()
	v.hunt = 6
	v.exam.stage = "done"
	v.power = 44
	v.practice._add(v.world.hunt.gu,true)
	v.practice.physique[v.world.hunt.gu] = 2


func test_return_to_dorm_after_either_exam_ending() -> void:
	assert_eq(v.destination(),"dorm")
	v.pos = v.point("dorm")
	v.interact()
	assert_eq(v.exam.force(v),3)
	assert_eq(v.destination(),"red_soil")


func _go(id: String) -> void:
	assert_true(v.revealed(id),id)
	assert_true(v.local(id),id)
	assert_true(v.route(v.point(id)),id)
	v.move(Vector2.ZERO,160)
	assert_eq(v.nearest(),id)


func _load_copy() -> void:
	var next: VillageWalk = VillageWalk.new()
	assert_true(next.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	v = next


func _enter() -> void:
	_go("dorm")
	v.interact()
	_go("red_soil")
	v.interact()
	assert_true(v.in_forest())
	assert_eq(v.nearest(),"stone_exit")


func _open() -> void:
	_enter()
	_go("gold_bloom")
	v.interact()
	_go("forest_gate")
	v.interact()
	_go("scout_hole")


func test_gate_supply_and_legacy_save() -> void:
	var legacy: Dictionary = v.snapshot()
	legacy.erase("forest")
	legacy.practice.erase("jade")
	assert_true(v.migrate_save(legacy))
	v.exam.trained_day = v.practice.day
	_go("dorm")
	assert_eq(v.interact(),v.world.midyear.ui.dawn)
	assert_eq(v.practice.day,2)
	_enter()
	assert_false(v.route(v.point("spring")))
	assert_false(v.route(v.point("scout_hole")))
	_go("forest_gate")
	assert_eq(v.interact(),v.forest.cfg.ui.locked)
	_go("gold_bloom")
	assert_eq(v.interact(),v.forest.cfg.ui.first)
	var id: String = v.forest.cfg.skin
	assert_eq(v.practice.bag[id].raw,1)
	_load_copy()
	assert_false(v.revealed("gold_bloom"))
	_go("stone_exit")
	v.interact()
	assert_false(v.inside)
	assert_eq(v.nearest(),"red_soil")
	v.interact()
	_go("forest_gate")
	assert_eq(v.interact(),v.forest.cfg.ui.opened)
	assert_false(v.walkable(v.forest.nests[0]))
	_go("scout_hole")
	assert_eq(v.practice.bag[id].raw,1)
	assert_true(v.forest.active.is_empty())


func test_scout_two_dodges_crack_pickup_and_real_food() -> void:
	_open()
	var ui: Dictionary = v.forest.cfg.ui
	v.power = 44
	assert_eq(v.forest.attack(v,false),ui.lure)
	assert_eq(v.forest.attack(v,false),ui.dodge)
	assert_eq(v.forest.attack(v,false),ui.dodge)
	assert_eq(v.forest.attack(v,false),ui.stone)
	assert_eq(v.power,4.0)
	assert_false(v.revealed("jade_pair"))
	_load_copy()
	v.advance(1.2)
	_go("jade_pair")
	assert_eq(v.interact(),ui.found)
	assert_eq(v.practice.jade,2)
	v.interact()
	_load_copy()
	assert_eq(v.practice.jade,2)
	var id: String = v.forest.cfg.skin
	var start: int = v.stones
	v.practice.bag[id].food = int(v.practice.b.limit)
	assert_eq(v.practice.manage("feed",id),v.practice.ui.busy)
	assert_eq(v.practice.jade,2)
	v.practice.bag[id].food = 0
	assert_eq(v.practice.price("feed",id),0)
	assert_eq(v.practice.manage("feed",id),v.practice.ui.ok)
	assert_eq(v.practice.bag[id].food,10)
	assert_eq(v.practice.jade,0)
	assert_eq(v.stones,start)
	assert_gt(v.practice.price("feed",id),0)
	assert_eq(v.destination(),"stone_trace")
	_go("stone_trace")
	v.interact()
	assert_eq(v.destination(),"stone_exit")
	_go("stone_exit")
	v.interact()
	_load_copy()
	for stop: String in ["gate","dorm","academy","yard"]:
		assert_eq(v.destination(),stop)
		_go(stop)
		if stop=="dorm":
			v.power = 44
			var before: int = v.practice.wall
			v.interact()
			assert_gt(v.practice.wall,before)
			assert_eq(v.destination(),"dorm")
			v.practice.stage = v.practice.book.stages.size()-1
			v.practice.reset_wall()
		assert_ne(v.interact(),"")
		_load_copy()
	assert_eq(v.destination(),"yard")
	_go("yard")
	v.interact()
	assert_true(v.spar.final_exam)
	v.spar.active = false
	_load_copy()
	assert_eq(v.destination(),"yard")
	v.interact()
	var fight: VillageSpar = v.spar
	assert_true(fight.active)
	fight.enemy_guard = 1
	assert_eq(fight.strike(fight.rival,true),"jade_up")
	assert_eq(fight.strike(fight.rival,false),"jade_block")
	assert_eq(fight.strike(fight.rival,true),"jade_crack")
	assert_eq(fight.strike(fight.rival,true),"win")
	assert_ne(v.forest.finish_final(v),"")
	assert_eq(v.forest.finish_final(v),"")
	_load_copy()
	var purse: int = v.stones
	for stop: String in ["academy","gate","camp","tracks","camp","hall"]:
		assert_eq(v.destination(),stop)
		_go(stop)
		assert_ne(v.interact(),"")
		_load_copy()
	assert_eq(v.stones,purse+1)
	for waypoint: String in ["family","hall","inn","hamlet"]:
		assert_eq(v.destination(),waypoint)
		_go(waypoint)
		v.interact()
		_load_copy()
	assert_eq(v.destination(),"hamlet")
	v.power = 44
	v.middle = 0
	v.practice.reset_wall()
	v.stones += 4
	v.interact()
	assert_eq(v.practice.rank,1)
	assert_gt(v.practice.wall,0)
	_load_copy()
	var reserve: int = v.stones
	for channel: int in range(4):
		v.interact()
		if v.practice.rank==2:
			break
	assert_lt(v.stones,reserve)
	assert_eq(v.practice.rank,2)
	_load_copy()
	_go("gate")
	v.interact()
	v.advance(0.1)
	assert_eq(v.forest.team.members.size(),4)
	_go("camp")
	v.interact()
	_go("tracks")
	v.advance(0.1)
	assert_eq(v.destination(),"tracks")
	v.interact()
	assert_false(v.forest.team.holding)
	for tick: int in range(180):
		v.advance(0.1)
		if v.forest.team.ready():
			break
	assert_true(v.forest.team.ready())
	for at: Vector2 in v.forest.team.members:
		assert_true(v.walkable(at))
	v.interact()
	assert_true(v.forest.team.holding)
	v.interact()
	_load_copy()
	assert_eq(v.destination(),"tracks")
	v.interact()
	assert_eq(v.destination(),"hall")
	_go("hall")
	v.interact()
	_load_copy()
	assert_eq(v.destination(),"patrol")
	var corrupt: Dictionary = v.snapshot()
	corrupt.forest.winter = 99
	assert_false(VillageWalk.new().migrate_save(corrupt))


func test_guard_blocks_once_and_opens_a_melee_window() -> void:
	_open()
	var ui: Dictionary = v.forest.cfg.ui
	var id: String = v.forest.cfg.skin
	assert_eq(v.forest.protect(v),ui.bound)
	assert_eq(v.practice.manage("refine",id),v.practice.ui.ok)
	assert_eq(v.forest.attack(v,false),ui.lure)
	assert_eq(v.forest.attack(v,true),ui.range)
	assert_eq(v.forest.protect(v),ui.guard)
	var left: float = v.power
	assert_eq(v.forest.protect(v),ui.guarded)
	assert_eq(v.power,left)
	assert_eq(v.cultivate("rest"),"locked")
	assert_eq(v.advance(1.48),ui.blocked)
	assert_eq(v.forest.shield,0.0)
	assert_eq(v.forest.guard,3)
	assert_eq(v.forest.attack(v,true),ui.stone)
	assert_almost_eq(v.power,left+v.recovery_rate()*1.48/v.rules.seconds_per_hour,0.001)
	v.advance(1.2)
	v.interact()
	v.advance(0.1)
	assert_true(v.forest.active.is_empty())
	v.pos = Vector2(40,74)
	v.advance(0.1)
	assert_true(v.forest.active.is_empty())
	v.practice.tick_day(false)
	v.advance(0.1)
	assert_true(v.forest.active.has(0))


func test_two_packs_keep_separate_leashes() -> void:
	_open()
	v.pos = Vector2(40,74)
	v.advance(0.05)
	assert_true(v.forest.active[0].group)
	assert_eq(v.forest.active[0].offsets().size(),3)
	v.pos = Vector2(34,71)
	assert_eq(v.advance(0.05),v.forest.cfg.ui.group)
	assert_eq(v.forest.active.size(),2)
	v.pos = Vector2(29,71)
	v.advance(0.05)
	assert_eq(v.forest.active.keys(),[1])
	v.pos = v.point("forest_gate")
	assert_eq(v.advance(0.05),v.forest.cfg.ui.flee)
	assert_true(v.forest.active.is_empty())
	assert_ne(v.cultivate("rest"),"locked")


func test_missed_leap_zero_essence_and_defeat() -> void:
	_open()
	v.power = 0
	assert_eq(v.forest.attack(v,false),v.forest.cfg.ui.empty)
	assert_true(v.forest.active.is_empty())
	v.pos = Vector2(40,74.5)
	v.advance(0.01)
	v.move(Vector2.RIGHT,2.6)
	v.advance(1.5)
	assert_eq(v.forest.guard,3)
	v.move(Vector2.LEFT,2.6)
	v.advance(3.0)
	assert_eq(v.forest.guard,2)
	assert_eq(v.forest.attack(v,true),v.forest.cfg.ui.stun)
	assert_eq(v.move(Vector2.LEFT,0.2),Vector2.ZERO)
	_load_copy()
	assert_eq(v.forest.guard,2)
	assert_true(v.forest.active.is_empty())
	v.advance(0.01)
	v.advance(1.5)
	assert_eq(v.advance(3.0),v.forest.cfg.ui.out)
	assert_eq(v.nearest(),"stone_exit")
	assert_true(v.forest.active.is_empty())


func test_invalid_drops_and_lost_key_reject_the_whole_save() -> void:
	_open()
	var bad: Dictionary = v.snapshot()
	bad.forest.days = {"0":1}
	bad.forest.drops = {"0":[40,72,0]}
	assert_false(v.migrate_save(bad))
	bad.forest.drops = {"0":[40,86,0]}
	assert_false(v.migrate_save(bad))
	bad = v.snapshot()
	bad.forest.taken = false
	assert_false(v.migrate_save(bad))
	bad = v.snapshot()
	bad.forest.stage = 1
	assert_false(v.migrate_save(bad))
	bad = v.snapshot()
	bad.practice.jade = -1
	assert_false(v.migrate_save(bad))
	assert_eq(v.nearest(),"scout_hole")
