class_name VillageWalk
extends RefCounted
## 山寨步行、任务与存档。平面坐标采用米，渲染时对应世界 XZ 轴。

const FILE: String = "res://data/guyue.json"
var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")).village
var opening_chapter: int = 1
var pos: Vector2
var facing: Vector2 = Vector2.DOWN
var inside: bool = false
var step: int = 0
var stones: int:
	get: return practice.money
	set(value): practice.money = value
var warned_until: float = -1
var power: float = 0.0
var strikes: int = 0
var middle: float = 0.0
var spent: int = 0
var paid: bool = false
var relic: int = 0
var hunt: int = 0
const Forest = preload("res://core/sim/stone_forest.gd")
var forest: Forest = Forest.new(world,rules)
const Midyear = preload("res://core/sim/midyear.gd")
var exam: Midyear = Midyear.new()
const BoarRush = preload("res://core/combat/boar_rush.gd")
var rush: BoarRush = BoarRush.new()
var _carcass: Vector2 = Vector2.INF
const Roads = preload("res://core/sim/five_roads.gd")
var roads: Roads = Roads.new()
const SouthTrail = preload("res://core/sim/south_trail.gd")
var south: SouthTrail = SouthTrail.new()
var hours: float = 0.0
var practice: GuPractice = GuPractice.new()
var spar: VillageSpar = VillageSpar.new()
var outcome: String = ""
var last_strong: bool = false
var severed: int = -1
var cut_target: int = -1
var healing: float = 0.0
var aim_time: float = 0.0
var _missed: bool = false
var seen: Array[String] = []
var rebirth_count: int = 0
var seen_stories: Array[String] = []
var expedition_data: Dictionary = {}
var trail: PackedVector2Array = []
var blocks: Array[Rect2] = []
var grid: AStarGrid2D = AStarGrid2D.new()
var _town: Rect2
var _cave: Rect2


func _init() -> void:
	practice.money = 0
	for key: String in ["entry","site"]:
		if not world.places.has(world.hunt[key]):
			push_error(FILE+".hunt."+key)
	if not practice.items.has(world.hunt.gu):
		push_error(FILE+".hunt.gu")
	for key: String in world.midyear.leads:
		if not world.places.has(world.midyear.leads[key].id):
			push_error(FILE+".midyear.leads."+key+".id")
	for prop: Array in world.midyear.props:
		if not world.places.has(prop[0]):
			push_error(FILE+".midyear.props."+str(prop[0]))
	if not practice.items.has(forest.cfg.skin):
		push_error(FILE+".stone_forest.skin")
	for center: Vector2 in forest.nests:
		var radius: float = rules.forest.column_radius
		blocks.append(Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2))
	for row: Array in forest.cfg.ridges:
		blocks.append(Rect2(row[0],row[1],row[2],row[3]))
	pos = vec(world.spawn)
	_town = _bounds(world.bounds)
	_cave = _bounds(world.cavern)
	for a: Array in world.houses:
		if a[0] == 6:
			continue
		var w: float = a[3] * 0.43
		blocks.append(Rect2(a[1]-w, a[2]-w*0.87, 2*w, w*0.87+0.12).grow(0.24))
	for a: Array in world.outskirts:
		blocks.append(Rect2(a[1]-a[3]*0.4,a[2]-2.1,a[3]*0.8,2.35))
	for a: Array in world.blocks:
		blocks.append(Rect2(a[0],a[1],a[2],a[3]).grow(0.22))
	for a: Array in world.props:
		if a[0] in [2.0, 7.0, 8.0, 11.0]:
			blocks.append(Rect2(a[1]-0.33,a[2]-0.55,0.66,0.78))
	for a: Array in world.targets:
		blocks.append(Rect2(vec(a)-Vector2(0.4,0.4), Vector2(0.8,0.8)))
	_build_grid()


static func vec(a: Array) -> Vector2:
	return Vector2(a[0],a[1])


func _bounds(a: Array) -> Rect2:
	return Rect2(vec(a), Vector2(a[2],a[3])-vec(a))


## 月兰花海与石林各有独立边界，不能从地下直接走回山寨。
func in_forest() -> bool:
	return inside and forest.bounds.has_point(pos)


func _area() -> Rect2:
	if in_forest():
		return forest.area(forest.stage)
	return _cave if inside else _town


## 边界和障碍由步行与寻路共用。
func walkable(p: Vector2) -> bool:
	return _on_floor(p,_area())


func _on_floor(p: Vector2, region: Rect2) -> bool:
	if not region.has_point(p):
		return false
	for box: Rect2 in blocks:
		if box.has_point(p):
			return false
	return true


