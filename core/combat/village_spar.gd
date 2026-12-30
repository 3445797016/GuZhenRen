class_name VillageSpar
extends RefCounted
## 演武场切磋。出招先锁定方向，玩家能以走位避让或在近身时打断。
var final_exam: bool = false
var jade_hits: int = 0
var shield: int = 0
var armor: int = 0
var strength: int = 1
var light: bool = false
var invulnerable: float = 0.0
var weaken: float = 0.0
var boost_time: float = 0.0
var dot: float = 0.0
var dot_power: int = 0
var pulse: float = 0.0
var last_guard: int
var maximum: int
var effect: String = ""
var flash: float = 0.0
var active: bool = false:
	set(value):
		active = value
		if not value:
			loot = PatrolGu.new()
var rival: Vector2
var origin: Vector2
var end: Vector2
var phase: String = "idle"
var guard: int
var enemy_guard: int
var energy: int
var timer: float
var blades: int
var hurt: float
var recoil: float
var _rules: Dictionary
var _ring: Rect2
var _range: float
var _side: float = 1.0
var _cost: int


## 每次切磋使用临时架势。主角真实元海由 VillageWalk 负责。
const PatrolGu = preload("res://core/combat/patrol_gu.gd")
var theft_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var loot: PatrolGu = PatrolGu.new()
var patrol: bool = false
var muscle: int = 0
var body_guard: int = 0
var status: Dictionary = {}
var _resonance: Dictionary = {}
var entry: Vector2
var supply: int = 0
var clock: float = 0
var enemy_rank: int = 1


func begin(arena: Dictionary, rules: Dictionary, player: Vector2) -> bool:
	var b: Array = arena.bounds
	var bounds: Rect2 = Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])
	if active or not bounds.has_point(player):
		return false
	loot = PatrolGu.new()
	final_exam = false
	jade_hits = 0
	entry = player
	body_guard = 0
	enemy_rank = 1
	status.clear()
	_resonance.clear()
	supply = 0
	muscle = 0
	clock = 0
	patrol = arena.field=="patrol"
	_ring = bounds
	_rules = rules.spar
	_range = rules.range
	_cost = int(rules.cast_cost)
	rival = Vector2(arena.opponent[0],arena.opponent[1])
	if rival.distance_to(player)<_rules.reach:
		rival.y = _ring.end.y-_rules.reach
	guard = int(_rules.guard)
	enemy_guard = guard
	maximum = guard
	last_guard = guard
	shield = 0
	armor = 0
	strength = 1
	light = false
	invulnerable = 0
	weaken = 0
	dot = 0
	flash = 0
	boost_time = 0
	effect = ""
	energy = int(_rules.power)
	blades = 0
	_side = 1.0
	phase = "idle"
	timer = _rules.recover
	hurt = 0.0
	recoil = 0.0
	active = true
	return true


