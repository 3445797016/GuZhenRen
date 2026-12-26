class_name VillageSpar
extends RefCounted
## 演武场切磋。出招先锁定方向，玩家能以走位避让或在近身时打断。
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
var active: bool = false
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
var patrol: bool = false


func begin(arena: Dictionary, rules: Dictionary, player: Vector2) -> bool:
	var b: Array = arena.bounds
	var bounds: Rect2 = Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])
	if active or not bounds.has_point(player):
		return false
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
	flash = maxf(0,flash-dt)
	invulnerable = maxf(0,invulnerable-dt)
	weaken = maxf(0,weaken-dt)
	boost_time = maxf(0,boost_time-dt)
	if boost_time<=0:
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
		if hit and invulnerable<=0:
			var impact: int = int(_rules.blade if phase=="charge" else _rules.punch)
			if armor>0 or weaken>0:
				impact = ceili(impact*0.5)
				armor = maxi(0,armor-1)
			var blocked: int = mini(shield,impact)
			shield -= blocked
			last_guard = guard
			guard = maxi(0,guard-impact+blocked)
			hurt = _rules.stun
		phase = "idle"
		timer = _rules.recover
		if guard==0:
			active = false
			return "lose"
		return ""
	if phase=="flinch" and timer>0:
		return ""
	phase = "idle"
	var dist: float = rival.distance_to(player)
	var melee: bool = dist<=_rules.reach
	if timer<=0 and (melee or (energy>=_cost and dist<=_range)):
		origin = rival
		var direction: Vector2 = rival.direction_to(player)
		if direction.is_zero_approx():
			direction = Vector2.DOWN
		end = rival+direction*(_rules.reach if melee else _range)
		phase = "palm" if melee else "charge"
		timer = _rules.jab if melee else _rules.windup
	elif not melee:
		var stop: float = _rules.reach*0.8 if energy<_cost else _rules.approach
		rival = rival.move_toward(player,minf(dt*_rules.pace,maxf(0,dist-stop)))
		if energy>=_cost and timer>0:
			var shift: Vector2 = rival.direction_to(player).orthogonal()*_side*dt*_rules.strafe
			if _ring.has_point(rival+shift):
				rival += shift
			else:
				_side *= -1
	return ""


## 沿出手方向发出直线月刃。只有中心投影在射程内且碰到身位才命中。
func fire(player: Vector2, direction: Vector2, refined: bool) -> String:
	if not active:
		return ""
	if direction.is_zero_approx():
		return "wide"
	var axis: Vector2 = direction.normalized()
	var delta: Vector2 = rival-player
	if delta.dot(axis)<0 or absf(delta.cross(axis))>_rules.radius:
		return "wide"
	return strike(player,false,refined)


## 月刃和拳脚共用一次受击结算。架势耗尽即停止切磋。
func strike(player: Vector2, melee: bool, refined: bool = false) -> String:
	if not active:
		return ""
	var dist: float = rival.distance_to(player)
	if dist>(_rules.reach if melee else _range):
		return "out" if melee else "wide"
	var damage: int = int(_rules.strong if refined else _rules.blade)
	enemy_guard = maxi(0,enemy_guard-(int(_rules.punch)*strength if melee else damage))
	recoil = _rules.stun
	if melee:
		phase = "flinch"
		timer = _rules.break_time
		var pushed: Vector2 = rival + player.direction_to(rival)*_rules.radius
		rival = pushed.clamp(_ring.position,_ring.end-Vector2.ONE*0.01)
	if enemy_guard==0:
		active = false
		return "win"
	return ""


## 按本次演武的境界建立对手架势上限。
func scale_trial(p: GuPractice) -> void:
	maximum = int(_rules.guard+(p.rank-1)*p.b.rank_guard)
	enemy_guard = maximum
	energy += (p.rank-1)*_cost


