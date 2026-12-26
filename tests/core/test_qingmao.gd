extends GutTest

const ROUTE: Array[int] = [0,0,0,0,1,0,1,0,1,1,0,0,0,0,0,0,0,0]


func test_every_choice_references_a_scene() -> void:
	var run: QingmaoRun = QingmaoRun.new()
	for key: String in run.book.pages:
		var page: Dictionary = run.book.pages[key]
		assert_between(int(page.art), 0, 7)
		for choice: Dictionary in page.choices:
			assert_true(run.book.pages.has(choice.to))
			for stat: String in choice.get("delta", {}):
				assert_true(run.stats.has(stat))


func test_aperture_estate_and_inheritance() -> void:
	var run: QingmaoRun = QingmaoRun.new()
	assert_true(run.restore(ROUTE.slice(0, 4)))
	assert_eq(int(run.stats.low), 44)
	assert_eq(int(run.stats.stones), 6)
	assert_true(run.choose(0))
	assert_eq(int(run.stats.stones), 206)
	assert_false(run.choose(0))
	run.back()
	assert_eq(int(run.stats.stones), 6)
	assert_true(run.restore(ROUTE.slice(0, 7)))
	assert_eq(int(run.stats.stones), 2)
	assert_true(run.restore(ROUTE.slice(0, 11)))
	assert_eq(int(run.stats.stones), 17)
	assert_true(run.restore(ROUTE.slice(0, 16)))
	assert_eq(float(run.stats.stones), 36.5)
	assert_eq(run.page, "prize")


func test_three_blades_and_restoring_checkpoint() -> void:
	var run: QingmaoRun = QingmaoRun.new()
	assert_true(run.restore(ROUTE))
	assert_eq(run.page, "exam")
	assert_eq(int(run.stats.stones), 20)
	assert_false(run.fire(0.5))
	assert_true(run.fire(1.16))
	var copy: QingmaoRun = QingmaoRun.new()
	assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(run.snapshot()))))
	assert_eq(int(copy.stats.low), 44)
	assert_eq(copy.shots, 0)
	assert_true(run.fire(2.33))
	assert_eq(run.page, "canon")
	assert_eq(int(run.stats.low), 14)
	assert_eq(int(run.stats.stones), 33)
	assert_false(run.fire(3.49))
	assert_true(copy.migrate_save(run.snapshot()))
	assert_eq(copy.stats, run.stats)
	copy.back()
	assert_eq(copy.page, "exam")
	assert_eq(int(copy.stats.stones), 20)


func test_straw_heals_and_only_weekly_allowance_remains() -> void:
	var run: QingmaoRun = QingmaoRun.new()
	assert_true(run.restore(ROUTE))
	run.fire(0.5)
	run.fire(1.16)
	run.fire(3.49)
	assert_eq(run.page, "loss")
	assert_eq(int(run.stats.stones), 23)


func test_feed_and_condense_for_four_nights() -> void:
	var run: QingmaoRun = QingmaoRun.new()
	assert_true(run.restore(ROUTE + [-1,0]))
	assert_false(run.choose(2))
	assert_true(run.choose(0))
	assert_true(run.choose(0))
	assert_false(run.choose(0))
	assert_true(run.choose(1))
	assert_false(run.choose(1))
	assert_true(run.choose(2))
	assert_false(run.choose(1))
	assert_true(run.choose(0))
	assert_eq(int(run.stats.low), 24)
	assert_eq(int(run.stats.high), 5)
	assert_true(run.choose(0))
	assert_false(run.choose(0))
	assert_true(run.choose(1))
	assert_true(run.choose(1))
	assert_eq(run.page, "end")
	assert_eq(int(run.stats.petals), 4)
	assert_eq(int(run.stats.wine), 0)
	assert_eq(int(run.stats.high), 20)
	assert_eq(int(run.stats.stones), 27)


func test_bad_save_does_not_change_progress() -> void:
	var run: QingmaoRun = QingmaoRun.new()
	run.choose(0)
	for bad: Variant in [[-1], [55], [0, 1.5], ["0"], [0, null], {}, null]:
		assert_false(run.restore(bad))
	assert_false(run.migrate_save({"save_version": 20, "history": []}))
	assert_eq(run.page, "river")


func test_main_scene_choices_menu_and_exam_replay() -> void:
	var ui: Control = (load("res://scenes/qingmao/qingmao.tscn") as PackedScene).instantiate() as Control
	ui.set("persist", false)
	add_child_autofree(ui)
	var run: QingmaoRun = ui.get("run")
	var stage: QingmaoStage = ui.get("stage")
	var keys: Array = ui.get("_keys")
	assert_eq(run.page, "rain")
	for index: int in ROUTE:
		keys[index].pressed.emit()
		await get_tree().process_frame
	assert_eq(run.page, "exam")
	ui.call("_open", "memory")
	assert_true(stage.frozen)
	ui.call("_shoot")
	assert_eq(run.shots, 0)
	ui.call("_open", "")
	stage.clock = 0.0
	ui.call("_shoot", true)
	assert_eq(int(run.stats.low), 34)
	stage.clock = 1.16
	ui.call("_shoot")
	stage.clock = 2.33
	ui.call("_shoot")
	assert_eq(run.page, "canon")
	ui.call("_undo")
	assert_eq(run.page, "exam")
	assert_eq(int(run.stats.low), 44)
	assert_eq(int(run.stats.stones), 20)
	ui.call("_reset")
	assert_eq(run.page, "rain")
	assert_eq(stage.run, run)


func test_wrong_turns_and_alternate_training_are_reversible() -> void:
	var run: QingmaoRun = QingmaoRun.new()
	for count: int in [4, 6, 7, 8, 9, 15]:
		assert_true(run.restore(ROUTE.slice(0, count)))
		var before: Dictionary = run.stats.duplicate()
		assert_true(run.choose(1 - ROUTE[count]))
		assert_true(run.current().get("fail", false))
		run.back()
		assert_eq(run.stats, before)
	assert_true(run.restore(ROUTE + [-2,0,0,0,1,2,0,0,2,0]))
	assert_eq(int(run.stats.high), 15)
	assert_lt(int(run.stats.low + run.stats.high), 45)
	assert_eq(run.page, "end")