## 蓝线与碰撞使用同一线段，越界不会继续受到攻击。
func advance(dt: float, player: Vector2) -> String:
	if not active:
		return ""
	if not _ring.has_point(player):
		active = false
		return "leave"
	_age(dt)
	enemy_guard = loot.recover(enemy_guard,maximum)
	if enemy_guard==0:
		active = false
		return "win"
	if level("slow")>0:
		dt *= 0.55
	flash = maxf(0,flash-dt)
	invulnerable = maxf(0,invulnerable-dt)
	weaken = maxf(0,weaken-dt)
	boost_time = maxf(0,boost_time-dt)
	if boost_time<=0 and level("endurance")==0:
		strength = 1
	if dot>0:
		dot -= dt
		pulse -= dt
		if pulse<=0:
			pulse += 0.5
			enemy_guard = maxi(0,enemy_guard-dot_power)
			if enemy_guard==0:
				active = false
				return "win"
	timer -= dt
	hurt = maxf(0,hurt-dt)
	recoil = maxf(0,recoil-dt)
	if phase=="charge" or phase=="palm":
		if timer>0:
			return ""
		var hit: bool = Geometry2D.get_closest_point_to_segment(player,origin,end).distance_to(player)<=_rules.radius
		if phase=="charge":
			energy = maxi(0,energy-_cost)
			blades += 1
			_side *= -1
		if phase=="charge" and _spend("invite"):
			status.collected = level("collected")+1
			hit = false
		if hit and _spend("decoy"):
			hit = false
		if phase=="charge" and _spend("swallow"):
			supply += _cost
			hit = false
		if (level("quiet")>0 and level("scent")>0) or level("canopy")>0 or level("blind")>0 or level("hide")>0 or level("wall")>0:
			hit = false
		if hit and invulnerable<=0 and not _spend("luck"):
			var impact: int = int(_rules.blade if phase=="charge" else _rules.punch)
			impact = loot.impact(impact,phase=="charge")
			if _spend("orbit"):
				impact = 0
			elif _spend("blade" if phase=="charge" else "melee"):
				impact = ceili(impact*0.3)
			if phase=="palm" and _spend("thorn"):
				enemy_guard = maxi(0,enemy_guard-impact)
			if _spend("counter") or level("link")>0:
				enemy_guard = maxi(0,enemy_guard-ceili(impact*0.5))
			var decoy_hit: int = mini(impact,level("straw"))
			impact -= decoy_hit
			status.straw = level("straw")-decoy_hit
			if armor>0 or weaken>0:
				impact = ceili(impact*0.5)
				armor = maxi(0,armor-1)
			if level("yama")>0:
				impact = ceili(impact*(1.0-status.yama_shield))
			impact = maxi(0,impact-body_guard)
			var blocked: int = mini(shield,impact)
			shield -= blocked
			last_guard = guard
			guard = maxi(0,guard-impact+blocked)
			if guard<last_guard and level("seize")>0:
				status.interrupted = 1
			hurt = 0 if level("firm")>0 else _rules.stun
			if guard==0 and _spend("revive"):
				guard = ceili(_rules.guard*0.5)
			if enemy_guard==0:
				active = false
				return "win"
		phase = "idle"
		timer = _rules.recover
		if guard==0:
			active = false
			return "lose"
		return ""
	if level("chain")>0 or (phase=="flinch" and timer>0):
		return ""
	phase = "idle"
	if level("hide")>0 or (level("quiet")>0 and level("scent")>0):
		return ""
	var dist: float = rival.distance_to(player)
	var melee: bool = dist<=_rules.reach
	if timer<=0 and (melee or (level("stripped")==0 and energy>=_cost and dist<=_range)):
		origin = rival
		var direction: Vector2 = rival.direction_to(player)
		if direction.is_zero_approx():
			direction = Vector2.DOWN
		end = rival+direction*(_rules.reach if melee else _range)
		phase = "palm" if melee else "charge"
		timer = _rules.jab if melee else _rules.windup
	elif not melee and level("anchor")==0:
		var stop: float = _rules.reach*0.8 if energy<_cost or level("stripped")>0 else _rules.approach
		rival = rival.move_toward(player,minf(dt*loot.pace(_rules.pace),maxf(0,dist-stop)))
		if level("stripped")==0 and energy>=_cost and timer>0:
			var shift: Vector2 = rival.direction_to(player).orthogonal()*_side*dt*_rules.strafe
			if _ring.has_point(rival+shift):
				rival += shift
			else:
				_side *= -1
	return ""


## 沿出手方向发出直线月刃。只有中心投影在射程内且碰到身位才命中。
func fire(player: Vector2, direction: Vector2, refined: bool, power: float = 1.0) -> String:
	if not active:
		return ""
	if direction.is_zero_approx():
		return "wide"
	var axis: Vector2 = direction.normalized()
	var delta: Vector2 = rival-player
	if delta.dot(axis)<0 or absf(delta.cross(axis))>_rules.radius:
		return "wide"
	return strike(player,false,refined,power)


## 月刃和拳脚共用一次受击结算。架势耗尽即停止切磋。
func strike(player: Vector2, melee: bool, refined: bool = false, power: float = 1.0) -> String:
	if not active:
		return ""
	var dist: float = rival.distance_to(player)
	if dist>(_rules.reach if melee else _range):
		return "out" if melee else "wide"
	if final_exam and jade_hits>0:
		if not melee:
			return "jade_block"
		jade_hits -= 1
		enemy_guard = jade_hits
		recoil = _rules.stun
		phase = "flinch"
		timer = _rules.break_time
		if jade_hits==0:
			active = false
			return "win"
		return "jade_crack"
	var damage: int = int(_rules.strong if refined else _rules.blade)
	if melee:
		damage = (int(_rules.punch)+muscle)*(strength+int(level("phantom")>0))
	enemy_guard = maxi(0,enemy_guard-maxi(1,roundi(damage*power)))
	recoil = _rules.stun
	if melee:
		if level("myriad")>0 and level("mortal")==0:
			status.shades = mini(8,level("shades")+1)
		phase = "flinch"
		timer = _rules.break_time
		var pushed: Vector2 = rival + player.direction_to(rival)*(_rules.radius+level("shove"))
		rival = pushed.clamp(_ring.position,_ring.end-Vector2.ONE*0.01)
	if enemy_guard==0:
		if final_exam:
			jade_hits = 2
			enemy_guard = jade_hits
			phase = "idle"
			timer = _rules.recover
			return "jade_up"
		active = false
		return "win"
	return ""