## 检查阵容、心神与真元。攻防与其他切磋动作使用同一条时间线。
func invoke(v: VillageWalk, slot: int) -> String:
	var p: GuPractice = v.practice
	var ui: Dictionary = p.ui
	var b: Dictionary = p.b
	effect = ""
	if not active or slot<0 or slot>p.slots.size():
		return ui.nobattle
	var killer: bool = slot==p.slots.size()
	var row: Dictionary
	var tier: int = 0
	if killer:
		if p.move<0:
			return ui.noitem
		row = p.book.moves[p.move]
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
	if not p.can_provision(row):
		return ui.missing
	if row.get("single_leaf",false) and v.hours<p.leaf_until:
		return ui.leaf_wait
	var kind: String = row.effect
	var cost: int = int(b.move_cost if killer else b.gu_cost)
	var refined: bool = false
	if kind=="wine":
		if tier!=p.rank or p.stage==p.book.stages.size()-1:
			return ui.wrong
		if v.power<v.rules.brew_cost:
			return ui.power
		v.power -= v.rules.brew_cost
		v.middle += v.rules.brew_yield
	elif tier>=b.immortal:
		var need: int = 2 if killer else 1
		if p.beads<need:
			return ui.immortal
		p.beads -= need
	elif v.middle>=cost:
		v.middle -= cost
		refined = true
	elif v.power>=cost:
		v.power -= cost
	else:
		return ui.power
	if killer:
		p.mind -= int(b.mind_cost)
	effect = kind
	flash = 0.48
	var delta: Vector2 = rival-v.pos
	var force: int = int(b.attack+tier*b.rank_force+p.stage)
	var damage: int = 0
	var slash: bool = kind in ["moon","moonpower","far","arc","bleed","burst","burn","frost","drain"]
	if slash:
		var reach: float = b.reach*(2 if kind=="far" else 1)
		var missed: bool = delta.dot(v.facing)<0 or absf(delta.cross(v.facing))>_rules.radius
		if delta.length()>reach or (kind!="arc" and missed):
			effect = "miss"
			return ui.aim % row.name
		damage = force
	if row.get("travel","") in ["life","wine_food","rice"]:
		return p.provision(p.slots[slot])
	if row.get("seal",false):
		energy = 0
		return ui.cast % row.name
	if row.get("single_leaf",false):
		p.consume_leaf(v.hours)
	if row.get("travel","")=="leaf":
		p.grow_leaf()
		return ui.cast % row.name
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
		"armor":
			armor = 3
		"ward","supply","fortune":
			shield += int(b.shield+tier*b.rank_force)
			if kind=="supply":
				p.mind = mini(int(b.mind),p.mind+int(b.drain))
			if kind=="fortune":
				invulnerable = b.control
		"strength","inspire","giant":
			strength = 3 if kind=="giant" else 2
			if row.get("bitter",false):
				strength = 1+ceili(3.0*(1.0-float(guard)/_rules.guard))
			boost_time = b.span*2
			if kind!="strength":
				p.mind = mini(int(b.mind),p.mind*strength)
		"heal","clean","rewind":
			guard = mini(int(_rules.guard),guard+int(b.heal)*(strength if row.get("self_help",false) else 1))
			if kind=="rewind":
				guard = maxi(guard,last_guard)
			if kind=="clean":
				hurt = 0
				invulnerable = b.control
		"dash":
			if row.get("travel","")=="side":
				v.move(v.facing.orthogonal(),4)
			elif row.get("travel","")=="rush":
				v.move(v.facing,5)
			else:
				v.move(delta.normalized(),clampf(delta.length()-1,0,4))
			if v.pos.distance_to(rival)<=_rules.reach:
				damage = force
				phase = "flinch"
				timer = b.control
		"flight","hide":
			invulnerable = b.span
			if kind=="flight":
				v.move(v.facing,1.5)
		"stun","bind","frost":
			phase = "flinch"
			timer = b.control*(2 if kind=="bind" else 1)
		"bleed","burn","summon","storm":
			dot_power = ceili(force/4.0)
			dot = b.span
			pulse = 0.5
			if kind=="storm":
				shield += int(b.shield)
				if delta.length()<=b.storm_radius:
					damage = force*2
				else:
					dot = 0
		"energy":
			v.power = minf(v.rules.capacity-v.middle,v.power+b.drain*2)
		"focus":
			p.mind = int(b.mind)
		"sense":
			weaken = b.span*2
			energy = maxi(0,energy-_cost)
		"drain":
			guard = mini(int(_rules.guard),guard+int(b.drain))
		"balance":
			var mean: int = ceili((guard+enemy_guard)*0.5)
			guard = mini(int(_rules.guard),mean)
			enemy_guard = mean
	if damage>0:
		enemy_guard = maxi(0,enemy_guard-damage*(2 if refined else 1))
		recoil = _rules.stun
	if enemy_guard==0:
		active = false
		return "win"
	return ui.cast % row.name
