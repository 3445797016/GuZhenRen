class_name GuPractice
extends RefCounted
## 山寨主线养炼。同种蛊按组记口粮，单独计数未炼与已炼数量。
const FILE: String = "res://data/gu_practice.json"
var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")).gu_practice
var ui: Dictionary = book.ui
var items: Dictionary = book.items
var ids: Dictionary = {}
var bag: Dictionary = {}
var slots: Array = ["","",""]
var move: int = -1
var day: int = 1
var money: int
var rank: int = 1
const Marks = preload("res://core/sim/dao_marks.gd")
var marks: Marks = Marks.new()
var soul: int = int(book.theft.soul)
var formation: bool = false
var prisoner: String = ""
var holding_days: int = 0
var mountain_news: String = ""
var sovereign: bool = false
var shock: int = 0
var stage: int = 0
var wall: int = 0
var quiet: float = 0.0
var wins: int = 0
var total: int = 0
var beads: int = 0
var physique: Dictionary = {}
var jade: int = 0
var annual_days: int = 0
var gates: Array = []
var venom: int = 0
var blood_day: int = 0
var vault: int = 0
var frog_stones: int = 0
var rain_days: int = 0
var slurry: int = 0
var slurry_wait: int = 0
var credit: int = 0
var temper: Dictionary = {}
var breaths: float = 0.0
var stone: bool = false
var frozen: Dictionary = {}
var reserve: int
var years: int = 0
var leaf_until: float = 0.0
var mind: int
var lost: int = 0


func _init() -> void:
	money = int(b.start)
	mind = int(b.mind)
	reserve = int(b.reserve)
	for key: String in items:
		var item: Dictionary = items[key]
		item.rank = int(item.rank)
		if ids.has(item.name) or not book.types.has(item.effect) or item.rank<1 or item.rank>b.max_rank:
			push_error(FILE+".items."+key)
		ids[item.name] = key
	for rows: Array in [book.recipes,book.moves]:
		for row: Dictionary in rows:
			if row.has("out") and not items.has(row.out):
				push_error(FILE+".recipes."+row.out)
			for id: String in row.parts:
				if not items.has(id) or row.parts[id]<1:
					push_error(FILE+".parts."+id)
	for id: String in book.start:
		_add(id,true)


func _add(id: String, ready: bool) -> void:
	if not bag.has(id):
		if id==book.oath:
			breaths = 10.0
		bag[id] = {"raw":0,"bound":0,"food":int(items[id].get("days",b.grain))}
	var field: String = "bound" if ready else "raw"
	bag[id][field] += 1


## 名称与阶段用于图鉴和切磋共用的状态栏。
func realm() -> String:
	var label: String = book.stages[stage] if rank<b.immortal else book.trials[rank]
	return ui.cult % [book.ranks[rank],label]


## 返回当前可用数量，断粮时暂时停用整组。
func count(id: String) -> int:
	return int(bag[id].bound) if bag.has(id) and not frozen.has(id) and bag[id].food>0 else 0


## 同阶蛊抵抗更强，压制低阶蛊更省。收服后用炼化池剩余的真元继续。
func resistance(id: String) -> int:
	var gap: int = maxi(0,rank-items[id].rank)
	var cost: int = ceili((b.will+b.resist*items[id].rank)/(1.0+gap))
	return maxi(int(b.water),cost)


## 预览与喂养共用选材规则，优先消耗年数最少的可用寿蛊。
func lifespan_meal() -> String:
	var meal: String = ""
	for candidate: String in bag:
		if items[candidate].has("years") and count(candidate)>0:
			if meal=="" or items[candidate].years<items[meal].years:
				meal = candidate
	return meal


## 固定比例只用于六转普通食材，不抵扣寿蛊、血食或自养。
func can_substitute(id: String) -> bool:
	if not items.has(id) or id==book.snack:
		return false
	var x: Dictionary = items[id]
	return x.rank==6 and not x.get("bead_feed",false) and not x.get("self_feed",false) and not x.has("storage") and not x.has("annual") and not x.get("feed_life",false)


