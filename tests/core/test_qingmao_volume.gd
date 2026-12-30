extends GutTest

var v: VillageWalk

func before_each() -> void:
	v = VillageWalk.new()
	v.exam.stage = "done"
	v.forest.stage = 4
	v.forest.taken = true
	v.relic = v.world.inheritance.size()
	v.forest.winter = v.forest.cfg.winter.size()
	v.practice.rank = 2
	v.step = v.world.tasks.size()
	v.hunt = 6
	v.paid = true
	v.strikes = int(v.rules.hits)


func test_volume_and_legacy_start() -> void:
	assert_eq(v.world.volume.rows.size(),199)
	assert_eq(v.destination(),"room")
	var old: Dictionary = v.forest.snapshot()
	old.erase("chapter")
	var copy := preload("res://core/sim/stone_forest.gd").new(v.world,v.rules)
	assert_true(copy.restore(old,1,v.blocks))
	assert_eq(copy.volume.chapter,98)
	old.chapter = 201
	assert_false(copy.restore(old,1,v.blocks))
	old.chapter = 103
	old.winter = 0
	assert_false(copy.restore(old,1,v.blocks))


func test_chapter_sequence_and_rewards() -> void:
	var story := v.forest.volume
	for number: int in range(98,200):
		var row: Dictionary = story.current()
		assert_eq(int(row.n),number)
		assert_true(v.world.places.has(row.id))
		v.inside = row.id in ["stone_trace","forest_gate"]
		v.pos = v.point(row.id)
		v._build_grid()
		assert_eq(v.destination(),row.id)
		assert_ne(v.interact(),"")
		if row.has("event"):
			assert_eq(story.chapter,number)
			assert_true(story.running)
			for pulse: int in range(10):
				if not story.running:
					break
				v.pos = story.target+story.axis.orthogonal()*2*(1 if pulse%2==0 else -1)
				story.advance(v,story.time_left+0.01)
				if story.opening:
					story.counter(v,true)
		assert_eq(story.chapter,number+1)
		if number==103:
			assert_true(v.practice.bag.has("heal_03"))
	assert_eq(v.practice.rank,3)
	assert_true(story.current().is_empty())
	assert_eq(v.destination(),"gate")


func test_failed_wave_cannot_skip_or_replay_reward() -> void:
	var story := v.forest.volume
	story.chapter = 99
	v.pos = v.point("grove")
	v.interact()
	for i: int in range(4):
		if story.running:
			story.advance(v,story.time_left+0.01)
	assert_false(story.running)
	assert_eq(story.chapter,99)
	assert_eq(story.counter(v,true),"")
	assert_false(v.practice.bag.has("heal_03"))



func test_old_cases_return_to_live_story() -> void:
	var story := v.forest.volume
	story.recall = 24
	var before: int = v.stones
	for number: int in range(24,60):
		assert_eq(story.recall,number)
		v.pos = v.point(story.current().id)
		assert_ne(v.interact(),"")
		for pulse: int in range(3):
			if not story.running:
				break
			v.pos = story.target+story.axis.orthogonal()*2
			story.advance(v,story.time_left+0.01)
			assert_true(story.opening)
			story.counter(v,true)
	assert_eq(story.recall,0)
	assert_eq(story.chapter,98)
	assert_eq(v.stones,before)
