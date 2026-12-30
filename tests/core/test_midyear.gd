extends GutTest

var v: VillageWalk


func before_each() -> void:
	v = VillageWalk.new()
	v.step = v.world.tasks.size()
	v.strikes = int(v.rules.hits)
	v.paid = true
	v.relic = v.world.inheritance.size()
	v.hunt = 6
	v.power = 44
	v.practice._add(v.world.hunt.gu,false)


func test_dorm_after_first_hunt() -> void:
	v.pos = v.point("dorm")
	v.interact()
	assert_eq(v.practice.count(v.world.hunt.gu),1)
	assert_eq(v.power,24.0)


func _go(id: String) -> void:
	assert_true(v.revealed(id),id)
	assert_true(v.route(v.point(id)),id)
	v.move(Vector2.ZERO,150)
	assert_eq(v.nearest(),id)


func _reload() -> void:
	var copy: VillageWalk = VillageWalk.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))))
	v = copy


func _field() -> void:
	v.practice.physique[v.world.hunt.gu] = 2
	_go("academy")
	v.interact()
	assert_eq(v.exam.stage,"field")
	_go("tracks")


func test_old_hunt_save_and_daily_training() -> void:
	var old: Dictionary = v.snapshot()
	old.erase("midyear")
	assert_true(v.migrate_save(old))
	assert_eq(v.exam.lead(v).id,"dorm")
	_go("dorm")
	var ui: Dictionary = v.world.midyear.ui
	v.power = 19
	assert_eq(v.interact(),ui.short)
	assert_eq(v.power,19.0)
	v.power = 44.0
	assert_eq(v.interact(),ui.bound)
	assert_eq(v.interact(),ui.trained)
	assert_eq(v.exam.force(v),1)
	assert_eq(v.hours,0.25)
	var food: int = v.practice.bag[v.world.hunt.gu].food
	_reload()
	assert_eq(v.exam.verb(v,"dorm"),ui.night)
	assert_eq(v.interact(),ui.dawn)
	assert_eq(v.hours,24.0)
	assert_eq(int(v.practice.bag[v.world.hunt.gu].food),food-1)
	assert_eq(v.interact(),ui.ready)
	_reload()
	assert_eq(v.exam.lead(v).id,"academy")
	assert_eq(v.exam.force(v),2)


func test_spar_and_dorm_share_one_daily_limit() -> void:
	_go("dorm")
	v.interact()
	v.practice.slots[0] = v.world.hunt.gu
	_go(v.world.arena.field)
	assert_true(v.spar.begin(v.world.arena,v.rules,v.pos))
	v.spar.invoke(v,0)
	assert_eq(v.exam.force(v),1)
	var power: float = v.power
	assert_eq(v.spar.invoke(v,0),v.world.midyear.ui.wait)
	assert_eq(v.power,power)
	v.spar.active = false
	_go("dorm")
	assert_eq(v.exam.verb(v,"dorm"),v.world.midyear.ui.night)


func test_close_throw_and_cached_tusks() -> void:
	_field()
	var ui: Dictionary = v.world.midyear.ui
	var start: int = v.stones
	v.power = 0
	assert_eq(v.exam.grapple(v),ui.baited)
	assert_eq(v.exam.grapple(v),"")
	v.move(Vector2.UP,2.6)
	v.advance(1.7)
	assert_eq(v.rush.phase,"open")
	assert_eq(v.exam.grapple(v),ui.far)
	v.move(v.pos.direction_to(v.prey()),v.pos.distance_to(v.prey())-1.0)
	var initial: Vector2 = v.prey()
	var power: float = v.power
	assert_eq(v.exam.grapple(v),ui.throw)
	assert_eq(v.power,power)
	assert_gt(initial.distance_to(v.prey()),1.0)
	assert_eq(v.hunt,5)
	var landing: Vector2 = v.prey()
	_reload()
	assert_lt(v.prey().distance_to(landing),0.01)
	_go("tracks")
	assert_eq(v.interact(),ui.found)
	assert_false(v.revealed("tusk_cache"))
	_go("red_circle")
	assert_eq(v.interact(),ui.portrait)
	_go("tusk_cache")
	assert_eq(v.interact(),ui.cache)
	_reload()
	assert_false(v.revealed("tusk_cache"))
	_go("king_pass")
	assert_eq(v.interact(),ui.risk)
	_go("weigh_tent")
	assert_eq(v.exam.score(v),18)
	v.interact()
	assert_eq(v.stones,start+180)
	_reload()
	v.interact()
	assert_eq(v.stones,start+180)
	_go("hall")
	assert_eq(v.interact(),ui.private % 30)
	_reload()
	v.interact()
	assert_eq(v.stones,start+210)
	assert_eq(v.exam.stage,"done")
	assert_true(v.exam.lead(v).is_empty())


func test_blade_and_direct_return_do_not_award_first() -> void:
	_field()
	assert_true(v.hunt_blade())
	assert_false(v.hunt_blade())
	v.advance(0.01)
	v.move(Vector2.UP,1.2)
	v.advance(1.7)
	assert_true(v.hunt_blade())
	_go("tracks")
	v.interact()
	_go("red_circle")
	v.interact()
	_go("king_pass")
	assert_eq(v.exam.verb(v,"king_pass"),v.world.midyear.ui.direct)
	v.interact()
	assert_false(v.revealed("tusk_cache"))
	_go("weigh_tent")
	var start: int = v.stones
	assert_eq(v.interact(),v.world.midyear.ui.plain % 20)
	_reload()
	assert_eq(v.stones,start+20)
	assert_eq(v.exam.stage,"done")
	assert_false(v.revealed("weigh_tent"))