## 每份抵扣按百分之一元石累计。预览和结算共享同一算法。
func _discount(id: String, base: int) -> int:
	return credit+base*slurry if can_substitute(id) else 0


## 铁骨和精铁骨取较高层次，钢筋与古铜皮另计。
func toughness() -> int:
	var bone: int = 2 if temper.get("fine",0)>=5 else int(temper.get("iron",0)>0)
	bone = maxi(bone,int(temper.get("jade",0)))
	var skin: int = maxi(int(temper.get("skin",0)>=4),int(temper.get("ice",0)))
	skin = maxi(skin,2*int(temper.get("turtle",0)))
	var pair: int = int(temper.get("jade",0)>0 and temper.get("ice",0)>0)
	return bone+skin+pair+int(temper.get("sinew",0)>=3)


## 十钧之力按体质提高上限，避免消耗已无法承载的蛊。
func weight_limit() -> int:
	return mini(8,3+toughness())


## 升炼沿用原蛊的唯一编号，失蛊后新购仍从六转起。
func travel_rank() -> int:
	var id: String = book.border.travel
	return int(book.border.promotion.rank) if bag.get(id,{}).get("promoted",false) else int(items[id].rank)


## 报价不改库存，整组喂食按只计价。
func price(kind: String, id: String) -> int:
	if kind=="refine":
		var deficit: int = maxi(0,resistance(id)-reserve)
		return ceili(deficit/b.bulk)
	if kind=="feed":
		var need: int = eye_cost(id)
		if need>0 and jade>=need:
			return 0
		if items[id].get("bead_feed",false):
			return 0
		if items[id].has("storage") or items[id].get("feed_life",false) or items[id].get("self_feed",false):
			return 0
		var row: Dictionary = bag.get(id,{"raw":0,"bound":0})
		if items[id].has("annual"):
			var annual: int = int(items[id].annual)
			var days: int = int(items[id].days)
			var price_now: int = floori(annual*(annual_days+days)/365.0)-floori(annual*annual_days/365.0)
			return price_now*(int(row.raw)+int(row.bound))
		var base: int = int(b.feed*(row.raw+row.bound)*items[id].get("ration_cost",1))
		return base-floori(_discount(id,base)/100.0)
	return int(b[kind]*items[id].rank)


## 原料必须全部已炼化且有粮。
func meets(parts: Dictionary) -> bool:
	for id: String in parts:
		if count(id)<parts[id]:
			return false
	return true


func _consume(id: String, quantity: int) -> void:
	bag[id].bound -= quantity
	if bag[id].bound==0:
		for i: int in slots.size():
			if slots[i]==id:
				slots[i] = ""
		if bag[id].raw==0:
			bag.erase(id)
			if id==book.oath:
				breaths = 0
			if id==book.frog:
				money += frog_stones
				frog_stones = 0
			if id==book.heart:
				venom = 0
			if id==book.tunnel:
				gates.clear()
				annual_days = 0


