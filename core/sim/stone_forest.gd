extends RefCounted
## 花酒遗藏第二段。村落仍拥有角色、空窍和时钟。仅场内追击在退出或读档时重置。
const Pack = preload("res://core/combat/jade_pack.gd")
enum Step { SEALED, CHAMBER, OPEN, JADE, TRACED }
const Volume = preload("res://core/sim/qingmao_volume.gd")
var volume: Volume
const Team = preload("res://core/combat/village_team.gd")
var team: Team = Team.new()
var winter: int = 0
var stage: int = Step.SEALED
var cfg: Dictionary
var rules: Dictionary
var bounds: Rect2
var nests: PackedVector2Array = []
var active: Dictionary = {}
var loot: Dictionary = {}
var cleared: Dictionary = {}
var guard: int
var shield: float = 0.0
var stagger: float = 0.0
var taken: bool = false
var aim: Vector2
var fired: bool = false


func _init(world: Dictionary, balance: Dictionary) -> void:
	volume = Volume.new(world,balance)
	cfg = world.stone_forest
	rules = balance.forest
	guard = int(rules.guard)
	var rect: Array = cfg.bounds
	bounds = Rect2(rect[0],rect[1],rect[2]-rect[0],rect[3]-rect[1])
	for key: String in ["entrance","exit","flower","door","scout","drop","trace"]:
		if not world.places.has(cfg[key]):
			push_error(VillageWalk.FILE+".stone_forest."+key)
	for row: Array in cfg.columns:
		nests.append(Vector2(row[0],row[1]))


## 全图碰撞在密室未开门时截止于石门。
func area(at_stage: int) -> Rect2:
	if at_stage>=Step.OPEN:
		return bounds
	return Rect2(bounds.position.x,cfg.threshold,bounds.size.x,bounds.end.y-cfg.threshold)


## 最近的一对玉眼只在石像碎裂后才能拾取。
func closest(pos: Vector2) -> int:
	var best: int = -1
	var distance: float = INF
	for i: int in loot:
		var row: Dictionary = loot[i]
		var d: float = pos.distance_squared_to(row.at)
		if row.wait<=0 and d<distance:
			best = i
			distance = d
	return best


## 当前目标与交互条件分开，允许中途退出、补给、重返。
func task(v: VillageWalk) -> Dictionary:
	if volume.chapter<98 and not v.spar.active:
		if v.in_forest() and not volume.underground():
			return {"id":cfg.exit,"title":cfg.ui.home,"key":"exit"}
		if v.inside and not v.in_forest():
			return {"id":v.world.exit,"title":"沿石梯返回学堂","key":"stairs"}
		if volume.underground() and not v.in_forest():
			return {"id":cfg.entrance,"title":cfg.titles.enter,"key":"enter"}
		return volume.task(v)
	if volume.recall>0 and not v.spar.active:
		return volume.task(v)
	if v.exam.stage!="done" or v.spar.active:
		return {}
	if stage==Step.TRACED and winter==cfg.winter.size():
		var next: Dictionary = volume.task(v)
		if not next.is_empty():
			return next
		if volume.underground() and not v.inside:
			return {"id":cfg.entrance,"key":"enter","title":cfg.titles.enter}
	var key: String
	var id: String
	if v.in_forest():
		if stage==Step.CHAMBER:
			key = "flower" if not taken else "door"
		elif closest(v.pos)>=0:
			key = "drop"
		elif stage==Step.OPEN:
			key = "scout"
		elif stage==Step.JADE:
			key = "trace"
		else:
			key = "exit"
		id = cfg[key]
	elif v.inside:
		return {}
	elif stage==Step.TRACED:
		if winter>=cfg.winter.size():
			return {}
		var stop: Dictionary = cfg.winter[winter]
		return {"id":stop.id,"title":stop.title,"key":"winter"}
	elif v.exam.force(v)<v.practice.items[v.world.hunt.gu].limit:
		key = "build"
		id = v.world.midyear.leads.prepare.id
	else:
		key = "push" if stage==Step.SEALED else "enter"
		id = cfg.entrance
	return {"id":id,"title":cfg.titles[key],"key":key}


## 石门打开前，不泄漏石林中的目标和拾取点。
func revealed(v: VillageWalk, id: String) -> bool:
	if not v.in_forest():
		return false
	if id==cfg.drop:
		return closest(v.pos)>=0
	if id==cfg.flower:
		return not taken
	if id==cfg.scout or id==cfg.trace:
		return stage>=Step.OPEN
	return true


