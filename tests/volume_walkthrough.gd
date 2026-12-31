extends SceneTree
## 在内存内构造两个章节入口，沿真实主线寻路和交互。运行时不写入存档。
var game: Node
var v: VillageWalk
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


func _lesson(n: int) -> bool:
	game.call("_interact")
	var s: Variant = game.get("opening")
	if s==null or s.chapter!=n:
		return false
	s.leave.emit()
	if int(v.forest.volume.current().get("n",0))!=n or game.get("opening")!=null:
		return false
	game.call("_interact")
	s = game.get("opening")
	if s==null:
		return false
	s.set_process(false)
	s.act()
	if s.closed:
		return false
	for frame: int in range(900):
		var target: Vector2 = s.objective()
		match n:
			24:
				if s.page.phase==1:
					target = Vector2(575,510)
			26:
				if s.page.elder.x>=160:
					target = s.foot
			28:
				var side: int = 1-2*s.page.phase
				target = Vector2(640-side*70,520 if s.page.rival.x!=640 else 382)
		var delta: Vector2 = target-s.foot
		var axis := delta.normalized() if delta.length()>10 else Vector2.ZERO
		s.tick(axis*0.55 if n==32 else axis,0.04)
		if not s.closed:
			s.act()
		if s.closed:
			return int(v.forest.volume.current().get("n",200))==(98 if n==59 else n+1)
	return false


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
		if not _lesson(n):
			return false
		if n==115 and v.practice.stage!=1:
			return false
		if n==152 and v.practice.rank!=3:
			return false
		if n>=98 and row.has("gu") and v.practice.items[row.gu].rank<=v.practice.rank and not v.practice.bag.has(row.gu):
			return false
		if not _checkpoint(n):
			return false
		count += 1
		print("PASS ",n)
		return true
	return false


func _checkpoint(n: int) -> bool:
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.snapshot()))
	var target: String = v.destination()
	var state: Dictionary = v.forest.volume.finale()
	if n>=195:
		var legacy: Dictionary = data.duplicate(true)
		legacy.forest.erase("finale")
		var probe := VillageWalk.new()
		if not probe.migrate_save(legacy) or probe.forest.volume.finale()!=state:
			return false
		var bad: Dictionary = data.duplicate(true)
		bad.forest.finale.yin = not state.yin
		if probe.migrate_save(bad):
			return false
	if not v.migrate_save(data):
		return false
	if v.forest.volume.finale()!=state or v.destination()!=target:
		return false
	return int(v.forest.volume.current().get("n",200))==(98 if n==59 else n+1)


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
			v.practice._add(v.world.hunt.gu,true)
			v.practice.physique[v.world.hunt.gu] = int(v.practice.items[v.world.hunt.gu].limit)
		if not await _visit(n):
			push_error("FAIL %d at %s nearest %s objective %s" % [n,v.pos,v.nearest(),v.destination()])
			break
	print("CHECKPOINTS ",count)
	var ok: bool = count==138 and v.forest.volume.departed() and v.forest.volume.finale().bai_companion and v.destination()=="gate"
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)
