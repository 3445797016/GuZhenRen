extends GutTest

var v: VillageWalk


func before_each() -> void:
	v = VillageWalk.new()
	v.step = int(v.world.abilities.trial)
	v.pos = v.point("yard")
	v.power = 44
	v.stones = 11


func test_miss_then_double_cut_and_claim_once() -> void:
	assert_eq(v.target_index(),1)
	assert_eq(v.cast(-1),1)
	assert_eq(v.outcome,"wide")
	assert_eq(v.power,34.0)
	v.cast(0)
	v.advance(0.4)
	v.cast(0)
	assert_eq(v.outcome,"perfect")
	assert_true(v.passed())
	assert_eq(v.stones,21)
	v.cast()
	assert_eq(v.stones,21)
	v.pos = v.point("academy")
	v.interact()
	v.interact()
	assert_eq(v.stones,24)


func test_slow_cuts_or_switching_targets_fail() -> void:
	v.cast()
	v.advance(v.rules.heal+0.01)
	v.cast()
	v.pos.x = v.world.targets[0][0]
	v.cast()
	assert_false(v.passed())
	assert_eq(v.outcome,"again")
	assert_eq(v.strikes,0)
	assert_eq(v.stones,11)
	assert_eq(v.cultivate("brew"),"")
	v.cultivate("rest")
	for i: int in 3:
		v.cast(0.5)
	assert_false(v.passed())
	assert_eq(v.power,14.0)


func test_range_aim_and_hourly_regen() -> void:
	v.pos.y += 0.1
	assert_eq(v.cast(),-1)
	assert_eq(v.power,44.0)
	v.pos.y -= 0.1
	v.power = 0.0
	assert_false(v.spend_blade())
	v.advance(v.rules.seconds_per_hour)
	assert_eq(v.power,4.0)
	assert_almost_eq(v.aim(),sin(v.aim_time*v.rules.aim_speed),0.001)
	assert_eq(v.cultivate("rest"),"rested")
	assert_eq(v.hours,11.0)
	assert_eq(v.cultivate("stone"),"full")


func test_liquor_two_batches_and_stone_persist() -> void:
	v.strikes = 3
	v.stones = 21
	assert_eq(v.cultivate("brew"),"brewed")
	assert_eq(v.middle,5.0)
	assert_eq(v.power,24.0)
	assert_eq(v.cultivate("brew"),"brewed")
	assert_eq(v.cultivate("brew"),"short")
	assert_false(v.power>=10)
	assert_true(v.spend_blade())
	assert_true(v.last_strong)
	assert_eq(v.middle,0.0)
	assert_eq(v.power,4.0)
	assert_eq(v.cultivate("stone"),"absorbed")
	v.cultivate("brew")
	v.cultivate("rest")
	assert_eq(v.middle+v.power,44.0)
	assert_eq(v.stones,20)
	assert_true(v.walkable(v.point("yard")))
	var saved: Dictionary = v.snapshot()
	var restored: VillageWalk = VillageWalk.new()
	assert_true(restored.migrate_save(JSON.parse_string(JSON.stringify(saved))))
	assert_eq(restored.stones,20)
	assert_eq(restored.middle,5.0)
	saved.spent = -1
	assert_false(restored.migrate_save(saved))
	saved.spent = 1
	saved.middle = 44
	assert_false(restored.migrate_save(saved))
	saved.save_version = 1
	assert_true(restored.migrate_save(saved))
	assert_true(restored.passed())
	assert_eq(restored.middle,0.0)
	assert_eq(restored.stones,21)


func test_sidestep_feint_melee_and_exit() -> void:
	var s: VillageSpar = v.spar
	assert_false(s.begin(v.world.arena,v.rules,Vector2.ZERO))
	assert_true(s.begin(v.world.arena,v.rules,v.pos))
	assert_eq(v.cultivate("rest"),"locked")
	v.advance(1.0)
	assert_eq(s.phase,"charge")
	v.pos.x += 1.5
	v.advance(1.0)
	assert_eq(s.guard,100)
	assert_eq(s.energy,30)
	assert_eq(s.strike(v.pos,true),"out")
	v.advance(1.0)
	v.advance(1.0)
	assert_lt(s.guard,100)
	var before: float = v.power
	v.pos = s.rival+Vector2.DOWN
	s.strike(v.pos,true)
	assert_eq(s.phase,"flinch")
	assert_eq(v.power,before)
	assert_eq(v.advance(0.1),"")
	v.pos = Vector2.ZERO
	assert_eq(v.advance(0.1),"leave")
	assert_false(s.active)


func test_spar_victory_and_defeat_end_immediately() -> void:
	var s: VillageSpar = v.spar
	s.begin(v.world.arena,v.rules,v.pos)
	s.strike(v.pos,false,true)
	assert_eq(s.strike(v.pos,false,true),"win")
	assert_false(s.active)
	assert_eq(s.strike(v.pos,false),"")
	s.begin(v.world.arena,v.rules,v.pos)
	for i: int in 8:
		v.advance(1.0)
	assert_eq(s.guard,0)
	assert_false(s.active)
	assert_eq(s.energy,0)


func test_directional_cast_and_legacy_target_relocation() -> void:
	var s: VillageSpar = v.spar
	assert_true(s.begin(v.world.arena,v.rules,v.pos))
	assert_eq(s.fire(v.pos,Vector2.RIGHT,true),"wide")
	assert_eq(s.fire(v.pos,Vector2.DOWN,true),"wide")
	assert_eq(s.enemy_guard,100)
	assert_eq(s.fire(v.pos,v.pos.direction_to(s.rival),true),"")
	assert_eq(s.enemy_guard,48)
	var old: Dictionary = v.snapshot()
	old.save_version = 1
	old.pos = v.world.targets[0]
	assert_true(v.migrate_save(old))
	assert_true(v.walkable(v.pos))
	assert_false(v.spar.active)
