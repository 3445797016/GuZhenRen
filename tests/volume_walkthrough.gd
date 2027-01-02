extends SceneTree
## 从新档逐章推进并回读 JSON，不修改玩家文件。
const VolumeStage = preload("res://scenes/village/volume_stage.gd")
var game: Node
var v: VillageWalk
var count: int = 0
var report_dir: String
var shots: int = 0
var evidence: bool = false
var last_image: Image


func _proof(n: int, suffix: String) -> bool:
	if not evidence:
		return true
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image==null or image.is_empty() or image.get_width()<640:
		return false
	if image.save_jpg(report_dir.path_join("%03d_%s.jpg" % [n,suffix]),0.88)!=OK:
		return false
	image.resize(40,24)
	var changed: int = 0
	var lo: float = 1
	var hi: float = 0
	for y in range(3,20):
		for x in range(40):
			var c := image.get_pixel(x,y)
			lo = minf(lo,c.get_luminance())
			hi = maxf(hi,c.get_luminance())
			if last_image!=null and absf(c.get_luminance()-last_image.get_pixel(x,y).get_luminance())>0.025:
				changed += 1
	if hi-lo<0.05 or (suffix=="action" and changed==0):
		push_error("Blank or unchanged frame %d %s" % [n,suffix])
		return false
	last_image = image
	shots += 1
	return true


func _disk(n: int) -> Dictionary:
	var path := report_dir.path_join("%03d.json" % n)
	if not game.call("write_checkpoint",path):
		return {}
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not saved is Dictionary:
		return {}
	var probe := VillageWalk.new()
	if not probe.migrate_save(saved):
		push_error("Clean save load rejected chapter %d" % n)
		return {}
	if probe.destination()!=v.destination() or probe.step!=v.step or probe.inside!=v.inside or probe.pos.distance_to(v.pos)>0.005:
		return {}
	if probe.practice.rank!=v.practice.rank or probe.stones!=v.stones or probe.practice.bag!=v.practice.bag:
		return {}
	return saved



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
	await process_frame
	if not await _proof(n,"start"):
		return false
	var captured := false
	var battle := false
	if s.page is VolumeStage:
		for beat: Array in s.page.beats:
			if beat[0] in ["射","斩","护","躲","引","飞","封"]:
				battle = true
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
		var capture_now: bool = frame>=12
		if battle:
			capture_now = (s.page.mode in ["躲","引"] and s.page.active and s.page.wind>=0.28) or (s.page.last_action in ["射","斩","护","飞","封"] and s.page.impact>0 and s.page.impact<=0.23)
			if s.page.mode=="引" and s.page.active:
				capture_now = true
		elif n==184:
			capture_now = s.page.phase==1 and s.page.elapsed>=0.91
		elif n==185:
			capture_now = s.page.phase==4 and s.page.elapsed>=2.18
		elif n==186:
			capture_now = s.page.phase==1 and s.page.elapsed>=0.46
		elif n==187:
			capture_now = s.page.phase==4 and s.page.elapsed>=0.26
		elif n==188:
			capture_now = s.page.phase==4 and s.page.resting
		elif n==189:
			capture_now = s.page.phase==3 and s.page.elapsed>=1.24
		elif n==190:
			capture_now = s.page.phase==2 and s.page.elapsed>=0.54
		elif n==191:
			capture_now = s.page.phase==2 and s.page.elapsed>=1.63
		elif n==192:
			capture_now = s.page.phase==2 and s.page.elapsed>=1.1
		elif n==193:
			capture_now = s.page.phase==3 and s.page.elapsed>=3.26
		elif n==194:
			capture_now = s.page.phase==3 and s.page.harvest>=2.9
		elif n==195:
			capture_now = s.page.phase==3 and s.page.retreat and s.page.elapsed>=2.35
		elif n in [196,197,198,199]:
			capture_now = s.page.phase>=[2,2,3,3][n-196]
		elif n in [24,28,30,34,35,46,51,85]:
			capture_now = s.page.phase>=1
		if n==157:
			capture_now = s.page.last_action=="射" and s.page.impact>0 and s.page.impact<0.12
		if n==30 and s.page.wind>0.4:
			capture_now = true
		if not captured and not s.closed and capture_now:
			if not await _proof(n,"action"):
				return false
			captured = true
		if s.closed:
			return captured and int(v.forest.volume.current().get("n",200))==(n+1)
	return false


func _visit(n: int) -> bool:
	var story := v.forest.volume
	var row: Dictionary = story.current()
	if int(row.get("n",0))!=n:
		return false
	for attempt: int in range(4):
		var id: String = v.destination()
		print("ROUTE ",n," ",id," ",v.pos)
		if not _travel(id):
			return false
		if id!=row.id:
			game.call("_interact")
			continue
		if not await _lesson(n):
			return false
		if n==92 and v.practice.rank!=2:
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
	var data := _disk(n)
	if data.is_empty():
		return false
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
	return int(v.forest.volume.current().get("n",200))==(n+1)


func _opening(n: int) -> bool:
	if n in [4,5]:
		if not _travel(v.destination()):
			return false
		game.call("_interact")
	var scene: Variant = game.get("opening")
	if scene==null or scene.chapter!=n:
		return false
	scene.set_process(false)
	await process_frame
	if not await _proof(n,"start"):
		return false
	for frame: int in range(1100):
		if frame==[100,115,120,113,128,220][n-1] and not await _proof(n,"action"):
			return false
		var goal: Vector2 = scene.objective()
		var p: Vector2 = scene.foot
		scene.tick(p.direction_to(goal) if p.distance_to(goal)>5 else Vector2.ZERO,0.033)
		if game.get("opening")==scene and p.distance_to(goal)<12:
			scene.act()
		if game.get("opening")!=scene:
			var following: Variant = game.get("opening")
			if following!=null:
				following.set_process(false)
			if evidence and shots!=2*n:
				push_error("Missing opening action frame in chapter %d" % n)
				return false
			var copy := _disk(n)
			if copy.is_empty():
				return false
			if not v.migrate_save(copy):
				return false
			if n<=3 and v.opening_chapter!=n+1:
				return false
			if n==4 and v.step!=1:
				return false
			if n==5 and v.opening_chapter!=6:
				return false
			if n==6 and (v.step!=2 or v.forest.volume.chapter!=7):
				return false
			count += 1
			print("PASS ",n)
			return true
	return false


func _run() -> void:
	evidence = DisplayServer.get_name()!="headless"
	report_dir = OS.get_environment("GU_VOLUME_QA")
	if report_dir.is_empty():
		report_dir = ProjectSettings.globalize_path("user://volume_qa_%d" % Time.get_ticks_usec())
	if not report_dir.is_absolute_path() or DirAccess.dir_exists_absolute(report_dir) or DirAccess.make_dir_recursive_absolute(report_dir)!=OK:
		push_error("Expected a new local QA output directory")
		quit(2)
		return
	print("REPORT ",report_dir)
	game = load("res://scenes/village/guyue.tscn").instantiate()
	game.set("persist",false)
	game.set("play_opening",true)
	root.add_child(game)
	game.set_process(false)
	v = game.get("v")
	for n: int in range(1,200):
		var passed: bool
		if n<=6:
			passed = await _opening(n)
		else:
			passed = await _visit(n)
		if not passed:
			push_error("FAIL %d at %s nearest %s objective %s" % [n,v.pos,v.nearest(),v.destination()])
			break
	print("CHECKPOINTS ",count," SHOTS ",shots)
	var ok: bool = count==199 and (not evidence or shots==398) and v.forest.volume.departed() and v.forest.volume.finale().bai_companion and v.destination()=="gate"
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)


