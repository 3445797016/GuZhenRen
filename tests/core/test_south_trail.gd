extends GutTest

const Guide = preload("res://scenes/village/region_guide.gd")
const Trail = preload("res://core/sim/south_trail.gd")


func test_nine_routes_and_rewards() -> void:
	var field: Trail = Trail.new()
	var total: int = 0
	var visited: Array[String] = []
	assert_false(field.enter("home"))
	for id: String in field.data.sites:
		visited.append(id)
		assert_true(field.enter(id))
		assert_true(field.walkable(field.pos),id)
		if field.area.has("bridge"):
			assert_false(field.walkable(Vector2.ZERO))
			assert_true(field.walkable(Vector2(field.area.bridge[0],0)))
		for i: int in [2,0,1,2]:
			assert_true(field.path_to(field.point(i)),id)
			for tick: int in 500:
				if field.trail.is_empty():
					break
				field.move(Vector2.ZERO,0.32)
			assert_eq(field.nearby(),i,id)
			var reward: Dictionary = field.inspect()
			assert_false(reward.is_empty(),id)
			total += int(reward.get("stones",0))
			assert_eq(field.inspect().get("stones",-1),0)
		assert_eq(field.progress.get(id),3)
	assert_eq(field.completed(),9)
	assert_eq(field.suggest(),"home")
	assert_eq(total,37)
	var restored: Trail = Trail.new()
	assert_true(restored.restore(JSON.parse_string(JSON.stringify(field.snapshot())),visited))
	assert_eq(restored.completed(),9)
	assert_true(restored.enter("red"))
	assert_eq(restored.nearby(),2)
	assert_eq(restored.inspect().stones,0)
	var invalid: Dictionary = restored.snapshot()
	invalid.positions.red = [0,0]
	assert_false(restored.restore(invalid,visited))
	assert_false(restored.restore(field.snapshot(),[]))
	assert_eq(restored.completed(),9)


func test_south_mainline() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	v.pos = v.point("gate")
	scene.call("_regions")
	var atlas: Control = scene.get("atlas")
	for id: String in v.south.data.sites:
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
		await get_tree().process_frame
	atlas.call("_action","go")
	for t: int in 32:
		atlas.call("_process",2.0)
	assert_eq(v.roads.at,"home")
	assert_eq(v.south.completed(),9)


func test_minimap_routes_without_click_through() -> void:
	var scene: Node3D = preload("res://scenes/village/guyue.tscn").instantiate()
	scene.set("persist",false)
	add_child_autofree(scene)
	var v: VillageWalk = scene.get("v")
	assert_true(v.south.enter("bai"))
	var stage: Node3D = preload("res://scenes/village/south_stage.gd").new()
	scene.add_child(stage)
	stage.call("begin",v,scene.get("art"),scene.get("cam"))
	await get_tree().process_frame
	await get_tree().process_frame
	var targets: Dictionary = stage.get("_buttons")
	assert_true(targets.has("mini"))
	if not targets.has("mini"):
		return
	var frame: Rect2 = targets.mini
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = frame.get_center()+v.south.point(1)*Guide.SCALE+Vector2(3,2)
	stage.call("handle",click)
	assert_false(v.south.trail.is_empty())
	if v.south.trail.is_empty():
		return
	assert_eq(v.south.trail[-1],v.south.point(1))
	var current: PackedVector2Array = v.south.trail.duplicate()
	click.position = frame.get_center()
	stage.call("handle",click)
	assert_eq(v.south.trail,current)
	click.position = frame.get_center()+Vector2(-9,0)*Guide.SCALE
	stage.call("handle",click)
	assert_eq(v.south.trail[-1],Vector2(-9,0))
	click.button_index = MOUSE_BUTTON_RIGHT
	stage.call("handle",click)
	assert_true(v.south.trail.is_empty())
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = targets.objective.get_center()
	stage.call("handle",click)
	assert_false(v.south.trail.is_empty())
	v.south.move(Vector2.RIGHT,0.1)
	assert_true(v.south.trail.is_empty())
	stage.call("handle",click)
	for tick: int in 200:
		if v.south.trail.is_empty():
			break
		v.south.move(Vector2.ZERO,0.25)
	assert_eq(v.south.nearby(),0)
	stage.call("handle",click)
	assert_eq(v.south.progress.get("bai",0),1)


func test_preview_crosses_a_bridge_without_retargeting() -> void:
	var field: Trail = Trail.new()
	assert_true(field.enter("shark"))
	assert_true(field.path_to(field.point(0)))
	var prior: PackedVector2Array = field.trail.duplicate()
	var route: PackedVector2Array = field.preview(Vector2(0,-7))
	assert_false(route.is_empty())
	var across: bool = false
	for point: Vector2 in route:
		assert_true(field.walkable(point))
		if absf(point.y)<0.1:
			across = true
	assert_true(across)
	assert_true(Guide.metres(field.pos,route)>ceili(field.pos.distance_to(Vector2(0,-7))))
	assert_eq(field.trail,prior)
	assert_false(field.path_to(Vector2.ZERO))
	assert_eq(field.trail,prior)
