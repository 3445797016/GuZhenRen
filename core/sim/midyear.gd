extends RefCounted
## 白豕映体和年中考核。步行、元海、物品和时钟仍由村落实例持有。
var stage: String = "prepare"
var trained_day: int = 0
var collected: bool = false


## 读取已经固化在身体里的力量。白豕蛊离体后仍能借力。
func force(v: VillageWalk) -> int:
	return int(v.practice.physique.get(v.world.hunt.gu,0))


## 每日上限同时约束宿舍和交战中的白豕蛊。
func limit_reason(v: VillageWalk) -> String:
	if force(v)>=int(v.practice.items[v.world.hunt.gu].limit):
		return v.world.midyear.ui.cap
	if trained_day==v.practice.day:
		return v.world.midyear.ui.wait
	return ""


## 根据当前进度返回引路点，初猎和场内战斗继续走原猎径任务。
func lead(v: VillageWalk) -> Dictionary:
	if v.hunt!=6 or v.inside or stage=="done":
		return {}
	var key: String = stage
	if key=="prepare" and force(v)>=v.rules.midyear.lift:
		key = "school"
	return v.world.midyear.leads[key]


## 交互前明示歇宿的口粮代价和放弃旧袋的选择。
func verb(v: VillageWalk, site: String) -> String:
	var cfg: Dictionary = v.world.midyear
	if stage=="field" and v.hunt==5 and site==v.world.hunt.site:
		return v.clue().verb
	if stage=="choice" and site==cfg.leads.king.id:
		return cfg.ui.direct
	var task: Dictionary = lead(v)
	if task.is_empty() or task.id!=site:
		return ""
	return training_verb(v) if site==cfg.leads.prepare.id else task.verb


## 考前与考后共用同一套宿舍交互。
func training_verb(v: VillageWalk) -> String:
	var cfg: Dictionary = v.world.midyear
	if trained_day==v.practice.day:
		return cfg.ui.night
	var id: String = v.world.hunt.gu
	if not v.practice.bag.has(id) or v.practice.bag[id].food<=0 or v.practice.frozen.has(id):
		return cfg.ui.check
	return cfg.ui.refine if v.practice.count(id)==0 else cfg.leads.prepare.verb


## 练至一猪之力后封顶，不能靠重访宿舍继续增长。
func train(v: VillageWalk) -> String:
	var p: GuPractice = v.practice
	var id: String = v.world.hunt.gu
	var ui: Dictionary = v.world.midyear.ui
	if force(v)>=p.items[id].limit:
		return ui.cap
	if trained_day==p.day:
		var hours: float = 24.0-fmod(v.hours,24.0)
		var gain: float = v.recovery_rate()*hours
		v._elapse(hours)
		v.power = minf(v.rules.capacity-v.middle,v.power+gain)
		return ui.dawn
	if not p.bag.has(id) or p.bag[id].food<=0 or p.frozen.has(id):
		return ui.missing
	if p.count(id)==0:
		# 路上炼化只用现有真元，不能暗扣元石。
		if v.power<p.resistance(id):
			return ui.short
		var previous: int = p.reserve
		p.reserve = floori(v.power)
		var result: String = p.manage("refine",id)
		if result!=p.ui.ok:
			p.reserve = previous
			return result
		v.power = p.reserve+fmod(v.power,1.0)
		return ui.bound
	if v.power<p.b.gu_cost:
		return ui.short
	v.power -= p.b.gu_cost
	trained_day = p.day
	p.physique[id] = force(v)+1
	p.marks.add(p.marks.cfg.gu[id],int(p.marks.cfg.build))
	v._elapse(v.rules.midyear.session)
	if force(v)>=p.items[id].limit:
		return v.world.stone_forest.ui.fit
	return ui.ready if force(v)>=v.rules.midyear.lift else ui.trained


## 计分只由已完成的步骤推导，不保存可单独伪造的元石数。
func score(v: VillageWalk) -> int:
	var b: Dictionary = v.rules.midyear
	return int(b.pair)+int(b.cache-b.late if collected else 0)


## 仅在正确地点推进一步。收旧牙和直接绕行互斥，交袋及私赏各结算一次。
func interact(v: VillageWalk) -> String:
	var site: String = v.nearest()
	if site=="" or v.spar.active or v.inside or v.hunt!=6 or verb(v,site)=="":
		return ""
	var b: Dictionary = v.rules.midyear
	var cfg: Dictionary = v.world.midyear
	var ui: Dictionary = cfg.ui
	match stage:
		"prepare":
			if site==cfg.leads.prepare.id:
				return train(v)
			stage = "field"
			v.hunt = 3
			return ui.notice
		"tree":
			stage = "choice"
			return ui.portrait
		"choice","king":
			if site==cfg.leads.choice.id:
				collected = true
				stage = "king"
				return ui.cache
			stage = "judge"
			return ui.risk
		"judge":
			var payment: int = score(v)*int(b.price)
			v.stones += payment
			if score(v)>b.best:
				stage = "bonus"
				return ui.win % [int(b.pair+b.cache),int(b.late),score(v),payment]
			stage = "done"
			return ui.plain % payment
		"bonus":
			v.stones += int(b.bonus)
			stage = "done"
			return ui.private % int(b.bonus)
	return ""


## 仅在第二次狩猎的破绽内近身掀猪，落点沿掀出的方向逐步验碰撞。
func grapple(v: VillageWalk) -> String:
	if stage!="field" or not v.hunting() or force(v)<v.rules.midyear.lift:
		return ""
	var ui: Dictionary = v.world.midyear.ui
	if v.hunt==3:
		v.trail.clear()
		v.hunt = 4
		v._advance_hunt(0.0)
		return ui.baited
	if v.rush.phase!="open":
		return ""
	var landing: Vector2 = v.prey()
	if v.pos.distance_to(landing)>v.rules.midyear.reach:
		return ui.far
	v.trail.clear()
	v.facing = v.pos.direction_to(landing)
	if v.facing.is_zero_approx():
		v.facing = v.rush.origin.direction_to(v.rush.target)
	var distance: float = v.rules.midyear.throw
	while distance>0:
		var length: float = minf(distance,v.rules.boar.step)
		var next: Vector2 = landing+v.facing*length
		if not v.walkable(next) or next.distance_to(v.point(v.world.hunt.site))>v.rules.boar.leash:
			break
		landing = next
		distance -= length
	v.down_boar(landing)
	return ui.throw


## 临时冲锋仍按猎径规则重置，训练日期和结算阶段跨存档保留。
func snapshot() -> Dictionary:
	return {"stage":stage,"trained_day":trained_day,"collected":collected}


## 旧档缺少本段时从首猎后的宿舍开始。先校验完整组合再替换状态。
func restore(data: Variant, track: int, day: int) -> bool:
	if not data is Dictionary:
		return false
	var key: Variant = data.get("stage","prepare")
	var stamp: Variant = data.get("trained_day",0)
	var bag: Variant = data.get("collected",false)
	if not key is String or key not in ["prepare","field","tree","choice","king","judge","bonus","done"]:
		return false
	if typeof(stamp) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(stamp) or stamp<0 or stamp>day or stamp!=int(stamp):
		return false
	if not bag is bool or (bag and key not in ["king","judge","bonus","done"]) or (not bag and key in ["king","bonus"]):
		return false
	if key=="field" and track not in [3,4,5]:
		return false
	if key not in ["prepare","field"] and track!=6:
		return false
	stage = key
	trained_day = int(stamp)
	collected = bag
	return true