## 装配只记录引用，合炼或饿死后会立即失效。
func manage(kind: String, id: String, slot: int = 0) -> String:
	if not items.has(id):
		return ui.noitem
	var item: Dictionary = items[id]
	if item.rank>rank and not (kind=="feed" and bag.has(id) and item.has("legacy_rank")):
		return ui.need % book.ranks[item.rank]
	if kind=="promote":
		var upgrade: Dictionary = book.border.promotion
		if id!=book.border.travel or count(id)!=1:
			return ui.missing
		if rank<upgrade.rank:
			return ui.need % book.ranks[int(upgrade.rank)]
		if travel_rank()>=upgrade.rank:
			return ui.unique
		if money<upgrade.money:
			return ui.short
		if beads<upgrade.beads:
			return ui.immortal
		money -= int(upgrade.money)
		beads -= int(upgrade.beads)
		bag[id].promoted = true
		return ui.ok
	if kind=="equip":
		if slot<0 or slot>=slots.size() or count(id)==0:
			return ui.hungry if bag.has(id) and bag[id].food<=0 else ui.missing
		if item.effect=="relic" or item.get("passive",false):
			return ui.sloterr
		var old: int = slots.find(id)
		if old>=0:
			slots[old] = ""
		slots[slot] = id if old!=slot else ""
		return ui.ok
	if kind not in ["buy","feed","refine"]:
		return ui.noitem
	var cost: int = price(kind,id)
	if money<cost:
		return ui.short
	match kind:
		"buy":
			if sovereign and id==book.border.fetus:
				return ui.unique
			if id==book.oath and bag.has(id):
				return ui.brief_full
			if item.rank>=b.immortal and (bag.has(id) or prisoner==id):
				return ui.unique
			_add(id,false)
		"refine":
			if not bag.has(id) or bag[id].raw<1:
				return ui.raw
			if bag[id].food<=0:
				return ui.hungry
			reserve += cost*int(b.bulk)-resistance(id)
			bag[id].raw -= 1
			bag[id].bound += 1
		"feed":
			if not bag.has(id):
				return ui.raw
			if item.has("storage"):
				return ui.special_storage
			if item.get("self_feed",false):
				return ui.auto
			if item.get("bead_feed",false):
				if bag[id].food>0:
					return ui.busy
				if beads<1:
					return ui.immortal
				beads -= 1
				bag[id].food = int(item.days)
				return ui.ok
			if bag[id].food>=b.limit:
				return ui.busy
			if item.has("annual"):
				if bag[id].food+item.days>b.limit:
					return ui.annual_busy
				annual_days = (annual_days+int(item.days))%365
			if item.get("feed_life",false):
				var meal: String = lifespan_meal()
				if meal=="":
					return ui.need_life
				_consume(meal,1)
			var need: int = eye_cost(id)
			if need>0 and jade>=need:
				jade -= need
			elif slurry>0 and can_substitute(id):
				var base: int = int(b.feed*(bag[id].raw+bag[id].bound)*item.get("ration_cost",1))
				credit = _discount(id,base)%100
				slurry = 0
			if id==book.heart:
				venom = mini(venom+1,10)
			if id==book.blood:
				if frozen.has(id):
					return ui.missing
				if blood_day==day or mind<b.mind_cost or bag[id].bound+bag[id].raw>500000000:
					return ui.blood
				blood_day = day
				mind -= int(b.mind_cost)
				bag[id].bound *= 2
				bag[id].raw *= 2
			bag[id].food = mini(int(b.limit),maxi(0,bag[id].food)+int(item.get("days",b.grain)))
	money -= cost
	return ui.ok


## 合炼先核验再一次扣料，杀招只登记阵容。
func combine(index: int, killer: bool) -> String:
	var table: Array = book.moves if killer else book.recipes
	if index<0 or index>=table.size():
		return ui.noitem
	var row: Dictionary = table[index]
	if not meets(row.parts):
		return ui.missing
	if killer:
		move = index
		return ui.ok
	var item: Dictionary = items[row.out]
	if rank<item.rank:
		return ui.need % book.ranks[item.rank]
	var cost: int = price("craft",row.out)
	if cost>money:
		return ui.short
	if row.out==book.oath and bag.has(row.out):
		return ui.brief_full
	if item.rank>=b.immortal and (bag.has(row.out) or prisoner==row.out):
		return ui.unique
	if bag.has(row.out) and bag[row.out].food<=0:
		return ui.hungry
	var catalyst: String = row.get("catalyst","")
	if catalyst!="":
		if beads<1:
			return ui.immortal
		beads -= 1
	for id: String in row.parts:
		if id!=catalyst:
			_consume(id,int(row.parts[id]))
	money -= cost
	for i: int in int(row.get("quantity",1)):
		_add(row.out,true)
	return ui.ok


