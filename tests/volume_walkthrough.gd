extends SceneTree
## 在内存内构造两个章节入口，沿真实主线寻路和交互。运行时不写入存档。
var game: Node
var v: VillageWalk
var fights: int = 0
var count: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _travel(id: String) -> bool:
	game.call("_go",id)
	for frame: int in range(600):
		game.call("_process",0.06)
		if v.trail.is_empty() and game.get("_entrance_time")<=0:
			if v.nearest()==id:
				return true
			if frame%5==0:
				game.call("_go",id)
	return false


func _avoid() -> void:
	var f := v.forest.volume
	if f.opening:
		game.call("_action","punch")
	elif f.danger(v.pos) and v.trail.is_empty():
		var best: float = INF
		var goal: Vector2 = Vector2.INF
		for i: int in range(16):
			var p: Vector2 = f.target+Vector2.RIGHT.rotated(i*PI/8)*2
			if f.danger(p) or not v.walkable(p):
				continue
			var cost: float = p.distance_to(f.anchor)
			if cost<best and v.route(p):
				best = cost
				goal = p
		if goal.is_finite():
			v.route(goal)
	game.call("_process",0.06)


func _visit(n: int) -> bool:
	var story := v.forest.volume
	var row: Dictionary = story.current()
	if int(row.get("n",0))!=n:
		return false
	for attempt: int in range(4):
		var id: String = v.destination()
		if not _travel(id):
			return false
		if id!=row.id:
			game.call("_interact")
			continue
		var before: bool = row.has("event")
		if before:
			game.call("_interact")
			if not story.running:
				return false
			fights += 1
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg("user://route_%03d.jpg" % n,0.86)!=OK:
				return false
		if not before:
			game.call("_interact")
		for frame: int in range(250):
			if not story.running:
				break
			_avoid()
		if story.running or int(story.current().get("n",200))!=(98 if n==59 else n+1):
			return false
		count += 1
		print("PASS ",n," ",id)
		return true
	return false


func _run() -> void:
	game = load("res://scenes/village/guyue.tscn").instantiate()
	game.set("persist",false)
	root.add_child(game)
	game.set_process(false)
	v = game.get("v")
	v.step = v.world.tasks.size()
	v.strikes = int(v.rules.hits)
	v.paid = true
	v.forest.volume.recall = 24
	await process_frame
	for n: int in range(24,200):
		if n>=60 and n<98:
			continue
		if n==98:
			v.relic = v.world.inheritance.size()
			v.hunt = 6
			v.exam.stage = "done"
			v.forest.stage = 4
			v.forest.taken = true
			v.forest.winter = v.forest.cfg.winter.size()
			v.practice.rank = 2
		if not await _visit(n):
			push_error("FAIL %d at %s nearest %s objective %s" % [n,v.pos,v.nearest(),v.destination()])
			break
	print("TOTAL ",count," EVENTS ",fights)
	var ok: bool = count==138 and fights==25 and v.forest.volume.departed() and v.destination()=="gate"
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)
