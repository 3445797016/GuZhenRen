extends SceneTree
## godot --path . --script res://tests/opening_playthrough.gd
## 走真实场景的移动、交互、切换与绘制路径，不触碰玩家存档。
var game: Node
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	game = load("res://scenes/village/guyue.tscn").instantiate()
	game.set("persist",false)
	game.set("play_opening",true)
	root.add_child(game)
	game.set_process(false)
	for n: int in range(1,7):
		if n==4 or n==5:
			var village: VillageWalk = game.get("v")
			var site: String = "hall" if n==4 else "spring"
			_expect(village.destination()==site,site+" objective")
			game.call("_go",site)
			_expect(not village.trail.is_empty(),site+" route")
			for i: int in range(600):
				game.call("_process",0.05)
				if village.trail.is_empty() and game.get("_entrance_time")<=0:
					break
			_expect(village.nearest()==site,site+" arrival")
			game.call("_interact")
		await process_frame
		var stage: Control = game.get("opening")
		if not is_instance_valid(stage) or int(stage.get("chapter"))!=n:
			_expect(false,"chapter %d" % n)
			break
		stage.set_process(false)
		var frames: int = 0
		while is_instance_valid(stage) and game.get("opening")==stage and frames<1000:
			var goal: Vector2 = stage.call("objective")
			var pos: Vector2 = stage.get("foot")
			var direction: Vector2 = pos.direction_to(goal) if pos.distance_to(goal)>5 else Vector2.ZERO
			stage.call("tick",direction,0.033)
			if game.get("opening")==stage and pos.distance_to(goal)<12:
				stage.call("act")
			frames += 1
			if frames in [10,[100,115,120,113,128,220][n-1]] and game.get("opening")==stage and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				var shot: Image = root.get_texture().get_image()
				_expect(shot.save_png(("user://opening_%d.png" if frames==10 else "user://action_%d.png") % n)==OK,"capture")
		_expect(frames<1000,"stuck %d" % n)
		print("opening ",n," ticks ",frames)
		var walk: VillageWalk = game.get("v")
		var saved: Dictionary = JSON.parse_string(JSON.stringify(walk.snapshot()))
		var copy: VillageWalk = VillageWalk.new()
		_expect(copy.migrate_save(saved),"reload %d" % n)
		_expect(copy.opening_chapter==walk.opening_chapter and copy.step==walk.step and copy.inside==walk.inside,"checkpoint %d" % n)
	_expect(game.get("opening")==null,"return")
	var state: VillageWalk = game.get("v")
	_expect(state.step==2 and state.inside and state.power==state.rules.capacity,"aperture")
	var previous: Dictionary = state.snapshot()
	for index: int in range(1,7):
		game.call("_revisit",index)
		game.call("_opening_end")
		_expect(state.snapshot()==previous,"replay %d" % index)
	previous.erase("opening_chapter")
	var legacy: VillageWalk = VillageWalk.new()
	_expect(legacy.migrate_save(previous) and legacy.opening_chapter==4,"legacy")
	game.queue_free()
	await process_frame
	quit(failures)