## 只在场景推进时计息，跨日也会消散。旧档同组限时蛊一起计时。
func advance_breaths(seconds: float) -> bool:
	if not is_finite(seconds) or seconds<=0 or not bag.has(book.oath):
		return false
	breaths = maxf(0,breaths-seconds)
	if breaths>0:
		return false
	frozen.erase(book.oath)
	bag[book.oath].raw = 0
	_consume(book.oath,bag[book.oath].bound)
	return true


## 采集与修行推进一天，断粮停用，超过宽限期饿死。
func tick_day(harvest: bool = true, clock_managed: bool = false) -> void:
	if not clock_managed and crystal():
		reset_wall()
	day += 1
	mountain_news = ""
	shock = 0
	lost = 0
	if harvest:
		money += int(b.harvest)
	beads = int(b.beads) if rank>=b.immortal else 0
	mind = int(b.mind)
	reserve = int(b.reserve)
	var grow: bool = rain_days>0 and count(book.grass)>0
	rain_days = maxi(0,rain_days-1)
	slurry_wait = maxi(0,slurry_wait-1)
	for id: String in bag.keys():
		if items[id].get("brief",false):
			lost += int(bag[id].raw+bag[id].bound)
			frozen.erase(id)
			bag[id].raw = 0
			_consume(id,bag[id].bound)
			continue
		if frozen.has(id):
			frozen[id] -= 1
			if frozen[id]<=0:
				frozen.erase(id)
			continue
		if items[id].has("storage") or items[id].get("self_feed",false):
			continue
		if count(id)>0:
			money += int(items[id].get("daily_stones",0))
			beads += int(items[id].get("daily_beads",0))
		bag[id].food -= 1
		if id==book.blood and bag[id].food<=0 and bag[id].bound+bag[id].raw>1:
			var loss: int = floori((bag[id].bound+bag[id].raw)*0.5)
			var raw: int = mini(loss,bag[id].raw)
			bag[id].raw -= raw
			bag[id].bound -= loss-raw
			bag[id].food = 1
			lost += loss
		if bag[id].food<=-b.starve:
			if id==book.butterfly:
				var amount: int = bag[id].raw+bag[id].bound
				if not bag.has(book.liquor):
					_add(book.liquor,false)
					amount -= 1
				bag[book.liquor].raw += amount
			else:
				lost += int(bag[id].raw+bag[id].bound)
			bag[id].raw = 0
			_consume(id,bag[id].bound)
	if grow:
		grow_leaf()
	if prisoner!="":
		holding_days -= 1
		if formation:
			_add(prisoner,true)
			mountain_news = book.theft.ui.done % items[prisoner].name
		elif holding_days<=0:
			mountain_news = book.theft.ui.lost % items[prisoner].name
		if formation or holding_days<=0:
			prisoner = ""
			holding_days = 0


## 一至四转巅峰需要冲击晶膜。升仙仍走渡劫条件。
func crystal() -> bool:
	return rank<b.ascend and stage==book.stages.size()-1 and not stone


## 当前温养目标，石窍与渡劫不走此路径。
func wall_target() -> int:
	if crystal():
		return int(b.crystal_need[rank])
	if stone or rank>=b.immortal or stage>=book.stages.size()-1:
		return 0
	return int(b.wall_cost[stage])


## 变更窍壁时清除旧进度。
func reset_wall() -> void:
	wall = 0
	quiet = 0.0


## 中断按游戏内小时计时，普通温养不会丢失。
func rest_wall(hours: float) -> void:
	if crystal() and wall>0 and hours>0:
		quiet += hours
		if quiet>=b.crystal_window:
			reset_wall()


