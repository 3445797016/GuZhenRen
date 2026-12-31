extends RefCounted
## 第一卷。只保存下一章，临场交锋读档后重试。
var recall: int = 0
var chapter: int = 98
var cfg: Dictionary
var rules: Dictionary
var running: bool = false
var opening: bool = false
var target: Vector2
var axis: Vector2
var anchor: Vector2
var time_left: float = 0
var guard: int = 0
var turns: int = 0
var event: Dictionary = {}


func _init(world: Dictionary, balance: Dictionary) -> void:
	cfg = world.volume
	rules = balance.volume


func current() -> Dictionary:
	if recall>0:
		return cfg.rows[recall-1]
	return cfg.rows[chapter-1] if chapter<=cfg.rows.size() else {}


## 仅由已结算的章节推导。重试和中途退出不改动蛊袋或练功进度。
func finale() -> Dictionary:
	return {
		"reborn":chapter>=197,
		"blood_skull":chapter>=198,
		"yin":chapter>=198 and chapter<200,
		"yang":chapter>=198,
		"frozen":chapter>=199,
		"story_rank":1 if chapter>=199 else 3,
		"aptitude":90 if chapter>=199 else 43,
		"bai_companion":chapter>=200,
		"central_continent":chapter>=200
	} if chapter>=196 else {}


func departed() -> bool:
	return chapter>cfg.rows.size() and recall==0


func underground() -> bool:
	return current().get("id","") in ["stone_trace","forest_gate"]


func task(v: VillageWalk) -> Dictionary:
	if departed() and not v.inside:
		return {"id":"gate","title":cfg.ui.out,"key":"volume"}
	var row: Dictionary = current()
	if row.is_empty() or underground()!=v.in_forest() or v.inside!=v.in_forest():
		return {}
	return {"id":row.id,"key":"volume","title":cfg.ui.task % [int(row.n),row.title]}


func _warn(v: VillageWalk) -> void:
	opening = false
	target = v.pos
	axis = Vector2.DOWN.rotated(turns*PI/4)
	time_left = rules.windup


func start(v: VillageWalk) -> String:
	if running:
		return cfg.ui.blocked
	var row: Dictionary = current()
	if row.is_empty() or v.nearest()!=row.id:
		return ""
	if not row.has("event"):
		return _finish(v)
	event = cfg.events[row.event]
	anchor = v.point(row.id)
	v.trail.clear()
	turns = 0
	guard = int(rules.guard)
	running = true
	_warn(v)
	return cfg.ui.begin if event.hit else cfg.ui.dodge


func _finish(v: VillageWalk) -> String:
	var row: Dictionary = current()
	running = false
	opening = false
	if recall>0:
		recall = recall+1 if recall<59 else 0
		return row.note
	var p: GuPractice = v.practice
	if chapter<98:
		_settle_youth(v)
	if chapter==115 and p.rank==2 and not p.stone and p.stage==0:
		p.reset_wall()
		p.stage = 1
	if chapter==152 and p.rank==2 and not p.stone:
		p.reset_wall()
		p.rank = 3
		p.stage = 0
		p.wins = 0
		v.middle = 0
		v.power = 1
	if row.has("gu") and not p.bag.has(row.gu) and p.items[row.gu].rank<=p.rank:
		p._add(row.gu,false)
	chapter += 1
	return row.note


func danger(p: Vector2) -> bool:
	var d: Vector2 = p-target
	if event.shape=="line":
		return absf(d.dot(axis))<=rules.line and absf(d.cross(axis))<=rules.radius
	if event.shape=="ring":
		return d.length()<=rules.radius or d.length()>=rules.outer
	return d.length()<=rules.radius


func _success(v: VillageWalk) -> String:
	turns += 1
	if turns>=event.turns:
		return _finish(v)
	_warn(v)
	return cfg.ui.deflect


func counter(v: VillageWalk, melee: bool) -> String:
	if not running or not opening or v.pos.distance_to(anchor)>rules.leash:
		return ""
	if not melee and not v.spend_blade():
		return cfg.ui.short
	return _success(v)


func advance(v: VillageWalk, dt: float) -> String:
	if not running:
		return ""
	if v.pos.distance_to(anchor)>rules.leash or v.inside!=underground():
		running = false
		opening = false
		return cfg.ui.retry
	time_left -= dt
	if time_left>0:
		return ""
	if not opening and not danger(v.pos):
		if not event.hit:
			return _success(v)
		opening = true
		time_left = rules.window
		return cfg.ui.counter
	guard -= 1
	if guard<=0:
		running = false
		opening = false
		return cfg.ui.retry
	_warn(v)
	return cfg.ui.miss


## 独立场景完成才结算。旧档的 chapter 默认仍为 98，沿原任务链推进。
func _settle_youth(v: VillageWalk) -> void:
	var p: GuPractice = v.practice
	var milestones := {7:3,8:4,12:5,13:6,16:7,19:8,22:9}
	if milestones.has(chapter):
		while v.step<int(milestones[chapter]):
			v.stones += int(v.world.tasks[v.step].cost)
			v.step += 1
	match chapter:
		22:
			if not v.passed():
				v.strikes = int(v.rules.hits)
				v.stones += int(v.rules.prize)
		23:
			if not v.paid:
				v.paid = true
				v.stones += int(v.rules.allowance)
		59:
			v.relic = 2
		60:
			v.relic = 3
		62:
			var light: String = p.ids.get("小光蛊","")
			if light!="" and p.items[light].rank<=p.rank:
				p._add(light,false)
		63:
			v.relic = v.world.inheritance.size()
			if not p.bag.has(v.world.hunt.gu):
				p._add(v.world.hunt.gu,true)
		70:
			p.physique[v.world.hunt.gu] = maxi(int(p.physique.get(v.world.hunt.gu,0)),int(v.rules.midyear.lift))
		71:
			v.hunt = 6
		78:
			v.exam.stage = "done"
			v.exam.collected = true
		79:
			p.physique[v.world.hunt.gu] = int(p.items[v.world.hunt.gu].limit)
			if not p.bag.has(v.forest.cfg.skin):
				p._add(v.forest.cfg.skin,false)
			v.forest.taken = true
			v.forest.stage = VillageWalk.Forest.Step.OPEN
		80:
			v.forest.stage = VillageWalk.Forest.Step.TRACED
			p.jade += int(v.forest.rules.eyes)
		89:
			v.stones += 1
		92:
			if p.rank==1:
				p.reset_wall()
				p.rank = 2
				p.stage = 0
				p.wins = 0
				p.stone = false
				v.middle = 0
				v.power = 1
		97:
			v.forest.team.clear()
			v.forest.winter = v.forest.cfg.winter.size()
	if chapter>=81 and chapter<97:
		v.forest.winter = [3,4,4,4,5,5,6,9,11,13,15,16,18,20,21,21][chapter-81]