func _build_grid() -> void:
	var area: Rect2 = _area()
	grid.region = Rect2i(area.position*2,area.size*2)
	grid.cell_size = Vector2(0.5,0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for box: Rect2 in blocks:
		for x: int in range(floori(box.position.x*2),ceili(box.end.x*2)+1):
			for z: int in range(floori(box.position.y*2),ceili(box.end.y*2)+1):
				var cell: Vector2i = Vector2i(x,z)
				if grid.is_in_boundsv(cell) and box.has_point(Vector2(cell)*0.5):
					grid.set_point_solid(cell)


func _cell(p: Vector2) -> Vector2i:
	var center: Vector2i = Vector2i((p*2).round())
	var best: Vector2i = Vector2i.MAX
	var dist: float = INF
	for x: int in range(-2,3):
		for y: int in range(-2,3):
			var v: Vector2i = center + Vector2i(x,y)
			if grid.is_in_boundsv(v) and not grid.is_point_solid(v):
				var d: float = p.distance_squared_to(Vector2(v)*0.5)
				if d < dist:
					best = v
					dist = d
	return best


## 寻路失败时取消旧路线。
func route(p: Vector2) -> bool:
	trail.clear()
	var a: Vector2i = _cell(pos)
	var b: Vector2i = _cell(p)
	if a == Vector2i.MAX or b == Vector2i.MAX:
		return false
	trail = grid.get_point_path(a,b)
	return not trail.is_empty()


## 以实际位移推进动画。手动输入接管自动寻路，逐轴滑动并细分防穿墙。
func move(input: Vector2, distance: float) -> Vector2:
	if forest.stagger>0:
		return Vector2.ZERO
	var start: Vector2 = pos
	if spar.active:
		if spar.level("root")>0:
			return Vector2.ZERO
		if spar.level("haste")>0:
			distance *= 1.5
	if not input.is_zero_approx():
		trail.clear()
		var steps: int = maxi(1,ceili(distance / 0.16))
		var delta: Vector2 = input.limit_length() * distance / steps
		for i: int in steps:
			if walkable(pos+Vector2(delta.x,0)):
				pos.x += delta.x
			if walkable(pos+Vector2(0,delta.y)):
				pos.y += delta.y
	else:
		while distance > 0.00001 and not trail.is_empty():
			var next: Vector2 = pos.move_toward(trail[0], minf(0.12,distance))
			if not walkable(next):
				trail.clear()
				break
			distance -= pos.distance_to(next)
			pos = next
			if pos.is_equal_approx(trail[0]):
				trail.remove_at(0)
	var shift: Vector2 = pos-start
	if not shift.is_zero_approx():
		facing = shift.normalized()
	return shift


func point(id: String) -> Vector2:
	if id==forest.cfg.drop:
		var nearest_eye: int = forest.closest(pos)
		if nearest_eye>=0:
			return forest.loot[nearest_eye].at
	if hunt==5 and id==world.hunt.site and _carcass.is_finite():
		return _carcass
	return vec(world.places[id].at)


func local(id: String) -> bool:
	return _area().has_point(point(id))


## 花酒线只在领过补贴后出现，不锁定巡守及切磋。
func clue() -> Dictionary:
	if exam.stage=="field" and hunt in [3,4,5]:
		var clue_data: Dictionary = world.midyear.field[hunt-3].duplicate()
		clue_data.id = world.hunt.site
		return clue_data
	if hunt>=1 and hunt<=world.hunt.steps.size():
		return world.hunt.steps[hunt-1]
	return world.inheritance[relic] if paid and relic < world.inheritance.size() else {}


## 发现石壁后的甬道之前不显示入口。
func revealed(id: String) -> bool:
	if world.places.has(id) and forest.bounds.has_point(vec(world.places[id].at)):
		return forest.revealed(self,id)
	if world.places.has(id) and world.places[id].has("season"):
		return exam.stage in world.places[id].season
	return id != "red_soil" or relic >= 2


## 跨区时指向石梯，任务本身不推进。
func goal() -> String:
	var task: Dictionary = forest.task(self)
	if not task.is_empty():
		return task.id
	if step >= world.tasks.size():
		return world.exit if inside else str(clue().get("id",""))
	var id: String = world.tasks[step].id
	return id if local(id) else (world.exit if inside else world.gate)


## 地图、任务按钮和头顶路标共用同一终点。
func destination() -> String:
	var id: String = goal()
	if id != "":
		return id
	if not passed():
		return world.arena.field
	return "patrol" if paid else world.arena.school


func nearest() -> String:
	if in_forest() and forest.closest(pos)>=0 and pos.distance_to(point(forest.cfg.drop))<rules.reach:
		return forest.cfg.drop
	var best: String = ""
	var d: float = rules.reach
	for id: String in world.places:
		if not revealed(id):
			continue
		var dist: float = pos.distance_to(point(id))
		if dist < d:
			best = id
			d = dist
	return best


## 猎物、预警和月刃特效共用坐标，倒地后留在原地。
func prey() -> Vector2:
	if hunt==5 and _carcass.is_finite():
		return _carcass
	return rush.position if rush.phase!="" else vec(world.hunt.prey)


## 从兽径接敌后允许向两侧拉开身位。
func hunting() -> bool:
	if hunt not in [3,4] or spar.active or inside:
		return false
	var range_limit: float = rules.boar.leash if rush.phase!="" else rules.reach
	return pos.distance_to(point(world.hunt.site))<range_limit


## 小光蛊只在已装配、已炼化且没有断粮时提供合击。
func light_slot() -> int:
	for i: int in practice.slots.size():
		var id: String = practice.slots[i]
		if practice.count(id)>0 and practice.items[id].effect=="light":
			return i
	return -1


## 正面冲锋时普通月刃等候侧颈露出。小光合击额外使用本阶真元，失败不扣任何一项。
func hunt_blade(assisted: bool = false) -> bool:
	if not hunting() or pos.distance_to(prey())>rules.range:
		return false
	if exam.stage=="field" and hunt==4 and rush.phase=="":
		return false
	if rush.phase in ["rush","hit"] or (rush.phase=="warn" and not assisted):
		return false
	var extra: float = practice.b.gu_cost if assisted else 0.0
	var base: float = 0.0 if middle>=rules.cast_cost else rules.cast_cost
	if assisted and (light_slot()<0 or power<base+extra):
		return false
	if not spend_blade():
		return false
	power -= extra
	trail.clear()
	facing = pos.direction_to(prey())
	if hunt==4 or assisted:
		down_boar(prey() if rush.phase!="" or assisted else Vector2.INF)
	else:
		hunt = 4
	return true


## 近身和远攻共用猎物落点。旧档没有落点时沿用兽径的交互范围。
func down_boar(spot: Vector2) -> void:
	if hunt not in [3,4]:
		return
	_carcass = spot
	hunt = 5
	rush = BoarRush.new()


func _advance_hunt(dt: float) -> void:
	if hunt!=4 or not hunting():
		if rush.phase!="":
			rush = BoarRush.new()
		return
	rush.advance(dt,pos,rules.boar,point(world.hunt.site),vec(world.hunt.prey),walkable)


func _hunting(lead: Dictionary) -> String:
	if hunt in [3,4]:
		return lead.note
	if hunt==5:
		if exam.stage=="field":
			hunt = 6
			exam.stage = "tree"
			_carcass = Vector2.INF
			return world.midyear.ui.found
		var id: String = world.hunt.gu
		if not practice.bag.has(id):
			return world.hunt.absent
		var row: Dictionary = practice.bag[id]
		if row.food>=practice.b.limit:
			return world.hunt.full
		var days: int = int(practice.items[id].get("days",practice.b.grain))
		row.food = mini(practice.b.limit,maxi(row.food,0)+days)
		hunt += 1
		return world.hunt.fed
	hunt += 1
	return lead.note


## 靠近地点才能交互。重复访问只提供当地信息，不重复结算。
func interact() -> String:
	var id: String = nearest()
	if id == "":
		return ""
	trail.clear()
	if not seen.has(id):
		seen.append(id)
	var place: Dictionary = world.places[id]
	var message: String = place.desc
	var note: String = forest.interact(self,id)
	if note!="":
		return note
	note = exam.interact(self)
	if note!="":
		return note
	if passed() and id==world.arena.school and not paid:
		paid = true
		stones += int(rules.allowance)
		return world.combat.paid
	if id==world.hunt.entry and relic==world.inheritance.size() and hunt==0:
		hunt = 1
		return world.hunt.start
	var lead: Dictionary = clue()
	if not inside and lead.get("id") == id:
		if hunt>0:
			return _hunting(lead)
		if lead.has("gu"):
			practice._add(lead.gu,false)
		relic += 1
		return lead.note
	if step < world.tasks.size() and world.tasks[step].id == id:
		var task: Dictionary = world.tasks[step]
		stones += int(task.cost)
		message = task.note
		step += 1
		if step == world.abilities.trial:
			cut_target = -1
			healing = 0.0
			aim_time = 0.0
		if step == world.abilities.aperture:
			power = rules.capacity
	if place.get("entrance",false):
		inside = not inside
		pos = vec(world.entry if inside else world.return_at)
		facing = Vector2.UP if inside else Vector2.DOWN
		_build_grid()
		if not inside:
			message = world.ui.home
	return message


## 达到本轮出刃数并已完成断颈，奖励只结算一次。
func passed() -> bool:
	return step>=world.abilities.trial and strikes==int(rules.hits)


## 按游戏时间恢复初阶真元，双层元海共享容量。开图时由场景暂停。
func advance(dt: float) -> String:
	if dt<=0 or not is_finite(dt):
		return ""
	_advance_hunt(dt)
	var expired: bool = practice.advance_breaths(dt)
	if step>=world.abilities.aperture:
		_elapse(dt/rules.seconds_per_hour)
		if not practice.stone:
			power = minf(rules.capacity-middle,power+recovery_rate()*dt/rules.seconds_per_hour)
	if healing>0:
		healing = maxf(0,healing-dt)
		if healing==0:
			cut_target = -1
	if step>=world.abilities.blade and target_index()>=0:
		aim_time += dt
	var warning: String = forest.advance(self,dt)
	if warning!="":
		return warning
	var result: String = spar.advance(dt,pos)
	if not spar.active:
		return practice.ui.brief_gone if expired and result=="" else result
	var message: String = spar.channel(self,dt)
	return result if message=="" else message


## 静修与行走共用同一回元倍率。
func recovery_rate() -> float:
	if practice.stone:
		return 0.0
	var lotus: bool = practice.count(practice.book.lotus)>0 or practice.count(practice.book.queen)>0
	return float(rules.hour_gain)*(2.0 if lotus else 1.0)


## 小境界温养。大境界引石续冲时仍按天扣粮。
func wash(channel: bool = false) -> String:
	var p: GuPractice = practice
	if spar.active:
		return p.ui.locked
	if not passed():
		return p.ui.blocked
	if p.stone:
		return p.ui.stone_lock
	var target: int = p.wall_target()
	if target==0:
		return p.ui.condition
	var peak: bool = p.crystal()
	var gain: int = 0
	if channel:
		if not peak or p.wall==0:
			return p.ui.wall_need
		if stones<1:
			return p.ui.short
		stones -= 1
		spent += 1
		_elapse(p.b.channel_hours,true)
		gain = int(p.b.channel_gain)
	elif peak:
		gain = mini(target-p.wall,floori(power))
		if gain<=0:
			return p.ui.power
		power -= gain
	elif middle>=rules.brew_yield:
		middle -= rules.brew_yield
		gain = int(rules.brew_cost)
	elif power>=rules.cast_cost:
		power -= rules.cast_cost
		gain = int(rules.cast_cost)
	else:
		return p.ui.power
	p.quiet = 0.0
	p.wall += gain
	if p.wall<target:
		if peak:
			return p.ui.wall_crack % [p.wall,target]
		return p.ui.wall_gain % [p.book.walls[p.stage],gain]
	p.reset_wall()
	if peak:
		p.rank += 1
		p.stage = 0
		p.wins = 0
		power = 1.0
		middle = 0.0
		return p.ui.wall_break % p.realm()
	p.stage += 1
	power = minf(rules.capacity,power+middle)
	middle = 0.0
	return p.ui.wall_advanced % p.realm()


## 炼化后再按学堂考核、客栈修行的先后顺序开启精炼。
func cultivate(action: String) -> String:
	if spar.active or rush.phase!="" or not forest.active.is_empty():
		return "locked"
	if step<world.abilities.blade:
		return ""
	match action:
		"brew":
			if not passed():
				return ""
			var available: bool = false
			for id: String in practice.bag:
				var worm: Dictionary = practice.items[id]
				if worm.effect=="wine" and worm.rank==practice.rank and practice.count(id)>0:
					available = true
					break
			if practice.stage==practice.book.stages.size()-1 or not available:
				return "wrong_wine"
			if power<rules.brew_cost:
				return "short"
			power -= rules.brew_cost
			middle += rules.brew_yield
			return "brewed"
		"rest","stone":
			if practice.stone and action=="rest":
				return "stone_locked"
			var missing: float = rules.capacity-middle-power
			if missing<=0.0001:
				return "full"
			if action=="stone":
				if stones<=0:
					return "broke"
				stones -= 1
				spent += 1
				_elapse(rules.stone_hours)
			else:
				# 每过午夜重新计算，避免宝莲断粮后仍按双倍速度静修。
				while missing>0.0001:
					var rate: float = recovery_rate()
					var midnight: float = (floorf(hours/24.0)+1.0)*24.0
					var wait: float = minf(missing/rate,midnight-hours)
					_elapse(wait)
					missing -= wait*rate
			power = rules.capacity-middle
			healing = 0
			cut_target = -1
			return "absorbed" if action=="stone" else "rested"
	return ""


## 十米内选择最近的完整草人，避免穿过房屋从背后计分。
func target_index() -> int:
	if inside or spar.active or step<world.abilities.blade:
		return -1
	var best: int = -1
	var distance: float = rules.range+0.0001
	for i: int in world.targets.size():
		var target: Vector2 = vec(world.targets[i])
		var d: float = pos.distance_to(target)
		if i!=severed and pos.y>target.y and d<distance:
			distance = d
			best = i
	if best<0 and severed>=0 and pos.distance_to(vec(world.targets[severed]))<=rules.range:
		return severed
	return best


## 负值向上。光标经过中线时正对草人颈部。
func aim() -> float:
	return sin(aim_time*rules.aim_speed)


## 中阶足额才动用，否则单独扣初阶。不能把两种品质拼成一刃。
func spend_blade() -> bool:
	if step<world.abilities.blade or practice.count(practice.book.blade)==0:
		return false
	last_strong = middle>=rules.cast_cost
	if last_strong:
		middle -= rules.cast_cost
	elif power>=rules.cast_cost:
		power -= rules.cast_cost
	else:
		return false
	return true


## 每轮三次出手，脱靶也消耗真元。切断后保留断靶至本轮结束。
func cast(offset: float = 0.0) -> int:
	var index: int = target_index()
	if index<0 or not is_finite(offset) or not spend_blade():
		return -1
	facing = pos.direction_to(vec(world.targets[index]))
	outcome = "wide" if absf(offset)>rules.miss_band else "body"
	var straw_trial: bool = step==world.abilities.trial and not passed()
	if straw_trial and strikes==0:
		_missed = outcome=="wide"
	if index==severed:
		outcome = "wide"
	elif absf(offset)<=rules.neck_band:
		if (cut_target==index and healing>0) or last_strong:
			severed = index
			healing = 0.0
			cut_target = -1
			outcome = "cut"
		else:
			cut_target = index
			healing = rules.heal
			outcome = "neck"
	if straw_trial:
		strikes += 1
		if strikes==int(rules.hits):
			if severed>=0:
				stones += int(rules.prize)
				outcome = "perfect" if _missed else "finish"
			else:
				strikes = 0
				outcome = "again"
			cut_target = -1
			severed = -1
			healing = 0.0
	elif severed>=0:
		severed = -1
		outcome = "severed"
	return index


## 只持久化已经消耗的资源与已结算的奖励，重进场景重新开考或约战。
func snapshot() -> Dictionary:
	var saved: Dictionary = {"opening_chapter":opening_chapter,"save_version":2,"mainline":true,"midyear":exam.snapshot(),"forest":forest.snapshot(),"practice":practice.snapshot(), "pos":[pos.x,pos.y], "step":step,"seen":seen.duplicate(),
		"power":power,"strikes":strikes if passed() else 0,"inside":inside,
		"middle":middle,"spent":spent,"south":south.snapshot(),"roads":roads.snapshot(),"hunt":hunt,"relic":relic,"paid":paid,"hours":hours,
		"rebirth_count":rebirth_count,"seen_stories":seen_stories.duplicate(),"expedition":expedition_data.duplicate(true)}
	if hunt==5 and _carcass.is_finite():
		saved.carcass = [_carcass.x,_carcass.y]
	return saved


## 从进度重算元石，拒绝非法区域及障碍物内的坐标。
func migrate_save(value: Variant) -> bool:
	if not value is Dictionary or (value.get("save_version")!=1 and value.get("save_version")!=2):
		return false
	var intro_value: Variant = value.get("opening_chapter",4)
	if typeof(intro_value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(intro_value) or intro_value<1 or (intro_value>4 and intro_value!=6) or int(intro_value)!=intro_value:
		return false
	var pair: Variant = value.get("pos")
	if not pair is Array or pair.size()!=2 or not value.get("seen") is Array or not value.get("inside") is bool:
		return false
	for n: Variant in [pair[0],pair[1],value.get("step"),value.get("power"),value.get("strikes")]:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):
			return false
	if value.step < 0 or value.step > world.tasks.size() or int(value.step)!=value.step:
		return false
	if value.strikes < 0 or value.strikes > rules.hits or int(value.strikes)!=value.strikes or (value.strikes>0 and value.step<world.abilities.trial):
		return false
	if intro_value==6 and value.step!=1:
		return false
	var legacy: bool = value.save_version==1
	var extras: Dictionary = {"middle":0.0,"spent":0,"hours":0.0,"paid":false} if legacy else value
	for field: String in ["middle","spent","hours"]:
		var n: Variant = extras.get(field)
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0:
			return false
	var completed: bool = value.strikes==rules.hits
	if not extras.get("paid") is bool or extras.spent!=int(extras.spent):
		return false
	var progress: Variant = value.get("relic",0)
	if typeof(progress) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(progress) or progress<0 or progress>world.inheritance.size() or int(progress)!=progress:
		return false
	var track: Variant = value.get("hunt",0)
	if typeof(track) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(track) or track<0 or track>world.hunt.steps.size()+1 or int(track)!=track:
		return false
	if track>0 and progress!=world.inheritance.size():
		return false
	if progress>0 and not extras.paid:
		return false
	if not completed and (extras.paid or extras.middle>0):
		return false
	if extras.middle>rules.capacity or (not legacy and (value.power<0 or value.power+extras.middle>rules.capacity+0.001)):
		return false
	var total: int = int(rules.prize) if completed else 0
	for i: int in int(value.step):
		total += int(world.tasks[i].cost)
	if extras.paid:
		total += int(rules.allowance)
	if (not value.get("mainline",false) and extras.spent>total) or (extras.spent>0 and value.step<world.abilities.blade):
		return false
	var itinerary: Roads = Roads.new()
	if not itinerary.restore(value.get("roads",itinerary.snapshot())):
		return false
	var field: SouthTrail = SouthTrail.new()
	if not field.restore(value.get("south",field.snapshot()),itinerary.seen):
		return false
	if itinerary.at!=Roads.HOME and (value.inside or vec(pair).distance_to(point("gate"))>rules.reach):
		return false
	var prior: bool = inside
	inside = value.inside
	var restored: Vector2 = vec(pair)
	if legacy and not inside and not walkable(restored):
		for target: Array in world.targets:
			if restored.distance_to(vec(target))<0.60:
				restored = vec(target)+Vector2.DOWN
				break
	var underground: bool = inside and forest.bounds.has_point(restored)
	if not _on_floor(restored,forest.bounds if underground else (_cave if inside else _town)):
		inside = prior
		return false
	var next: GuPractice = GuPractice.new()
	if value.has("practice") and (not next.restore(value.practice) or (next.wall>0 and not completed)):
		inside = prior
		return false
	var next_exam: Midyear = Midyear.new()
	if not next_exam.restore(value.get("midyear",{}),int(track),next.day):
		inside = prior
		return false
	if next_exam.stage!="prepare" and next.physique.get(world.hunt.gu,0)<rules.midyear.lift:
		inside = prior
		return false
	var next_forest: Forest = Forest.new(world,rules)
	var valid: bool = next_forest.restore(value.get("forest",{}),next.day,blocks)
	for index: int in range(next_forest.winter):
		if next_forest.cfg.winter[index].get("breakthrough",false) and next.rank<2:
			valid = false
	if next_forest.stage>Forest.Step.SEALED:
		valid = valid and next_exam.stage=="done" and next.physique.get(world.hunt.gu,0)>=next.items[world.hunt.gu].limit
	if underground:
		valid = valid and next_forest.stage>=Forest.Step.CHAMBER and next_forest.area(next_forest.stage).has_point(restored)
	if next_forest.volume.recall>0 and (inside or not extras.paid or track in [3,4,5]):
		valid = false
	var cursor: int = next_forest.volume.chapter
	if cursor<98:
		if value.step<2 or (cursor>=24 and not extras.paid) or (cursor>=64 and progress!=world.inheritance.size()):
			valid = false
		if cursor>=80 and next_forest.stage<Forest.Step.OPEN:
			valid = false
		if cursor>=93 and next.rank<2:
			valid = false
	if next_forest.volume.chapter>152 and next.rank<3 and not next.stone:
		valid = false
	if not valid:
		inside = prior
		return false
	inside = false
	var drop: Vector2 = Vector2.INF
	if value.has("carcass"):
		var raw: Variant = value.carcass
		if track!=5 or not raw is Array or raw.size()!=2:
			inside = prior
			return false
		for n: Variant in raw:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n):
				inside = prior
				return false
		drop = vec(raw)
		if not walkable(drop) or drop.distance_to(vec(world.places[world.hunt.site].at))>rules.boar.leash:
			inside = prior
			return false
	for gate: String in next.gates:
		if not world.places.has(gate) or not local(gate) or not walkable(point(gate)):
			inside = prior
			return false
	inside = value.inside
	opening_chapter = 4 if int(value.step)>0 and intro_value!=6 else int(intro_value)
	forest = next_forest
	exam = next_exam
	practice = next
	roads = itinerary
	south = field
	roads.rank = practice.rank
	roads.sovereign = practice.sovereign
	roads.era = south.era()
	pos = restored
	step = int(value.step)
	strikes = int(rules.hits) if completed else 0
	middle = extras.middle
	spent = int(extras.spent)
	paid = extras.paid
	relic = int(progress)
	hunt = int(track)
	_carcass = drop
	rush = BoarRush.new()
	hours = extras.hours
	power = clampf(value.power,0,rules.capacity-middle) if step >= world.abilities.aperture else 0.0
	if legacy or not value.get("mainline",false):
		stones = total-spent
	spar = VillageSpar.new()
	cut_target = -1
	severed = -1
	healing = 0
	aim_time = 0
	seen.clear()
	for id: Variant in value.seen:
		if id is String and world.places.has(id) and not seen.has(id):
			seen.append(id)
	var rc: Variant = value.get("rebirth_count", 0)
	rebirth_count = maxi(0, int(rc)) if typeof(rc) in [TYPE_INT, TYPE_FLOAT] and is_finite(rc) else 0
	seen_stories.clear()
	var raw_stories: Variant = value.get("seen_stories", [])
	if raw_stories is Array:
		for st: Variant in raw_stories:
			if st is String and not seen_stories.has(st):
				seen_stories.append(st)
	var raw_exp: Variant = value.get("expedition", {})
	expedition_data = (raw_exp as Dictionary).duplicate(true) if raw_exp is Dictionary else {}
	trail.clear()
	_build_grid()
	return true