## 显示即将执行的动作。
func verb(v: VillageWalk, id: String) -> String:
	if volume.chapter<98:
		var lead_now: Dictionary = task(v)
		if lead_now.get("id","")!=id:
			return ""
		return volume.current().verb if lead_now.key=="volume" else lead_now.title
	if volume.recall>0 and not v.spar.active:
		return volume.current().verb if volume.current().id==id else ""
	if v.exam.stage!="done" or v.spar.active:
		return ""
	if stage==Step.TRACED and winter==cfg.winter.size() and volume.task(v).get("id","")==id and id!="":
		return volume.cfg.ui.done if volume.departed() else volume.current().verb
	if v.in_forest():
		for key: String in ["exit","flower","door","scout","drop","trace"]:
			if id==cfg[key] and revealed(v,id):
				if key=="door" and stage>=Step.OPEN or key=="trace" and stage!=Step.JADE:
					return ""
				return cfg.ui[key]
	elif not v.inside:
		var lead: Dictionary = task(v)
		if id==cfg.entrance and stage>=Step.CHAMBER:
			return cfg.ui.enter
		if lead.get("id","")==id and not lead.is_empty():
			if lead.key=="winter":
				if id=="dorm" and _needs_training(v):
					return cfg.ui.recover if not _can_wash(v) else cfg.ui.wash
				var stop: Dictionary = cfg.winter[winter]
				if stop.get("breakthrough",false) and v.practice.rank<2 and v.practice.wall>0 and v.power<v.practice.wall_target()-v.practice.wall and v.stones>0 and v.practice.crystal():
					return cfg.squad.channel
				return stop.verb
			return v.exam.training_verb(v) if lead.key=="build" else cfg.ui[lead.key]
	return ""


func final_ready() -> bool:
	return volume.chapter>=98 and stage==Step.TRACED and winter<cfg.winter.size() and cfg.winter[winter].get("duel",false)


## 决战只推进一次，不套用日常切磋的奖励。
func finish_final(v: VillageWalk) -> String:
	if not final_ready() or not v.spar.final_exam or v.spar.active or v.spar.enemy_guard!=0:
		return ""
	v.spar.final_exam = false
	winter += 1
	return cfg.ui.victory


func _needs_training(v: VillageWalk) -> bool:
	return v.practice.rank==1 and not v.practice.stone and v.practice.stage<v.practice.book.stages.size()-1


func _can_wash(v: VillageWalk) -> bool:
	return v.middle>=v.rules.brew_yield or v.power>=v.rules.cast_cost


func _reset() -> void:
	active.clear()
	shield = 0
	stagger = 0
	guard = int(rules.guard)


## 只处理当前脚下的探索交互，不代替玩家战斗。
func interact(v: VillageWalk, id: String) -> String:
	if volume.chapter<98:
		var lead_now: Dictionary = task(v)
		if lead_now.get("id","")!=id:
			return volume.cfg.ui.guide
		if lead_now.key=="stairs":
			return ""
		if lead_now.key=="volume":
			return volume.current().verb
	if volume.running:
		return volume.cfg.ui.blocked
	if volume.recall>0 and not v.spar.active:
		return volume.start(v) if volume.current().id==id else volume.cfg.ui.guide
	if stage==Step.TRACED and winter==cfg.winter.size() and volume.task(v).get("id","")==id and id!="" and not v.spar.active:
		if volume.departed():
			return volume.cfg.ui.done
		active.clear()
		return volume.start(v)
	if verb(v,id)=="":
		return ""
	var ui: Dictionary = cfg.ui
	if not v.in_forest():
		if stage==Step.TRACED and id!=cfg.entrance:
			if id=="dorm" and _needs_training(v):
				if _can_wash(v):
					return v.wash()
				var result: String = v.cultivate("rest")
				return ui.rested if result=="rested" else v.practice.ui.power
			var stop: Dictionary = cfg.winter[winter]
			if stop.get("breakthrough",false) and v.practice.rank<2:
				if v.practice.stone:
					return cfg.squad.locked
				var msg: String
				if v.practice.crystal() and v.practice.wall>0 and v.power<v.practice.wall_target()-v.practice.wall:
					if v.stones<1:
						return v.practice.ui.short
					msg = v.wash(true)
				elif (v.practice.crystal() and v.power>=1) or (not v.practice.crystal() and _can_wash(v)):
					msg = v.wash()
				else:
					v.cultivate("rest")
					return cfg.squad.recover
				if v.practice.rank<2:
					return msg
				winter += 1
				return msg+" "+stop.note
			if stop.get("claim",false) and v.practice.rank<2:
				return v.practice.ui.condition
			if stop.get("battle",false):
				if not team.ready():
					return cfg.squad.wait
				team.holding = true
			if stop.get("release",false):
				team.clear()
			if final_ready():
				if not v.spar.begin(v.world.arena,v.rules,v.pos):
					return ui.retry
				v.spar.final_exam = true
				v.spar.enemy_rank = 2
				return stop.note
			v.stones += int(stop.get("share",0))
			var note: String = stop.note
			winter += 1
			return note % v.practice.realm() if note.contains("%s") else note
		if id!=cfg.entrance:
			return v.exam.train(v)
		var first: bool = stage==Step.SEALED
		if first:
			stage = Step.CHAMBER
		v.inside = true
		v.pos = v.point(cfg.exit)
		v.facing = Vector2.UP
		v._build_grid()
		return ui.arrival if first else ui["return"]
	if id==cfg.exit:
		_reset()
		v.inside = false
		v.pos = v.point(cfg.entrance)
		v.facing = Vector2.DOWN
		v._build_grid()
		return ui.home
	if id==cfg.flower:
		v.practice._add(cfg.skin,false)
		taken = true
		return ui.first
	if id==cfg.door:
		if not taken:
			return ui.locked
		stage = Step.OPEN
		v._build_grid()
		return ui.opened
	if id==cfg.drop:
		var index: int = closest(v.pos)
		if index<0 or v.pos.distance_to(loot[index].at)>v.rules.reach:
			return ""
		loot.erase(index)
		v.practice.jade += int(rules.eyes)
		stage = maxi(stage,Step.JADE)
		return ui.found
	if id==cfg.trace:
		stage = Step.TRACED
		return ui.trail
	return v.world.places[id].desc


