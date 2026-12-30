extends RefCounted
## 一根倒柱的一次追击。石猴在起跳前锁定落点，警戒圈外仍会追一段距离。
var home: Vector2
var position: Vector2
var origin: Vector2
var target: Vector2
var phase: String = "warn"
var remaining: float
var dodges: int
var group: bool
var cfg: Dictionary
var height: float = 0.0
var flank: Vector2 = Vector2.RIGHT


func _init(center: Vector2, player: Vector2, rules: Dictionary, alarm: bool, can_walk: Callable) -> void:
	home = center
	cfg = rules
	group = alarm
	dodges = int(cfg.dodges)
	var dir: Vector2 = center.direction_to(player)
	position = center+dir*(cfg.column_radius*sqrt(2.0)+cfg.step)
	_lock(player,can_walk)


func _lock(player: Vector2, can_walk: Callable) -> void:
	phase = "warn"
	remaining = cfg.warn
	origin = position
	target = origin
	var direction: Vector2 = origin.direction_to(player)
	if not direction.is_zero_approx():
		flank = direction.orthogonal()
	var span: float = origin.distance_to(player)
	for i: int in range(1,ceili(span/cfg.step)+1):
		var step: Vector2 = origin+direction*minf(i*cfg.step,span)
		if not can_walk.call(step):
			break
		target = step


## 侧翼与首猴分占三个落点，地面预警与命中判定共用。
func offsets() -> Array[Vector2]:
	var result: Array[Vector2] = [Vector2.ZERO]
	if group:
		var side: Vector2 = flank*cfg.spread
		result.append(side)
		result.append(-side)
	return result


## 跃起时能扭身避过前两道月刃，落地收势则无法闪避。
func evade() -> bool:
	if phase=="open" or dodges<=0:
		return false
	dodges -= 1
	return true


## 一轮飞扑只在落地时判定一次，即使多个落点重叠也只会伤一次。
func advance(dt: float, player: Vector2, can_walk: Callable) -> bool:
	var contact: bool = false
	while dt>0.0:
		var elapsed: float = minf(remaining,dt)
		remaining -= elapsed
		dt -= elapsed
		if phase=="leap":
			var t: float = 1.0-remaining/cfg.leap
			position = origin.lerp(target,t)
			height = 4.0*t*(1.0-t)
		if remaining>0:
			break
		match phase:
			"warn":
				phase = "leap"
				remaining = cfg.leap
			"leap":
				phase = "open"
				remaining = cfg.open
				position = target
				for offset: Vector2 in offsets():
					if player.distance_to(position+offset)<=cfg.sweep:
						contact = true
			"open":
				_lock(player,can_walk)
	return contact