## 只对巡守仙蛊掷一次。使用本场运势、永久道痕与对手运势，预览不推进随机序列。
func theft_rate(p: GuPractice) -> int:
	var id: String = loot.target(p,phase=="charge",level("stripped")>0)
	if id=="":
		return 0
	if p.items[id].rank<p.b.immortal:
		return 100
	var cfg: Dictionary = p.book.theft
	var rival_luck: int = cfg.opponents[p.book.patrol_gu.pool.find(id)]
	var gain: int = mini(int(cfg.mark_cap),floori(float(p.marks.counts.get(cfg.fortune,0))/cfg.mark_unit))
	return clampi(int(cfg.base+gain+level("luck")*cfg.per_luck-rival_luck+cfg.yama*int(level("yama")>0)),int(cfg.low),int(cfg.high))


## 按本次演武的境界建立对手架势上限。
func scale_trial(p: GuPractice) -> void:
	enemy_rank = p.rank
	if patrol:
		loot.prepare(p)
	body_guard = p.toughness()
	muscle = 0
	for gain: int in p.physique.values():
		muscle += gain
	maximum = int(_rules.guard+(p.rank-1)*p.b.rank_guard)
	enemy_guard = maximum
	energy += (p.rank-1)*_cost


## 检查阵容、心神与真元。攻防与其他切磋动作使用同一条时间线。
func invoke(v: VillageWalk, slot: int) -> String:
	if active and final_exam:
		effect = ""
		return v.world.combat.final_only
	var p: GuPractice = v.practice
	var ui: Dictionary = p.ui
	var b: Dictionary = p.b
	effect = ""
	if not active or slot<0 or slot>p.slots.size():
		return ui.nobattle
	var killer: bool = slot==p.slots.size()
	if killer and loot.pending!="":
		var sealed: String = loot.seal(p)
		if loot.pending=="":
			effect = "sealed"
		return sealed
	var row: Dictionary
	var tier: int = 0
	if killer:
		if p.move<0:
			return ui.noitem
		row = p.book.moves[p.move]
		if row.get("yama",false) and level("yama")>0:
			row = p.book.moves[p.book.theft.hand]
		if not p.meets(row.parts):
			return ui.missing
		if p.mind<b.mind_cost:
			return ui.focus
		for key: String in row.parts:
			tier = maxi(tier,p.items[key].rank)
	else:
		var id: String = p.slots[slot]
		if id=="":
			return ui.noitem
		if p.count(id)==0:
			return ui.hungry
		row = p.items[id]
		tier = row.rank
	if not killer and p.slots[slot]==v.world.hunt.gu:
		var reason: String = v.exam.limit_reason(v)
		if reason!="":
			return reason
	if row.get("passive",false):
		return ui.passive
	if row.get("outside",false):
		return ui.fieldonly
	if row.get("weighted",false) and p.physique.get(p.slots[slot],0)>=p.weight_limit():
		return ui.heavy_cap
	if row.has("forge") and p.temper.get(row.forge,0)>=row.steps:
		return ui.forged
	if row.get("extract",false):
		if level("stripped")>0 or level("seize")>0:
			return ui.no_target
		if level("chain")==0:
			return ui.chain_first
	if row.get("swap",false) and rival.distance_to(v.pos)>_rules.reach:
		return ui.swap_near
	if (row.get("swap",false) or row.get("swap_combo",false)) and (not v.walkable(rival) or not _ring.has_point(rival)):
		return ui.swap_block
	if row.get("wheel",false) and level("cracked")>0:
		return ui.cracked
	if row.get("ghost",false) and level("cracked")>0 and p.count(p.book.bone_fuel)==0:
		return ui.bone_needed
	if row.get("needs_year",false) and p.years<1:
		return ui.no_year
	if row.get("predict",false) and level("luck")<=0:
		return ui.no_luck
	if row.get("yama",false) and p.soul<p.book.theft.soul_fee:
		return p.book.theft.ui.low
	if row.get("ghost_hand",false):
		var desired: String = loot.target(p,phase=="charge",level("stripped")>0)
		if p.sovereign and p.prisoner!="" and desired!="" and p.items[desired].rank>=b.immortal:
			return p.book.theft.ui.busy
		if level("seize")>0 or loot.target(p,phase=="charge",level("stripped")>0)=="":
			return ui.no_target
	elif row.get("seize",false) and (level("seize")>0 or level("stripped")>0):
		return ui.no_target
	if row.get("emperor",false) and level("made")>0:
		return ui.delay
	if row.get("watch",false) and p.mind<b.drain:
		return ui.focus_cost
	if not p.can_provision(row):
		return ui.missing
	if row.get("single_leaf",false) and v.hours<p.leaf_until:
		return ui.leaf_wait
	var info: Dictionary = p.marks.profile(row,p.sovereign) if killer else {}
	var kind: String = row.effect
	var cost: int = int(b.move_cost if killer else b.gu_cost)+int(row.get("extra_cost",0))
	var refined: bool = false
	var discount: bool = level("frugal")>0 and tier<b.immortal and kind!="wine"
	if discount:
		cost = ceili(cost*0.5)
	if kind=="wine":
		if tier!=p.rank or p.stage==p.book.stages.size()-1:
			return ui.wrong
		if v.power<v.rules.brew_cost:
			return ui.power
		v.power -= v.rules.brew_cost
		v.middle += v.rules.brew_yield
	elif tier>=b.immortal:
		var need: int = int(row.get("bead_cost",2)) if killer else 1
		if p.beads<need:
			return ui.immortal
		if killer and not p.marks.pay_soul(info.cost):
			return p.marks.cfg.ui.short_soul % info.cost
		p.beads -= need
	elif supply>=cost:
		supply -= cost
	elif v.middle>=cost:
		v.middle -= cost
		refined = true
	elif v.power>=cost:
		v.power -= cost
	else:
		return ui.power
	if discount:
		_spend("frugal")
	if killer:
		p.mind -= int(b.mind_cost)
	effect = kind
	flash = 0.48
	var delta: Vector2 = rival-v.pos
	var force: int = int(b.attack+tier*b.rank_force+p.stage)
	var damage: int = 0
	if level("mark")>0:
		v.facing = delta.normalized()
	var slash: bool = row.get("aimed",false) if row.has("actions") else kind in ["moon","moonpower","far","arc","bleed","burst","burn","frost","drain"]
	if slash:
		var reach: float = b.reach*(2 if kind=="far" else 1)
		var missed: bool = delta.dot(v.facing)<0 or absf(delta.cross(v.facing))>_rules.radius
		if delta.length()>reach or (kind!="arc" and missed):
			effect = "miss"
			return ui.aim % row.name
		damage = force
	var path: String = p.marks.cfg.moves[row.name] if killer else p.marks.cfg.gu[p.slots[slot]]
	if row.has("actions"):
		return _resolve(v,row,slot,refined,path,info.power if killer else p.marks.factor(path,p.sovereign))
	match kind:
		"moon","moonpower","far","arc":
			damage = int(b.moon)
			if kind=="moonpower":
				damage *= 3
			if kind=="moon" and light:
				damage *= 2
				light = false
		"light":
			light = true
		"giant":
			strength = 3
			boost_time = b.span*2
			p.mind = mini(int(b.mind),p.mind*strength)
		"storm":
			shield += p.marks.scale(int(b.shield),path,p.sovereign)
			if delta.length()<=b.storm_radius:
				damage = force*2
				dot_power = p.marks.scale(ceili(force/4.0),path,p.sovereign)
				dot = b.span
				pulse = 0.5
	if damage>0:
		if _spend("prepare"):
			damage *= 2
		enemy_guard = maxi(0,enemy_guard-p.marks.scale(damage,path,p.sovereign)*(2 if refined else 1))
		recoil = _rules.stun
	if enemy_guard==0:
		active = false
		return "win"
	return ui.cast % row.name