func _available(i: int, day: int) -> bool:
	return not loot.has(i) and int(cleared.get(i,0))<day


func _wake(i: int, v: VillageWalk, alarm: bool) -> void:
	active[i] = Pack.new(nests[i],v.pos,rules,alarm,v.walkable)


## 靠近两根石柱会同时惊动两群，退远后各自归巢。
func advance(v: VillageWalk, dt: float) -> String:
	if volume.chapter<98 and v.in_forest():
		return ""
	if volume.running:
		return volume.advance(v,dt)
	if stage==Step.TRACED:
		if v.inside or v.spar.active or winter>=cfg.winter.size():
			if team.group!="":
				team.clear()
		else:
			team.advance(v,cfg.winter[winter],dt)
	if stage<Step.OPEN or not v.in_forest():
		return ""
	var ui: Dictionary = cfg.ui
	var message: String = ""
	for i: int in loot:
		loot[i].wait = maxf(0,loot[i].wait-dt)
	var left: float = dt
	while left>0:
		var span: float = minf(left,rules.tick)
		left -= span
		shield = maxf(0,shield-span)
		stagger = maxf(0,stagger-span)
		for i: int in nests.size():
			var d: float = nests[i].distance_to(v.pos)
			if active.has(i) and (d>rules.chase or v.pos.y>=cfg.threshold):
				active.erase(i)
				if active.is_empty():
					message = ui.flee
				continue
			if not active.has(i):
				if d<=rules.alert and _available(i,v.practice.day):
					_wake(i,v,true)
					message = ui.group if active.size()>1 else ui.alert
				continue
			var pack: Pack = active[i]
			if not pack.advance(span,v.pos,v.walkable):
				continue
			if shield>0:
				shield = 0.0
				message = ui.blocked
			else:
				guard -= 1
				stagger = rules.stun
				v.trail.clear()
				message = ui.hit
				if guard<=0:
					_reset()
					v.pos = v.point(cfg.exit)
					return ui.out
	return message


## 护体使用已炼化、未断粮的玉皮蛊，只为下一次命中付费一次。
func protect(v: VillageWalk) -> String:
	if not v.in_forest() or stage<Step.OPEN:
		return ""
	if shield>0:
		return cfg.ui.guarded
	if stagger>0:
		return cfg.ui.stun
	if v.practice.count(cfg.skin)==0:
		return cfg.ui.bound
	var cost: int = int(v.practice.b.gu_cost)
	if v.middle>=cost:
		v.middle -= cost
	elif v.power>=cost:
		v.power -= cost
	else:
		return cfg.ui.empty
	shield = rules.ward
	return cfg.ui.guard


