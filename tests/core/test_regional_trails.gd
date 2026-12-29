extends GutTest

const Trail = preload("res://core/sim/south_trail.gd")


func test_regional_paths_and_choices() -> void:
	var field: Trail = Trail.new()
	var v: VillageWalk = VillageWalk.new()
	var visited: Array[String] = []
	var earned: int = 0
	var expected: int = 0
	assert_eq(field.catalog.size(),49)
	for id: String in field.extra.sites:
		visited.append(id)
		assert_true(field.enter(id),id)
		assert_eq(field.region,v.roads.data.sites[id][0])
		assert_eq(field.area.page,v.roads.data.pages[id])
		assert_eq(field.regional_size(),10)
		assert_eq(field.suggest(),id)
		assert_true(field.walkable(field.pos),id)
		if field.area.has("pool") or field.area.has("bridge"):
			assert_false(field.walkable(Vector2.ZERO),id)
		if field.area.get("island",false):
			assert_false(field.walkable(Vector2(18,14)))
		for i: int in [2,0,1,2]:
			assert_true(field.path_to(field.point(i)),id+str(i))
			for t: int in 600:
				if field.trail.is_empty():
					break
				field.move(Vector2.ZERO,0.31)
			assert_eq(field.nearby(),i,id)
			if field.nearby()!=i:
				continue
			if i==1:
				assert_true(field.inspect().get("choose",false),id)
				assert_eq(field.inspect(1-int(field.area.answer)).stones,0)
				assert_eq(field.progress.get(id),1)
			earned += int(field.inspect(int(field.area.answer)).stones)
			assert_eq(field.inspect().stones,0)
		expected += int(field.area.reward)
		assert_eq(field.progress.get(id),3,id)
		if visited.size()%10==0:
			assert_eq(field.suggest(),"home")
			assert_eq(field.completed(),10)
			expected += int(field.extra.bonus)
	assert_eq(earned,expected)
	var copy: Trail = Trail.new()
	assert_true(copy.restore(JSON.parse_string(JSON.stringify(field.snapshot())),visited))
	for id: String in visited:
		assert_true(copy.enter(id))
		assert_eq(copy.nearby(),2,id)
		assert_eq(copy.inspect().get("stones",-1),0)


func test_four_region_mainline() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	v.pos = v.point("gate")
	scene.call("_regions")
	var atlas: Control = scene.get("atlas")
	for id: String in v.south.extra.sites:
		atlas.call("choose",id)
		atlas.call("_action","go")
		for t: int in 32:
			atlas.call("_process",2.0)
		assert_eq(v.roads.at,id)
		atlas.call("_action","go")
		var stage: Node3D = scene.get("excursion")
		assert_not_null(stage)
		if stage==null:
			return
		assert_false(atlas.visible)
		await get_tree().process_frame
		for i: int in 3:
			stage.call("_go",i)
			for frame: int in 400:
				scene.call("_process",0.08)
				if v.south.trail.is_empty():
					break
			assert_eq(v.south.nearby(),i)
			stage.call("_use")
			if i==1:
				assert_true(stage.get("_choosing"))
				await get_tree().process_frame
				var key: InputEventKey = InputEventKey.new()
				key.pressed = true
				key.keycode = KEY_1 if v.south.area.answer==0 else KEY_2
				if v.south.region=="east":
					var click: InputEventMouseButton = InputEventMouseButton.new()
					click.button_index = MOUSE_BUTTON_LEFT
					click.pressed = true
					var boxes: Dictionary = stage.get("_buttons")
					var option: String = "first" if v.south.area.answer==0 else "second"
					assert_true(boxes.has(option),id)
					if boxes.has(option):
						click.position = boxes[option].get_center()
						scene.call("_unhandled_input",click)
				else:
					scene.call("_unhandled_input",key)
				assert_false(stage.get("_choosing"))
		assert_eq(v.south.progress.get(id,0),3)
		var copy: VillageWalk = VillageWalk.new()
		assert_true(copy.migrate_save(JSON.parse_string(JSON.stringify(v.snapshot()))),id)
		assert_eq(copy.roads.at,id)
		assert_eq(copy.stones,v.stones)
		assert_true(copy.south.enter(id))
		assert_eq(copy.south.nearby(),2)
		assert_eq(copy.south.inspect().stones,0)
		stage.emit_signal("leave",v.south.suggest())
		assert_true(atlas.visible)
		assert_eq(atlas.get("region"),v.south.region)
		await get_tree().process_frame
	atlas.call("_action","go")
	for t: int in 32:
		atlas.call("_process",2.0)
	assert_eq(v.roads.at,"home")
	assert_eq(v.south.completed(),10)


func test_previous_south_save_and_region_bonus() -> void:
	var field: Trail = Trail.new()
	var visited: Array[String] = ["home","bai"]
	var old: Dictionary = {"progress":{"bai":3},"positions":{"bai":[11,-6]}}
	assert_true(field.restore(old,visited))
	assert_true(field.enter("bai"))
	assert_eq(field.completed(),1)
	assert_eq(field.inspect().stones,0)
	assert_true(field.enter("cloud"))
	assert_eq(field.completed(),0)
	assert_eq(field.suggest(),"stairs")
	var invalid: Dictionary = field.snapshot()
	invalid.positions.bubble = [19,13]
	visited.append("bubble")
	assert_false(field.restore(invalid,visited))
	assert_true(field.enter("bai"))
	assert_eq(field.completed(),1)


func test_crescent_bank_and_saved_positions() -> void:
	var field: Trail = Trail.new()
	assert_true(field.enter("lake"))
	assert_false(field.walkable(Vector2(-1,-2)))
	assert_false(field.walkable(Vector2.ZERO))
	assert_true(field.walkable(Vector2(-1,1.5)))
	assert_false(field.walkable(Vector2(-5.5,1.5)))
	assert_false(field.walkable(Vector2(3.5,1.5)))
	assert_true(field.path_to(Vector2(-1,1.5)))
	for step: Vector2 in field.trail:
		assert_true(field.walkable(step))
	field.move(Vector2.ZERO,90.0)
	assert_eq(field.pos,Vector2(-1,1.5))
	var copy: Trail = Trail.new()
	var visited: Array[String] = ["lake"]
	assert_true(copy.restore(field.snapshot(),visited))
	assert_true(copy.enter("lake"))
	assert_eq(copy.pos,field.pos)
	for id: String in ["mist","moon"]:
		assert_true(field.enter(id))
		var pool: Array = field.area.pool
		assert_false(field.walkable(Vector2(pool[0],pool[1]+1.5)))