## 外部资源由主线结算。受伤中断强取，护盾完全吸收则不中断。
func channel(v: VillageWalk, dt: float) -> String:
	if not active or dt<=0:
		return ""
	var p: GuPractice = v.practice
	if level("yama")>0:
		status.yama_clock += minf(dt,status.yama)
		var elapsed: int = floori(status.yama_clock)
		status.yama_clock -= elapsed
		p.soul = maxi(0,p.soul-elapsed*int(p.book.theft.drain))
		status.yama = maxf(0,status.yama-dt)
		if p.soul==0 or status.yama<=0:
			status.yama = 0
			status.summon = 0
	var escaped: String = loot.tick(dt)
	if level("canopy")>0:
		var drain: float = minf(dt,status.canopy)*v.rules.cast_cost
		status.canopy = maxf(0,status.canopy-dt) if v.power>=drain else 0.0
		v.power = maxf(0,v.power-drain)
	if level("spring")>0:
		_restore_power(v,minf(dt,status.spring)*p.b.regen*float(_resonance.get("spring",1.0)))
		status.spring = maxf(0,status.spring-dt)
	if level("seize")>0:
		if _spend("interrupted"):
			status.seize = 0
			status.root = 0
			return p.ui.break_seize
		status.seize = maxf(0,status.seize-dt)
		if level("seize")==0:
			status.stripped = 1
			status.root = 0
			energy = 0
			if phase=="charge":
				phase = "idle"
			if patrol:
				p.capture_blade()
				return p.ui.seized
			return p.ui.disarm
	return escaped


