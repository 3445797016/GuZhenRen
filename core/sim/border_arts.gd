extends RefCounted
## 界壁临时效果随离场消失，仙窍震荡与成体状态保存在养炼档。
var cooldown: float = 0
var stagger: float = 0
var boost: float = 0
var speed: float = 1
var ward: bool = false
var calm: float = 0
var pulse: float = 0


## 低转优先用单蛊。载不动时改用当前装配的传送杀招。
static func journey(p: GuPractice) -> Dictionary:
	var cfg: Dictionary = p.book.border
	var rules: Dictionary = p.marks.cfg
	var burden: int = p.marks.total()
	var capacity: int = rules.single[int(p.travel_rank()==cfg.promotion.rank)]
	if (p.rank>p.travel_rank() or burden>capacity) and p.move>=0:
		var move: Dictionary = p.book.moves[p.move]
		if move.get("field","")=="transport":
			capacity = p.marks.capacity(move,p.sovereign)
			return {"burden":burden,"capacity":capacity,"name":move.name,"move":p.move,"beads":int(move.bead_cost),"mind":int(p.b.mind_cost),"seconds":float(move.seconds)}
	return {"burden":burden,"capacity":capacity,"name":p.items[cfg.travel].name,"move":-1,"beads":1,"mind":0,"seconds":float(cfg.seconds)}


## 只允许从地面舆图回到亲历过的地点。引导结束时重新校验。
static func check_jump(v: VillageWalk, target: String) -> String:
	var p: GuPractice = v.practice
	var cfg: Dictionary = p.book.border
	if v.inside or v.spar.active:
		return v.roads.data.ui.unlock
	if not v.roads.links.has(target) or not v.roads.seen.has(target) or target==v.roads.at:
		return cfg.ui.seen
	if p.count(cfg.travel)==0:
		return p.ui.missing
	var trip: Dictionary = journey(p)
	if p.travel_rank()<cfg.promotion.rank and (p.rank>p.travel_rank() or trip.move>=0):
		return cfg.ui.heavy if trip.move<0 else cfg.ui.need_seven
	if trip.move>=0:
		var row: Dictionary = p.book.moves[trip.move]
		if p.rank>row.carry:
			return cfg.ui.further
		if v.south.era()<row.get("era",0):
			return cfg.ui.require_era
		if not p.meets(row.parts):
			return p.ui.missing
		if p.mind<trip.mind:
			return p.ui.focus
	elif p.rank!=p.travel_rank():
		return cfg.ui.require_move
	if trip.burden>trip.capacity:
		return p.marks.cfg.ui.over
	if p.beads<trip.beads:
		return p.ui.immortal
	return ""


## 直接到达，不触发途经站、路程日和界壁。南门坐标与旧存档校验一致。
static func land(v: VillageWalk, target: String) -> String:
	var error: String = check_jump(v,target)
	if error!="":
		return error
	var trip: Dictionary = journey(v.practice)
	v.practice.beads -= int(trip.beads)
	v.practice.mind -= int(trip.mind)
	v.trail.clear()
	v.pos = v.point("gate")
	v.roads.at = target
	return ""


## 明确使用仙胎后才永久免疫，持有、炼化与装备均不算成体。
static func transform(v: VillageWalk) -> String:
	var p: GuPractice = v.practice
	var cfg: Dictionary = p.book.border
	if v.inside or v.spar.active:
		return v.roads.data.ui.unlock
	if p.sovereign or p.rank<p.items[cfg.fetus].rank or p.count(cfg.fetus)<1:
		return p.ui.missing
	if p.beads<1:
		return p.ui.immortal
	p.consume_one(cfg.fetus)
	p.beads -= 1
	p.sovereign = true
	p.shock = 0
	v.roads.sovereign = true
	return ""


## 只有光幕覆盖的区域会引起震荡。
func inside(v: VillageWalk) -> bool:
	return v.south.area.get("kind","")=="wall" and v.south.era()<2 and absf(v.south.pos.y)<v.practice.book.border.width