## 重置本世进程（供「开始新世」或「春秋蝉轮回」复用，支持跨世保留地标与剧情记录）。
func reset_run(keep_intel: bool = false, next_rebirth: int = 0) -> void:
	var kept_seen: Array[String] = seen.duplicate() if keep_intel else []
	var kept_stories: Array[String] = seen_stories.duplicate() if keep_intel else []
	var kept_exp: Dictionary = expedition_data.duplicate(true) if keep_intel else {}
	pos = vec(world.spawn)
	facing = Vector2.DOWN
	inside = false
	opening_chapter = 1
	step = 0
	warned_until = -1.0
	power = 0.0
	strikes = 0
	middle = 0.0
	spent = 0
	paid = false
	relic = 0
	hunt = 0
	exam = Midyear.new()
	forest = Forest.new(world,rules)
	_carcass = Vector2.INF
	rush = BoarRush.new()
	roads = Roads.new()
	south = SouthTrail.new()
	hours = 0.0
	practice = GuPractice.new()
	practice.money = 0
	spar = VillageSpar.new()
	outcome = ""
	last_strong = false
	severed = -1
	cut_target = -1
	healing = 0.0
	aim_time = 0.0
	_missed = false
	seen = kept_seen
	seen_stories = kept_stories
	rebirth_count = maxi(0, next_rebirth)
	expedition_data = kept_exp
	trail.clear()
	_build_grid()