## 近战仅在落地后有效，远攻可试探巢孔或命中已出巢的目标。
func attack(v: VillageWalk, melee: bool) -> String:
	fired = false
	if not v.in_forest() or stage<Step.OPEN:
		return ""
	var ui: Dictionary = cfg.ui
	if stagger>0:
		return ui.stun
	var chosen: int = -1
	var dist: float = INF
	for i: int in active:
		var foe: Pack = active[i]
		var d: float = v.pos.distance_to(foe.position)
		if melee and (foe.phase!="open" or d>v.rules.spar.reach):
			continue
		if d<dist and d<=v.rules.range:
			dist = d
			chosen = i
	var probing: bool = chosen<0
	if probing:
		if melee:
			return ui.range
		if v.pos.y>=cfg.threshold:
			return ui.no_target
		for i: int in nests.size():
			var d: float = v.pos.distance_to(nests[i])
			if d<=rules.probe and d<dist and not active.has(i) and _available(i,v.practice.day):
				dist = d
				chosen = i
		if chosen<0:
			return ui.quiet if not loot.is_empty() or not cleared.is_empty() else ui.no_target
	if not melee:
		if v.practice.count(v.practice.book.blade)==0:
			return v.practice.ui.missing
		if not v.spend_blade():
			return ui.empty
	fired = true
	v.trail.clear()
	aim = nests[chosen] if probing else active[chosen].position
	v.facing = v.pos.direction_to(aim)
	if probing:
		_wake(chosen,v,false)
		return ui.lure
	var pack: Pack = active[chosen]
	if not melee and pack.evade():
		return ui.dodge
	loot[chosen] = {"at":aim,"wait":rules.crack}
	cleared[chosen] = v.practice.day
	active.erase(chosen)
	return ui.stone


## 保存开门、取蛊、每日猎获与地上的玉眼。临时追击在读档后重新预警。
func snapshot() -> Dictionary:
	var drops: Dictionary = {}
	for i: int in loot:
		var p: Vector2 = loot[i].at
		drops[str(i)] = [p.x,p.y,loot[i].wait]
	var days: Dictionary = {}
	for i: int in cleared:
		days[str(i)] = cleared[i]
	return {"finale":volume.finale(),"recall":volume.recall,"chapter":volume.chapter,"winter":winter,"stage":stage,"taken":taken,"days":days,"drops":drops,"guard":guard}


func _integer(x: Variant, low: int, high: int) -> bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(x) and x>=low and x<=high and x==int(x)


## 在新的实例中核实阶段、猎获日和落点后，村落才会接收整个存档。
func restore(data: Variant, day: int, blocked: Array[Rect2]) -> bool:
	if not data is Dictionary or not data.get("taken",false) is bool:
		return false
	if not _integer(data.get("stage",0),0,Step.TRACED) or not _integer(data.get("guard",rules.guard),1,int(rules.guard)):
		return false
	if not data.get("days",{}) is Dictionary or not data.get("drops",{}) is Dictionary:
		return false
	stage = int(data.get("stage",0))
	if not _integer(data.get("winter",0),0,cfg.winter.size()):
		return false
	winter = int(data.get("winter",0))
	if not _integer(data.get("chapter",98),7,volume.cfg.rows.size()+1):
		return false
	volume.chapter = int(data.get("chapter",98))
	# 旧档无尾声字段。新档核对章号，避免把重生前的状态带进离山存档。
	if data.has("finale"):
		var expected: Dictionary = volume.finale()
		if not data.finale is Dictionary or data.finale.size()!=expected.size():
			return false
		for key: String in expected:
			if not data.finale.has(key):
				return false
			if expected[key] is bool:
				if not data.finale[key] is bool or data.finale[key]!=expected[key]:
					return false
			elif not _integer(data.finale[key],int(expected[key]),int(expected[key])):
				return false
	if not _integer(data.get("recall",0),0,59):
		return false
	volume.recall = int(data.get("recall",0))
	if volume.recall>0 and (volume.recall<24 or volume.chapter<98):
		return false
	if volume.chapter>98 and winter!=cfg.winter.size():
		return false
	if winter>0 and stage!=Step.TRACED:
		return false
	guard = int(data.get("guard",rules.guard))
	taken = data.get("taken",false)
	if stage==Step.SEALED and taken or stage>=Step.OPEN and not taken:
		return false
	for key: Variant in data.get("days",{}):
		if not key is String or str(key.to_int())!=key or key.to_int()<0 or key.to_int()>=nests.size():
			return false
		if stage<Step.OPEN or not _integer(data.days[key],1,day):
			return false
		cleared[key.to_int()] = int(data.days[key])
	for key: Variant in data.get("drops",{}):
		var row: Variant = data.drops[key]
		if not key is String or not data.get("days",{}).has(key) or not row is Array or row.size()!=3:
			return false
		for n: Variant in row:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):
				return false
		var coord: Vector2 = Vector2(row[0],row[1])
		var index: int = key.to_int()
		if not bounds.has_point(coord) or coord.distance_to(nests[index])>rules.chase or row[2]<0 or row[2]>rules.crack:
			return false
		for block: Rect2 in blocked:
			if block.has_point(coord):
				return false
		loot[index] = {"at":coord,"wait":float(row[2])}
	return true