func test_invalid_saves_do_not_advance_progress() -> void:
	_field()
	var bad: Dictionary = v.snapshot()
	bad.midyear.stage = "bonus"
	assert_false(v.migrate_save(bad))
	bad.midyear = {"stage":"field","trained_day":v.practice.day+1}
	assert_false(v.migrate_save(bad))
	bad.midyear = {"stage":"tree","collected":true}
	assert_false(v.migrate_save(bad))
	assert_eq(v.exam.stage,"field")
	assert_eq(v.hunt,3)


func test_hungry_sealed_or_capped_never_spends_resources() -> void:
	_go("dorm")
	var id: String = v.world.hunt.gu
	var ui: Dictionary = v.world.midyear.ui
	v.practice.bag[id].food = 0
	assert_eq(v.exam.verb(v,"dorm"),ui.check)
	assert_eq(v.interact(),ui.missing)
	v.practice.bag[id].food = 5
	v.practice.frozen[id] = 1
	assert_eq(v.interact(),ui.missing)
	assert_eq(v.power,44.0)
	assert_eq(v.exam.force(v),0)
	v.practice.frozen.clear()
	assert_eq(v.interact(),ui.bound)
	v.practice.physique[id] = int(v.practice.items[id].limit)
	v.practice.slots[0] = id
	_go(v.world.arena.field)
	assert_true(v.spar.begin(v.world.arena,v.rules,v.pos))
	assert_eq(v.spar.invoke(v,0),ui.cap)
	assert_eq(v.power,24.0)


func test_hit_cannot_throw_and_reentry_resets_warning() -> void:
	_field()
	v.exam.grapple(v)
	v.advance(1.62)
	assert_eq(v.rush.phase,"hit")
	assert_eq(v.exam.grapple(v),"")
	assert_eq(v.hunt,4)
	_reload()
	assert_eq(v.rush.phase,"")
	assert_false(v.hunt_blade())
	v.advance(0.05)
	assert_eq(v.rush.phase,"warn")
	assert_eq(v.exam.grapple(v),"")
	assert_eq(v.clue().title,v.world.midyear.field[1].title)


func test_scene_uses_same_melee_action_and_clickable_alternate_route() -> void:
	var scene: Node = load("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	_field()
	scene.set("v",v)
	add_child_autofree(scene)
	scene.set_process(false)
	scene.call("_action","punch")
	assert_eq(v.rush.phase,"warn")
	v.move(Vector2.UP,1.2)
	v.advance(1.7)
	v.move(v.pos.direction_to(v.prey()),1.35)
	scene.call("_action","punch")
	assert_eq(v.hunt,5)
	_go("tracks")
	scene.call("_interact")
	_go("red_circle")
	scene.call("_interact")
	var hud: VillageHud = scene.get("hud")
	assert_eq(hud._focus_site(),"tusk_cache")
	hud._hot["_direct"] = Rect2(0,0,20,20)
	assert_true(hud.click(Vector2(9,10)))
	v.move(Vector2.ZERO,150)
	assert_eq(v.nearest(),"king_pass")
	assert_eq(v.exam.stage,"choice")
	scene.call("_interact")
	assert_eq(v.exam.stage,"judge")
	assert_false(v.exam.collected)


func test_reset_run_and_map_view_midyear_labels() -> void:
	var scene: Node3D = load("res://scenes/village/guyue.tscn").instantiate() as Node3D
	scene.set("persist", false)
	add_child_autofree(scene)
	var walk: VillageWalk = scene.get("v") as VillageWalk
	walk.step = walk.world.tasks.size()
	walk.strikes = int(walk.rules.hits)
	walk.paid = true
	walk.relic = walk.world.inheritance.size()
	walk.hunt = 6
	walk.exam.stage = "choice"
	walk.exam.trained_day = 2
	walk.exam.collected = false

	# 在四处年中考核地标全部显露时，校验水墨卷轴舆图铭牌均已渲染且互不重叠。
	scene.call("_map")
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: VillageHud = scene.get("hud") as VillageHud
	var map_hot: Dictionary = hud.get("_hot") as Dictionary
	for mid: String in ["red_circle", "king_pass", "tusk_cache", "weigh_tent"]:
		assert_true(map_hot.has(mid), "水墨舆图应包含年中考核地标：%s" % mid)
	var rects: Array[Rect2] = []
	for pid: String in walk.world.places:
		if walk.local(pid) and walk.revealed(pid):
			var r: Rect2 = map_hot[pid] as Rect2
			for other: Rect2 in rects:
				assert_false(r.intersects(other), "年中考核期间舆图铭牌不应重叠：%s" % pid)
			rects.append(r)

	# 轮回/开始新世必须复位年中考核状态，防止跨世残留。
	walk.exam.collected = true
	walk.exam.stage = "king"
	walk.reset_run(true, 1)
	assert_eq(walk.exam.stage, "prepare")
	assert_eq(walk.exam.trained_day, 0)
	assert_false(walk.exam.collected)