## 凡人四阶，升仙和仙人渡劫抽象为本转胜场门槛。舍利只能升同转小境界。
func train(relic: bool = false) -> String:
	if stone:
		return ui.stone_lock
	if rank>=b.max_rank:
		return ui.end
	var mortal: bool = rank<b.immortal
	var steps: int = book.stages.size() if mortal else int(b.immortal_steps)
	if relic:
		if not mortal or stage>=steps-1:
			return ui.level
		for id: String in bag:
			if items[id].effect=="relic" and items[id].rank==rank and count(id)>0:
				_consume(id,1)
				reset_wall()
				stage += 1
				return realm()
		return ui.level
	if crystal():
		return ui.wall_gate
	if money<b.train:
		return ui.short
	if stage==steps-1 and rank>=b.ascend and wins==0:
		return ui.condition
	reset_wall()
	money -= int(b.train)
	stage += 1
	if stage==steps:
		stage = 0
		rank += 1
		wins = 0
	if rank>=b.immortal:
		marks.trial(rank,stage)
	tick_day(false)
	return realm()


## 比试获胜时结算演武资源。
func reward() -> String:
	wins += 1
	total += 1
	money += int(b.reward)
	return ui.won % int(b.reward)


## 只保存永久进度，切磋中的状态不会带入下一场。
func snapshot() -> Dictionary:
	return {"version":1,"soul":soul,"formation":formation,"prisoner":prisoner,"holding_days":holding_days,"marks":marks.snapshot(),"sovereign":sovereign,"shock":shock,"wall":wall,"quiet":quiet,"slurry":slurry,"slurry_wait":slurry_wait,"credit":credit,"temper":temper.duplicate(),
		"breaths":breaths,"rain_days":rain_days,"frog_stones":frog_stones,"jade":jade,"annual_days":annual_days,"gates":gates.duplicate(),"venom":venom,"blood_day":blood_day,"physique":physique.duplicate(),"stone":stone,
		"vault":vault,"frozen":frozen.duplicate(),"years":years,"leaf_until":leaf_until,"bag":bag.duplicate(true),"slots":slots.duplicate(),"move":move,
		"day":day,"money":money,"rank":rank,"stage":stage,"wins":wins,"total":total,
		"beads":beads,"mind":mind,"reserve":reserve}


func _number(n: Variant, low: int, high: int = 1000000000) -> bool:
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n) and n==int(n) and n>=low and n<=high