## 剩余状态层数或持续秒数。
func level(key: String) -> int:
	return ceili(float(status.get(key,0)))


func _spend(key: String) -> bool:
	if level(key)<=0:
		return false
	if key=="luck" and level("preserve")>0:
		status.preserve -= 1
		return true
	status[key] -= 1
	return true


func _tick_value(key: String, amount: int) -> int:
	if amount<=0:
		return 0
	return maxi(1,roundi(amount*float(_resonance.get(key,1.0))))


func _age(dt: float) -> void:
	clock += dt
	while clock>=0.5:
		clock -= 0.5
		if level("straw")>0:
			status.straw = mini(level("straw_cap"),level("straw")+1)
		if level("watercoat")>0:
			shield += _tick_value("watercoat",2)
		if level("regen")>0:
			guard = mini(_rules.guard,guard+_tick_value("regen",3))
		if level("myriad")>0:
			if level("mortal")>0:
				status.shades = maxi(0,level("shades")-1)
			else:
				status.shades = mini(8,level("shades")+1)
			enemy_guard = maxi(0,enemy_guard-_tick_value("myriad",level("shades")))
		if level("summon")>0:
			enemy_guard = maxi(0,enemy_guard-_tick_value("summon",4))
		if level("wolves")>0:
			enemy_guard = maxi(0,enemy_guard-_tick_value("wolves",3+level("howl")))
		if _spend("doom") and level("doom")==0:
			enemy_guard = maxi(0,enemy_guard-_tick_value("doom",40))
	for key: String in ["myriad","chain","crystal","root","wall","blind","haste","hide","slow","anchor","mark","regen","summon","wolves","phantom","firm","link","howl","watercoat","endurance","wood","quiet","scent"]:
		if level(key)>0:
			status[key] = maxf(0,float(status[key])-dt)
	if level("myriad")==0:
		status.shades = 0


func _restore_power(v: VillageWalk, amount: float) -> void:
	v.power = minf(v.rules.capacity-v.middle,v.power+amount)


func _shift(offset: Vector2) -> void:
	rival = (rival+offset).clamp(_ring.position+Vector2.ONE*0.15,_ring.end-Vector2.ONE*0.15)


func _scaled(amount: int, multiplier: float) -> int:
	return maxi(1,roundi(amount*multiplier)) if amount>0 else amount


