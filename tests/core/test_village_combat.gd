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


func _hunt() -> void:
	v.strikes = int(v.rules.hits)
	v.paid = true
	v.relic = v.world.inheritance.size()
	v.hunt = 3
	v.pos = v.point("tracks")
	v.practice._add(v.world.hunt.gu,false)


func test_boar_blocks_stationary_followup() -> void:
	_hunt()
	assert_true(v.hunt_blade())
	v.advance(v.rules.blade_delay)
	var reserve: float = v.power
	assert_false(v.hunt_blade())
	assert_eq(v.hunt,4)
	assert_eq(v.power,reserve)


func test_boar_telegraph_hit_then_recovery() -> void:
	_hunt()
	assert_true(v.hunt_blade())
	v.advance(0.05)
	assert_eq(v.rush.phase,"warn")
	assert_eq(v.cultivate("rest"),"locked")
	v.advance(v.rules.boar.warn+v.rules.boar.rush)
	assert_eq(v.rush.phase,"hit")
	assert_false(v.hunt_blade())
	v.advance(v.rules.boar.hit)
	assert_eq(v.rush.phase,"warn")
	v.move(Vector2.UP,6)
	v.advance(0.1)
	assert_eq(v.rush.phase,"")
	assert_false(v.hunting())
	assert_false(v.hunt_blade())
	assert_eq(v.hunt,4)
	v.pos = v.point("tracks")
	v.advance(0.1)
	assert_eq(v.rush.phase,"warn")


func test_boar_sidestepping_keeps_locked_line_and_carcass() -> void:
	_hunt()
	assert_true(v.hunt_blade())
	v.advance(0.1)
	var end: Vector2 = v.rush.target
	v.move(Vector2.UP,2.35)
	assert_true(v.hunting())
	v.advance(v.rules.boar.warn)
	assert_eq(v.rush.phase,"rush")
	assert_eq(v.rush.target,end)
	assert_false(v.hunt_blade())
	v.advance(v.rules.boar.rush)
	assert_eq(v.rush.phase,"open")
	assert_true(v.hunt_blade())
	assert_eq(v.hunt,5)
	assert_eq(v.prey(),end)
	assert_eq(v.point("tracks"),end)
	var save: Dictionary = v.snapshot()
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(save))))
	assert_true(copy.prey().distance_to(end)<0.001)
	assert_true(copy.route(copy.point("tracks")))
	copy.move(Vector2.ZERO,10)
	assert_eq(copy.interact(),copy.world.hunt.fed)
	assert_ne(copy.interact(),copy.world.hunt.fed)
	save.carcass = [0,0]
	assert_false(copy.migrate_save(save))
	assert_eq(copy.hunt,6)
	save.carcass = ["x",34]
	assert_false(copy.migrate_save(save))


func test_hunt_support_gu_requires_slot_food_and_two_payments() -> void:
	_hunt()
	var light: String = "light_01"
	v.practice._add(light,true)
	assert_false(v.hunt_blade(true))
	v.practice.slots[1] = light
	v.practice.bag[light].food = 0
	assert_eq(v.light_slot(),-1)
	assert_false(v.hunt_blade(true))
	v.practice.bag[light].food = 2
	assert_eq(v.light_slot(),1)
	v.power = v.rules.cast_cost
	assert_false(v.hunt_blade(true))
	assert_eq(v.power,10.0)
	assert_eq(v.hunt,3)
	v.middle = v.rules.cast_cost
	assert_true(v.hunt_blade(true))
	assert_eq(v.hunt,5)
	assert_eq(v.power,0.0)
	assert_eq(v.middle,0.0)
	assert_false(v.hunt_blade(true))


func test_hunt_scene_gate_and_light_input() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	add_child_autofree(scene)
	v = scene.get("v")
	v.step = v.world.tasks.size()
	v.power = 44
	_hunt()
	v.hunt = 0
	var hud: VillageHud = scene.get("hud")
	assert_eq(hud.call("_focus_site"),v.world.hunt.entry)
	v.pos = v.point(v.world.hunt.entry)
	scene.call("_interact")
	assert_eq(v.hunt,1)
	for place: String in ["hamlet","camp"]:
		v.pos = v.point(place)
		scene.call("_interact")
	v.pos = v.point("tracks")
	v.practice._add("light_01",true)
	v.practice.slots[1] = "light_01"
	scene.call("_attack")
	scene.call("_process",0.08)
	assert_eq(v.rush.phase,"warn")
	for i: int in 5:
		scene.call("_process",0.08)
	scene.call("_attack")
	assert_eq(v.hunt,4)
	scene.call("_invoke",1)
	assert_eq(v.hunt,5)
	assert_eq(int(v.power),14)
	assert_eq(v.rush.phase,"")
	assert_eq(hud.toast,v.world.hunt.boost)


func test_hunt_repeat_from_save_and_timeout() -> void:
	_hunt()
	v.power = 10
	assert_true(v.hunt_blade())
	v.advance(0.7)
	var saved: Dictionary = v.snapshot()
	assert_true(v.migrate_save(JSON.parse_string(JSON.stringify(saved))))
	assert_eq(v.hunt,4)
	v.advance(0.05)
	assert_eq(v.rush.phase,"warn")
	assert_gt(v.rush.remaining,1.0)
	v.move(Vector2.DOWN,1.6)
	for frame: int in 36:
		v.advance(0.05)
	assert_eq(v.rush.phase,"open")
	assert_false(v.hunt_blade())
	assert_eq(v.hunt,4)
	v.advance(v.rules.boar.open)
	assert_eq(v.rush.phase,"warn")
	v.move(Vector2.DOWN,4.2)
	v.advance(0.05)
	assert_false(v.hunting())
	assert_eq(v.cultivate("rest"),"rested")
	assert_eq(v.hunt,4)