## 拒绝未知蛊、越阶库存、无效栏位、负数及非整数，不部分覆盖现有进度。
func restore(s: Variant) -> bool:
	if not s is Dictionary or s.get("version")!=1 or not s.get("bag") is Dictionary:
		return false
	for key: String in ["money","day","rank","stage","wins","total","beads","mind"]:
		if not _number(s.get(key),0):
			return false
	if s.rank<1 or s.rank>b.max_rank or s.day<1 or s.wins>s.total or s.mind>b.mind or s.beads>b.beads+items[book.emperor].daily_beads:
		return false
	if s.stage>=(book.stages.size() if s.rank<b.immortal else int(b.immortal_steps)):
		return false
	if not _number(s.get("move"),-1,book.moves.size()-1) or not s.get("slots") is Array or s.slots.size()!=slots.size():
		return false
	if not _number(s.get("years",0),0):
		return false
	var until: Variant = s.get("leaf_until",0.0)
	if typeof(until) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(until) or until<0:
		return false
	if not _number(s.get("reserve",b.reserve),0,int(b.reserve)):
		return false
	var clean: Dictionary = {}
	for id: Variant in s.bag:
		if not items.has(id) or items[id].get("legacy_rank",items[id].rank)>s.rank or not s.bag[id] is Dictionary:
			return false
		var r: Dictionary = s.bag[id]
		if not _number(r.get("food"),1-int(b.starve),int(items[id].days if items[id].get("bead_feed",false) else b.limit)) or not _number(r.get("raw"),0) or not _number(r.get("bound"),0):
			return false
		if r.raw+r.bound<1 or (items[id].rank>=b.immortal and r.raw+r.bound>1):
			return false
		clean[id] = {"raw":int(r.raw),"bound":int(r.bound),"food":int(b.grain) if items[id].get("self_feed",false) or items[id].has("storage") else int(r.food)}
		if not r.get("promoted",false) is bool:
			return false
		if r.get("promoted",false):
			if id!=book.border.travel or s.rank<book.border.promotion.rank or r.bound!=1:
				return false
			clean[id].promoted = true
	for id: Variant in s.slots:
		if id!="" and (not clean.has(id) or clean[id].bound==0 or s.slots.count(id)>1):
			return false
	if not _number(s.get("blood_day",0),0,int(s.day)) or not _number(s.get("vault",0),0,100):
		return false
	if not s.get("stone",false) is bool or not s.get("physique",{}) is Dictionary or not s.get("frozen",{}) is Dictionary:
		return false
	var target: int = 0
	if not s.get("stone",false) and s.rank<b.immortal:
		if s.stage<book.stages.size()-1:
			target = int(b.wall_cost[int(s.stage)])
		elif s.rank<b.ascend:
			target = int(b.crystal_need[int(s.rank)])
	if not _number(s.get("wall",0),0,maxi(0,target-1)):
		return false
	var idle: Variant = s.get("quiet",0)
	if typeof(idle) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(idle) or idle<0 or idle>=b.crystal_window:
		return false
	if idle>0 and (s.stage!=book.stages.size()-1 or s.get("wall",0)==0):
		return false
	var gains: Dictionary = {}
	for id: String in s.get("physique",{}):
		if not items.has(id) or not items[id].has("limit") or not _number(s.physique[id],0,int(items[id].limit)):
			return false
		gains[id] = int(s.physique[id])
	var protected: Dictionary = {}
	for id: String in s.get("frozen",{}):
		if not clean.has(id) or not _number(s.frozen[id],1,30):
			return false
		protected[id] = int(s.frozen[id])
	if not _number(s.get("venom",0),0,10) or (s.get("venom",0)>0 and not clean.has(book.heart)):
		return false
	if not _number(s.get("rain_days",0),0,3) or not _number(s.get("frog_stones",0),0,20):
		return false
	if s.get("frog_stones",0)>0 and not clean.has(book.frog):
		return false
	if not _number(s.get("jade",0),0):
		return false
	if not _number(s.get("annual_days",0),0,364):
		return false
	var ends: Variant = s.get("gates",[])
	if not ends is Array or ends.size()>2 or (not ends.is_empty() and not clean.has(book.tunnel)):
		return false
	for gate: Variant in ends:
		if not gate is String or ends.count(gate)!=1:
			return false
	var remaining: Variant = s.get("breaths",10 if clean.has(book.oath) else 0)
	if typeof(remaining) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(remaining) or remaining<0 or remaining>10 or (remaining>0)!=clean.has(book.oath):
		return false
	if not _number(s.get("slurry",0),0,int(book.slurry_limit)) or not _number(s.get("credit",0),0,99):
		return false
	if not _number(s.get("slurry_wait",0),0,int(book.slurry_wait)) or not s.get("temper",{}) is Dictionary:
		return false
	var progress: Dictionary = {}
	var caps: Dictionary = {"iron":1,"skin":4,"fine":5,"sinew":3,"jade":1,"ice":1,"wolf":3,"turtle":1}
	for key: Variant in s.get("temper",{}):
		if not caps.has(key) or not _number(s.temper[key],0,caps[key]):
			return false
		progress[key] = int(s.temper[key])
	if not s.get("sovereign",false) is bool or not _number(s.get("shock",0),0,int(book.border.limit)):
		return false
	if s.get("sovereign",false) and (s.rank<items[book.border.fetus].rank or clean.has(book.border.fetus)):
		return false
	if s.get("shock",0)>0 and (s.rank<b.immortal or s.get("sovereign",false)):
		return false
	var ledger: Marks = Marks.new()
	if s.has("marks") and not ledger.restore(s.marks):
		return false
	var captive: Variant = s.get("prisoner","")
	if not captive is String or not s.get("formation",false) is bool:
		return false
	if not _number(s.get("soul",book.theft.soul),0,int(book.theft.limit)) or not _number(s.get("holding_days",0),0,int(book.theft.days)):
		return false
	if (captive!="")!=(s.get("holding_days",0)>0) or ((captive!="" or s.get("formation",false)) and not s.get("sovereign",false)):
		return false
	if captive!="" and (not book.patrol_gu.pool.has(captive) or clean.has(captive)):
		return false
	soul = int(s.get("soul",book.theft.soul))
	prisoner = captive
	holding_days = int(s.get("holding_days",0))
	formation = s.get("formation",false)
	mountain_news = ""
	marks = ledger
	sovereign = s.get("sovereign",false)
	shock = int(s.get("shock",0))
	temper = progress
	credit = int(s.get("credit",0))
	jade = int(s.get("jade",0))
	slurry = int(s.get("slurry",0))
	slurry_wait = int(s.get("slurry_wait",0))
	breaths = float(remaining)
	gates = ends.duplicate()
	rain_days = int(s.get("rain_days",0))
	frog_stones = int(s.get("frog_stones",0))
	annual_days = int(s.get("annual_days",0))
	venom = int(s.get("venom",0))
	wall = int(s.get("wall",0))
	quiet = float(idle)
	physique = gains
	frozen = protected
	stone = s.get("stone",false)
	blood_day = int(s.get("blood_day",0))
	vault = int(s.get("vault",0))
	years = int(s.get("years",0))
	leaf_until = float(until)
	reserve = int(s.get("reserve",b.reserve))
	bag = clean
	slots = s.slots.duplicate()
	# 旧档保留实物，卸下已改作材料或超出当前境界的蛊。
	for i: int in slots.size():
		var loaded: String = slots[i]
		if loaded!="" and (items[loaded].rank>s.rank or items[loaded].get("passive",false)):
			slots[i] = ""
	for key: String in ["day","money","rank","stage","wins","total","beads","mind","move"]:
		set(key,int(s[key]))
	return true