func _resolve(v: VillageWalk, row: Dictionary, slot: int, refined: bool, path: String, multiplier: float) -> String:
	var p: GuPractice = v.practice
	var b: Dictionary = p.b
	var hit: int = 0
	var old_shield: int = shield
	var old_guard: int = guard
	var healing: bool = false
	var facing: Vector2 = v.facing
	var unit: int = int(b.drain)
	var cap: int = int(_rules.guard)
	var id: String = p.slots[slot] if slot<p.slots.size() else ""
	var msg: String = p.ui.cast % row.name
	for op: Array in row.actions:
		var key: String = op[0]
		var n: int = int(op[1])
		# 持续效果按施放时流派结算，不随下一次出招变动。
		if key in ["regen","spring","watercoat","myriad","summon","wolves","doom"]:
			_resonance[key] = multiplier
		elif key=="mortal_host":
			_resonance.myriad = multiplier
		elif key=="call_wolves":
			_resonance.wolves = multiplier
		elif key=="blizzard":
			_resonance.regen = multiplier
		if key in ["heal","selfheal","recover","leaf"]:
			healing = true
		if key in ["jet","wave","wing_step","forward","back","side","turn","leap","chase"]:
			n = mini(int(p.marks.cfg.max_step),_scaled(n,multiplier))
		if row.get("wooden",false) and level("wood")>0:
			n *= 2
		var aim: Vector2 = v.pos.direction_to(rival)
		match key:
			"watercoat","canopy","spring","decoy":
				status[key] = n
			"endurance":
				status.endurance = n
				boost_time += n
				strength = maxi(strength,2)
			"venom":
				dot_power = int(b.regen)+p.venom
				dot = n*0.5
				dot_power = _scaled(dot_power,multiplier)
				pulse = 0.1
			"invite":
				if level("collected")>0:
					hit += int(b.moon)*level("collected")
					status.collected = 0
					status.invite = 0
				else:
					status.invite = n
			"yama":
				p.soul -= int(p.book.theft.soul_fee)
				status.yama = p.book.theft.window
				status.yama_clock = 0.0
				status.yama_shield = p.book.theft.shield
				status.summon = n*int(p.book.theft.window)
				_resonance.summon = multiplier
				msg = p.book.theft.ui.start
			"ghost_hand":
				var rate: int = theft_rate(p)
				if rate<100 and theft_rng.randi_range(1,100)>rate:
					return p.book.theft.ui.miss % rate
				var target: String = loot.target(p,phase=="charge",level("stripped")>0)
				phase = "idle"
				timer = b.control*multiplier
				if target==p.book.blade:
					status.stripped = 1
					energy = 0
					if patrol:
						p.capture_blade()
					msg = p.ui.seized if patrol else p.ui.disarm
				else:
					msg = loot.take(p)
			"seize":
				status.seize = n
				status.root = n
				msg = p.ui.pending
			"watch":
				p.mind -= unit
			"immortal_lotus":
				p.beads = mini(int(b.beads)+1,p.beads+n+1)
				status.made = 1
			"rainbow":
				if v.pos.distance_to(rival)<=_rules.reach:
					hit += n*unit
					phase = "flinch"
					timer = b.control
			"roll":
				if v.pos.distance_to(rival)<=_rules.reach:
					hit += n*unit*(2 if level("heavy")>0 else 1)
			"hit": hit += n*unit
			"swarm": hit += unit*mini(6,p.count(id))
			"armor": armor = n
			"shield": shield += n*unit
			"bulk":
				status.heavy = 1
				shield += n*unit
				status.root = 1
			"light": light = true
			"power":
				strength = 1+n
				boost_time = b.span*2
			"bitter":
				strength = 1+ceili(3.0*(1.0-float(guard)/cap))
				boost_time = b.span*2
			"heal": guard += n*unit
			"selfheal": guard += int(b.heal)*strength+muscle
			"recover": guard += ceili((cap-guard)*0.8)
			"restore":
				guard = int(status.get("marked_guard",last_guard))
				status.erase("marked_guard")
			"time_mark":
				status.marked_guard = guard
				msg = p.ui.anchor_set % guard
			"past":
				msg = p.ui.anchor_past % [level("marked_guard"),last_guard]
			"wood": status.wood = n
			"scent","quiet":
				status[key] = n
				weaken = maxf(weaken,n*0.5)
			"predict":
				status.luck -= 1
				status.mark = n
				weaken = n
				msg = p.ui.inspect % [last_guard,blades]
			"preserve":
				status.preserve = n
				msg = p.ui.deflect
			"wolf_soul":
				if int(p.temper.get("wolf",0))<n:
					p.marks.add(path,int(p.marks.cfg.build))
				p.temper.wolf = mini(n,int(p.temper.get("wolf",0))+1)
				msg = p.ui.wolf_tip % p.temper.wolf
			"call_wolves":
				status.wolves = n+int(p.temper.get("wolf",0))
			"forge":
				if int(p.temper.get(row.forge,0))<n:
					p.marks.add(path,int(p.marks.cfg.build))
				p.temper[row.forge] = mini(n,int(p.temper.get(row.forge,0))+1)
				body_guard = p.toughness()
				msg = p.ui.forge_tip % [p.temper[row.forge],n,body_guard]
			"orbit": status.orbit = n
			"disguise":
				status.hide = n
				phase = "idle"
				timer = _rules.recover
			"mortal_host":
				status.mortal = 1
				status.myriad = n
				status.shades = 5
				msg = p.ui.mortal_host
			"palm_print":
				var absorbed: int = level("shades")
				hit += unit*(n+absorbed)
				status.myriad = 0
				status.shades = 0
				msg = p.ui.palm_print % absorbed
			"myriad":
				status.mortal = 0
				status.myriad = n
				status.shades = 1
				hit += unit
				msg = p.ui.myriad
			"gather":
				var forces: int = level("shades")+level("wolves")+level("summon")
				strength = 1+mini(8,forces)
				boost_time = b.span
				status.myriad = 0
				status.shades = 0
				status.summon = 0
				status.wolves = 0
				msg = p.ui.gathered % forces
			"jet":
				v.move(facing,n)
				status.haste = 2
			"odor":
				status.scent = 0
				status.hide = 0
				status.quiet = 0
			"swap":
				var prev: Vector2 = v.pos
				v.pos = rival
				rival = prev
				phase = "idle"
				timer = _rules.recover
			"straw":
				status.straw_cap = n*unit
				status.straw = n*unit
			"chain":
				status.chain = n
				phase = "flinch"
				timer = n
			"extract":
				status.stripped = 1
				energy = 0
				msg = p.ui.extract_done
			"cold_cut":
				if v.pos.distance_to(rival)<=_rules.reach:
					hit += n*unit*2
					status.melee = 1
				else:
					effect = "miss"
					msg = p.ui.aim % row.name
			"pivot":
				v.facing = aim
				status.mark = n
			"vortex":
				if v.pos.distance_to(rival)<=b.storm_radius:
					_shift(aim.orthogonal()*n)
					status.slow = n
			"crystal": status.crystal = n
			"breath":
				if v.pos.distance_to(rival)<=b.storm_radius:
					status.slow = n*(3 if level("crystal")>0 else 1)
			"blizzard":
				armor = 3
				status.crystal = n
				status.regen = n
				if v.pos.distance_to(rival)<=b.storm_radius:
					status.slow = n
					hit += int(b.attack)*2
					dot_power = unit
					dot = n
					pulse = 0.5
			"double_force":
				strength = 2
				boost_time = n*b.span
			"wing_step":
				v.move(facing,n)
				invulnerable = 1
			"wave":
				v.move(facing,n)
				status.haste = 1
			"flatten":
				status.root = 0
				status.wall = 0
				status.slow = 0
				phase = "idle"
				timer = _rules.recover
			"wheel":
				if v.pos.distance_to(rival)<=_rules.reach:
					hit += int(b.attack)*n
					_shift(aim*2*n)
					phase = "flinch"
					timer = b.control
				else:
					status.cracked = 1
					msg = p.ui.wheel_miss
			"ghost":
				if level("cracked")>0:
					p.consume_one(p.book.bone_fuel)
					status.cracked = 0
					msg = p.ui.repaired
				else:
					dot_power = int(b.regen)
					dot = n*0.5
					dot_power = _scaled(dot_power,multiplier)
					pulse = 0.1
			"drill":
				dot_power = unit*2
				dot = n*0.5
				dot_power = _scaled(dot_power,multiplier)
				pulse = 0.1
			"rebuild":
				shield = maxi(shield,cap-guard)
				armor = 2
			"clean":
				hurt = 0
				status.root = 0
				status.doom = 0
			"clearair":
				status.oil = 0
				status.wall = 1
			"mind": p.mind += n*unit
			"refund": _restore_power(v,n*10)
			"refill": _restore_power(v,v.rules.capacity)
			"leech":
				var take: int = mini(enemy_guard,_scaled(n*unit,multiplier))
				guard += take
				hit += n*unit
			"blood": guard = maxi(1,guard-n*8)
			"mark":
				status.mark = n
				v.facing = aim
				weaken = n*0.5
			"stop":
				phase = "flinch"
				timer = n
			"drain","siphon","seal","blackout":
				var taken: int = mini(energy,n*_cost)
				if key=="seal":
					var limit: int = 60 if enemy_rank<=3 else (30 if enemy_rank==4 else 15)
					taken = maxi(0,mini(energy,limit-level("sealed")))
					status.sealed = level("sealed")+taken
				if key=="blackout" and enemy_rank>=6:
					taken = 0
				energy -= taken
				if key=="siphon":
					_restore_power(v,taken)
				if energy<_cost and phase=="charge":
					phase = "idle"
					timer = _rules.recover
			"poison","fire":
				dot_power = int(b.regen)
				dot = n*0.5
				pulse = 0.1
				if key=="fire":
					dot_power += level("oil")*3
					status.oil = 0
				dot_power = _scaled(dot_power,multiplier)
			"push": _shift(aim*n)
			"pull": _shift(-aim*minf(n,rival.distance_to(v.pos)))
			"spin": _shift(aim.orthogonal()*n)
			"dodge": invulnerable = n
			"forward": v.move(facing,n)
			"back": v.move(-aim,n)
			"side": v.move(facing.orthogonal(),n)
			"turn":
				v.move(aim.orthogonal(),n)
				v.facing = v.pos.direction_to(rival)
			"leap": v.move(aim,n)
			"chase": v.move(aim,minf(n,maxf(0,v.pos.distance_to(rival)-1)))
			"ram":
				if v.pos.distance_to(rival)<=_rules.reach:
					hit += int(b.attack)
					phase = "flinch"
					timer = b.control
			"pack":
				strength = 2+level("summon")+level("wolves")
				boost_time = b.span
			"mend":
				if level("wolves")>0:
					status.wolves += n
			"beast": hit += n*unit*strength
			"build":
				var old_gain: int = int(p.physique.get(id,0))
				p.physique[id] = mini(n,old_gain+1)
				muscle += int(p.physique[id])-old_gain
				if p.physique[id]>old_gain:
					if id==v.world.hunt.gu:
						v.exam.trained_day = p.day
					p.marks.add(path,int(p.marks.cfg.build))
			"share":
				var portion: float = minf(v.power,v.rules.brew_cost)
				v.power -= portion
				v.middle += portion*0.5
			"reserve": supply += n*_cost
			"memory": p.mind = maxi(p.mind,mini(int(b.mind),level("record")+n*unit))
			"record":
				status.record = maxi(p.mind,energy)
				msg = p.ui.inspect % [last_guard,blades]
			"replay":
				msg = p.ui.inspect % [last_guard,blades]
				weaken = n
			"soul":
				p.soul = mini(int(p.book.theft.limit),p.soul+int(p.book.theft.raise_soul))
				p.mind = int(b.mind)
				status.prepare = 1
			"wisdom":
				p.years -= 1
				p.mind = int(b.mind)
				status.frugal = 4
			"winefood","rice","life": return p.provision(id)
			"once": p.consume_one(id)
			"leaf":
				p.consume_leaf(v.hours)
				guard += int(b.heal)
			"grow": p.grow_leaf()
			"store": supply += n*5
			"turnluck": status.luck = 1+ceili((cap-guard)/15.0)
			"rewind":
				v.pos = entry
				guard = cap
				enemy_guard = maximum
				phase = "idle"
				timer = _rules.recover
				dot = 0
				status.clear()
				_resonance.clear()
			"exchange":
				var old: int = floori(v.power)
				v.power = minf(v.rules.capacity-v.middle,energy)
				energy = old
			"equal":
				guard = ceili((guard+enemy_guard)*0.5)
				enemy_guard = guard
			"melee","blade","root","thorn","firm","counter","blind","wall","haste","regen","shove","phantom","luck","revive","hide","slow","anchor","oil","summon","frugal","prepare","swallow","link","doom","wolves","howl":
				status[key] = n
			_: push_error("Unknown gu action: "+key)
	if shield>old_shield:
		shield = old_shield+_scaled(shield-old_shield,multiplier)
	if healing and guard>old_guard:
		guard = old_guard+_scaled(guard-old_guard,multiplier)
	guard = mini(cap,guard)
	p.mind = mini(int(b.mind),p.mind)
	if hit>0:
		if _spend("prepare"):
			hit *= 2
		enemy_guard = maxi(0,enemy_guard-_scaled(hit,multiplier)*(2 if refined else 1))
		recoil = _rules.stun
	if enemy_guard==0:
		active = false
		return "win"
	return msg
