class_name VillageSpar
extends RefCounted
## 演武场切磋。出招先锁定方向，玩家能以走位避让或在近身时打断。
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
func begin(arena: Dictionary, rules: Dictionary, player: Vector2) -> bool:
	var b: Array = arena.bounds
	var bounds: Rect2 = Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])
	if active or not bounds.has_point(player):
		return false
	_ring = bounds
	_rules = rules.spar
	_range = rules.range
	_cost = int(rules.cast_cost)
	rival = Vector2(arena.opponent[0],arena.opponent[1])
	if rival.distance_to(player)<_rules.reach:
		rival.y = _ring.end.y-_rules.reach
	guard = int(_rules.guard)
	enemy_guard = guard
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
	timer -= dt
	hurt = maxf(0,hurt-dt)
	recoil = maxf(0,recoil-dt)
	if phase=="charge" or phase=="palm":
		if timer>0:
			return ""
		var hit: bool = Geometry2D.get_closest_point_to_segment(player,origin,end).distance_to(player)<=_rules.radius
		if phase=="charge":
			energy -= _cost
			blades += 1
			_side *= -1
		if hit:
			guard = maxi(0,guard-int(_rules.blade if phase=="charge" else _rules.punch))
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
	enemy_guard = maxi(0,enemy_guard-(int(_rules.punch) if melee else damage))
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
