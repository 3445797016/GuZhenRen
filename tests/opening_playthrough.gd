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
	root.add_child(game)
	game.call("_begin_opening",1,false)
	for n: int in range(1,7):
		if n==4 or n==5:
			var village: VillageWalk = game.get("v")
			village.pos = village.point("hall" if n==4 else "spring")
			game.call("_begin_opening",n,false)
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
			if frames==10 and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				var shot: Image = root.get_texture().get_image()
				_expect(shot.save_png("user://opening_%d.png" % n)==OK,"capture")
		_expect(frames<1000,"stuck %d" % n)
		print("opening ",n," ticks ",frames)
	_expect(game.get("opening")==null,"return")
	var state: VillageWalk = game.get("v")
	_expect(state.step==2 and state.inside and state.power==state.rules.capacity,"aperture")
	game.queue_free()
	await process_frame
	quit(failures)