## 震荡按成功催动次数累积，杀招依最高转材料判定。开路效果与切磋伤害分开。
func cast(v: VillageWalk, slot: int) -> String:
	var p: GuPractice = v.practice
	var cfg: Dictionary = p.book.border
	var ui: Dictionary = cfg.ui
	if slot<0 or slot>3 or v.south.area.get("kind","")!="wall" or v.south.era()>=2:
		return ui.blocked
	if p.shock>=cfg.limit or stagger>0:
		return ui.stop
	if cooldown>0:
		return ui.busy
	var killer: bool = slot==3
	var id: String = "" if killer else p.slots[slot]
	var row: Dictionary
	var tier: int = 0
	if killer:
		if p.move<0:
			return p.ui.noitem
		row = p.book.moves[p.move]
		if not p.meets(row.parts):
			return p.ui.missing
		if p.mind<p.b.mind_cost:
			return p.ui.focus
		for key: String in row.parts:
			tier = maxi(tier,p.items[key].rank)
	else:
		if id=="" or p.count(id)==0:
			return p.ui.missing
		row = p.items[id]
		tier = row.rank
	if tier>p.rank or row.get("outside",false) or row.get("passive",false) or row.effect in ["wine","relic"] or row.has("forge") or row.has("weighted"):
		return ui.blocked
	var info: Dictionary = p.marks.profile(row,p.sovereign) if killer else {}
	if row.get("yama",false) and p.soul<p.book.theft.soul_fee:
		return p.book.theft.ui.low
	var immortal: bool = tier>=p.b.immortal
	if immortal:
		var need: int = int(row.get("bead_cost",2)) if killer else 1
		if p.beads<need:
			return p.ui.immortal
		if killer and not p.marks.pay_soul(info.cost):
			return p.marks.cfg.ui.short_soul % info.cost
		if row.get("yama",false):
			p.soul -= int(p.book.theft.soul_fee)
		p.beads -= need
	else:
		var cost: int = int(p.b.move_cost if killer else p.b.gu_cost)+int(row.get("extra_cost",0))
		if v.middle>=cost:
			v.middle -= cost
		elif v.power>=cost:
			v.power -= cost
		else:
			return p.ui.power
	if killer:
		p.mind -= int(p.b.mind_cost)
	else:
		for action: Array in row.get("actions",[]):
			if action[0]=="once":
				p.consume_one(id)
				break
	pulse = 0.48
	cooldown = p.b.combo_delay if killer else p.b.cooldown
	var delta: int = 0
	if inside(v) and p.rank>=p.b.immortal and not p.sovereign:
		var depth: float = 1.0-absf(v.south.pos.y)/cfg.width
		var base: int = cfg.shock[int(killer)*2+int(immortal)]
		var factor: float = v.roads.layers.thin_factor if v.south.era()==1 else 1.0
		delta = ceili(base*(1.0+depth*.5)*factor*(.5 if ward else 1.0))
		ward = false
		p.shock = mini(cfg.limit,p.shock+delta)
		if p.shock>=cfg.limit:
			p.mind = maxi(0,p.mind-int(cfg.loss))
			v.power = maxf(0,v.power-cfg.burn)
			v.south.trail.clear()
			boost = 0
			stagger = cfg.stagger
			return ui.hurt
	var path: String = p.marks.cfg.moves[row.name] if killer else p.marks.cfg.gu[id]
	var power: float = info.power if killer else p.marks.factor(path,p.sovereign)
	var mode: int = 0
	if row.effect in cfg.swift:
		mode = 1
	elif row.effect in cfg.ward:
		mode = 2
		ward = true
	elif row.effect in cfg.mend:
		mode = 3
		p.shock = maxi(0,p.shock-p.marks.scale(int(cfg.recovery),path,p.sovereign))
	speed = 1.8 if mode==1 else 1.25
	boost = power*cfg.boost*(1.5 if killer else 1.0)
	var result: String = ui.normal % [row.name,ui.effects[mode]]
	return ui.tremor % [result,delta] if delta>0 else result


## 退出光幕静止后逐步平复；即使达到上限，仍可步行撤离。
func tick(v: VillageWalk, dt: float, still: bool) -> float:
	pulse = maxf(0,pulse-dt)
	cooldown = maxf(0,cooldown-dt)
	stagger = maxf(0,stagger-dt)
	boost = maxf(0,boost-dt)
	if still and not inside(v) and v.practice.shock>0:
		calm += dt*v.practice.book.border.recovery
		if calm>=1:
			v.practice.shock = maxi(0,v.practice.shock-floori(calm))
			calm -= floorf(calm)
	else:
		calm = 0
	if stagger>0:
		return 0.28
	return speed if boost>0 else 1.0