func _elapse(amount: float, continuous: bool = false) -> void:
	if not continuous:
		practice.rest_wall(amount)
	var previous: int = floori(hours/24)
	hours += amount
	if step>=world.abilities.blade:
		for i: int in floori(hours/24)-previous:
			practice.tick_day(false,true)


## 仅首次完成站点时由调查进度结算，石数、纪元与道痕同步。
func investigate(choice: int = -1) -> Dictionary:
	var result: Dictionary = south.inspect(choice)
	if result.is_empty():
		return result
	stones += int(result.stones)
	roads.era = south.era()
	if result.stones>0:
		var cfg: Dictionary = practice.marks.cfg
		var path: String = cfg.sites[south.site]
		var gain: int = int(cfg.layer if south.layers.sites.has(south.site) else cfg.find)
		practice.marks.add(path,gain)
		result.text += "  "+cfg.ui.more % [cfg.names[path],gain]
	return result


## 在地图上催动非攻击蛊，移动复用碰撞检测。
func explore(slot: int) -> String:
	if slot==3 and passed() and not spar.active and practice.move>=0:
		var recipe: Dictionary = practice.book.moves[practice.move]
		if recipe.get("field","") in ["dust","cocoon"]:
			var sealed: String = practice.slots[0]
			if not practice.meets(recipe.parts):
				return practice.ui.missing
			if practice.count(sealed)==0 or recipe.parts.has(sealed) or practice.items[sealed].has("storage"):
				return practice.ui.dust_target
			if practice.mind<practice.b.mind_cost:
				return practice.ui.focus
			if power<practice.b.move_cost:
				return practice.ui.power
			power -= practice.b.move_cost
			practice.mind -= int(practice.b.mind_cost)
			var span: int = 10 if recipe.field=="cocoon" else 6
			practice.frozen[sealed] = span
			practice.consume_one("hide_07")
			if recipe.field=="cocoon":
				practice.consume_one("hide_04")
			return practice.ui.dust_done % span
		if recipe.get("field","")!="rain":
			return practice.ui.nobattle
		if practice.rain_days>0:
			return practice.ui.rain_busy
		if not practice.meets(recipe.parts):
			return practice.ui.missing
		if practice.count(practice.book.grass)==0:
			return practice.ui.no_grass
		if practice.mind<practice.b.mind_cost:
			return practice.ui.focus
		if power<practice.b.move_cost:
			return practice.ui.power
		power -= practice.b.move_cost
		practice.mind -= int(practice.b.mind_cost)
		practice.rain_days = 3
		return practice.ui.raining
	if slot<0 or slot>=3 or step<world.abilities.blade:
		return practice.ui.nobattle
	var id: String = practice.slots[slot]
	if practice.frozen.has(id):
		practice.frozen.erase(id)
		return practice.ui.release
	if practice.count(id)==0:
		return practice.ui.missing
	var item: Dictionary = practice.items[id]
	if not practice.can_provision(item):
		return practice.ui.missing
	if id==practice.book.border.travel or id==practice.book.border.fetus:
		return item.description
	if not item.has("travel"):
		return practice.ui.nobattle
	var target: String = practice.slots[(slot+1)%3]
	if item.get("outside",false):
		if not passed():
			return practice.ui.blocked
		if item.travel in ["freeze","bury","cache","value","pantry"] and practice.count(target)==0:
			return practice.ui.missing
		if item.travel in ["freeze","bury","cache","pantry"] and practice.items[target].has("storage"):
			return practice.ui.special_storage
		if item.travel=="ripen" and (practice.rain_days<1 or practice.count(practice.book.grass)<1):
			return practice.ui.no_rain
		if item.travel=="pantry" and practice.items[target].get("bead_feed",false):
			return practice.ui.special_storage
		if item.travel=="snack":
			if practice.slurry>=practice.book.slurry_limit:
				return practice.ui.slurry_full
			if practice.slurry_wait>0:
				return practice.ui.snack_ready % [practice.slurry,practice.slurry_wait]
		if item.travel=="tunnel":
			var here: String = nearest()
			var ends: Array = practice.gates
			if inside or here=="" or not walkable(point(here)) or (ends.size()<2 and ends.has(here)):
				return practice.ui.tunnel_near
			if ends.size()==2:
				if not ends.has(here):
					return practice.ui.tunnel_end % [world.places[ends[0]].name,world.places[ends[1]].name]
				if stones<item.toll:
					return practice.ui.tunnel_cost % int(item.toll)
		if item.travel=="ascend" and (practice.rank!=2 or practice.stage!=3 or practice.stone):
			return practice.ui.ascend
		if item.travel=="stone":
			if practice.stone or practice.rank>=6:
				return practice.ui.stone_lock
			if hours>warned_until:
				warned_until = hours+0.1
				return practice.ui.stone
	if item.travel=="watch" and practice.mind<practice.b.drain:
		return practice.ui.focus_cost
	if item.rank>=practice.b.immortal:
		if practice.beads<1:
			return practice.ui.immortal
		practice.beads -= 1
	elif power<rules.cast_cost+item.get("extra_cost",0):
		return practice.ui.power
	else:
		power -= rules.cast_cost+item.get("extra_cost",0)
	var direction: Vector2 = facing
	match item.travel:
		"ripen":
			practice.consume_one(id)
			practice.rain_days -= 1
			practice.grow_leaf()
			return practice.ui.ripened
		"snack":
			practice.slurry = mini(practice.book.slurry_limit,practice.slurry+int(practice.book.slurry_step))
			practice.slurry_wait = int(practice.book.slurry_wait)
			return practice.ui.snack_ready % [practice.slurry,practice.slurry_wait]
		"tunnel":
			if practice.gates.size()<2:
				practice.gates.append(nearest())
				return practice.ui.tunnel_first if practice.gates.size()==1 else practice.ui.tunnel_set
			var other: String = practice.gates[1-practice.gates.find(nearest())]
			stones -= int(item.toll)
			pos = point(other)
			trail.clear()
			return practice.ui.tunnel_arrive % world.places[other].name
		"freeze","bury","cache":
			practice.frozen[target] = 3 if item.travel=="freeze" else (10 if item.travel=="bury" else 30)
			if item.travel=="bury":
				practice.consume_one(id)
			return practice.ui.frozen
		"wave": move(direction,minf(float(item.distance)*practice.marks.factor(practice.marks.cfg.gu[id],practice.sovereign),practice.marks.cfg.max_step))
		"frog":
			if practice.frog_stones>0:
				stones += practice.frog_stones
				practice.frog_stones = 0
			else:
				practice.frog_stones = mini(20,stones)
				stones -= practice.frog_stones
			return practice.ui.frog_sum % practice.frog_stones
		"bank":
			if practice.vault>0:
				stones += practice.vault
				practice.vault = 0
			else:
				practice.vault = mini(100,stones)
				stones -= practice.vault
			return practice.ui.bank % practice.vault
		"pantry":
			practice.bag[target].food = mini(practice.b.limit,practice.bag[target].food+int(item.actions[0][1]))
		"value": return practice.ui.value % practice.price("buy",target)
		"ascend":
			practice.reset_wall()
			practice.rank = 3
			practice.stage = 0
			practice.wins = 0
			practice.consume_one(id)
		"stone":
			practice.reset_wall()
			practice.stage = 3
			practice.stone = true
			practice.consume_one(id)
		"life","wine_food","rice": return practice.provision(id)
		"side": move(direction.orthogonal(),4)
		"rush": move(direction,5)
		"wing": move(direction,8)
		"listen","watch","readmap":
			var radius: float = 18 if item.travel=="listen" else (32 if item.travel=="watch" else 12)
			if item.travel=="watch":
				practice.mind -= int(practice.b.drain)
			for place: String in world.places:
				if revealed(place) and local(place) and pos.distance_to(point(place))<=radius and not seen.has(place):
					seen.append(place)
		"leaf": practice.grow_leaf()
		"lotus": power = minf(rules.capacity-middle,power+30)
	return practice.ui.cast % item.name