func provision(id: String) -> String:
	var row: Dictionary = items[id]
	match row.travel:
		"life":
			years += int(row.years)
			_consume(id,1)
			return ui.years % years
		"wine_food":
			bag[book.liquor].food = mini(int(b.limit),maxi(0,bag[book.liquor].food)+int(items[book.liquor].days))
		"rice":
			mind = mini(int(b.mind),mind+int(b.drain))
	return ui.cast % row.name


func can_provision(row: Dictionary) -> bool:
	return row.get("travel","")!="wine_food" or bag.has(book.liquor)


## 一次性蛊耗尽时卸下对应栏位。
func consume_one(id: String) -> void:
	if count(id)>0:
		_consume(id,1)


## 一小时内重复用叶无效。
func consume_leaf(now: float) -> void:
	_consume(book.leaf,1)
	leaf_until = now+1.0


func grow_leaf() -> void:
	_add(book.leaf,true)


## 在至尊仙窍小南疆布设自爱、爱意仙阵。两枚阵芯用一次性布阵成本折算。
func build_peak() -> String:
	var cfg: Dictionary = book.theft
	if not sovereign:
		return ui.missing
	if formation:
		return cfg.ui.built
	if money<cfg.stones:
		return ui.short
	if beads<cfg.beads:
		return ui.immortal
	money -= int(cfg.stones)
	beads -= int(cfg.beads)
	formation = true
	return cfg.ui.built


## 只接收巡守副蛊表中的合法掉落。保留仙蛊唯一性及旧档境界约束。
func claim_patrol(id: String) -> bool:
	var cfg: Dictionary = book.patrol_gu
	if id!=cfg.fallback and not cfg.pool.has(id):
		return false
	if rank<cfg.rank or items[id].rank>rank:
		return false
	if items[id].rank>=b.immortal and (bag.has(id) or prisoner==id):
		return false
	_add(id,false)
	return true


## 巡守夺得的蛊归入未炼库存。
func capture_blade() -> void:
	_add(book.blade,false)


## 玉眼按整组蛊虫备料。数量不足时保持原来的元石报价。
func eye_cost(id: String) -> int:
	if not bag.has(id):
		return 0
	return int(items[id].get("jade_eyes",0))*int(bag[id].raw+bag[id].bound)
