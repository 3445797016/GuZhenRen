extends RefCounted
## 兽径上的一次遭遇。受伤进度由主线保存，退出猎场或读档后重新给出完整预警。
var phase: String = ""
var position: Vector2
var origin: Vector2
var target: Vector2
var remaining: float = 0.0
var _caught: bool = false


func _lock(player: Vector2, cfg: Dictionary, center: Vector2, can_walk: Callable) -> void:
	phase = "warn"
	remaining = cfg.warn
	origin = position
	var direction: Vector2 = origin.direction_to(player)
	if direction.is_zero_approx():
		direction = origin.direction_to(center)
		if direction.is_zero_approx():
			direction = Vector2.LEFT
	target = origin
	var length: float = origin.distance_to(player)+cfg.past
	for i: int in range(1,ceili(length/cfg.step)+1):
		var next: Vector2 = origin+direction*minf(length,i*cfg.step)
		if next.distance_to(center)>cfg.leash or not can_walk.call(next):
			break
		target = next
	_caught = false


## 逐段扫过冲锋路径，判定与地面警示使用同一条轴线。转向只发生在下一次蓄势。
func advance(dt: float, player: Vector2, cfg: Dictionary, center: Vector2, start: Vector2, can_walk: Callable) -> void:
	if phase=="":
		position = start
		_lock(player,cfg,center,can_walk)
	while dt>0.0:
		var elapsed: float = minf(dt,remaining)
		dt -= elapsed
		remaining -= elapsed
		if phase=="rush":
			var prior: Vector2 = position
			position = origin.lerp(target,1.0-remaining/cfg.rush)
			var closest: Vector2 = position if prior.is_equal_approx(position) else Geometry2D.get_closest_point_to_segment(player,prior,position)
			_caught = _caught or player.distance_to(closest)<=cfg.radius
		if remaining>0:
			break
		match phase:
			"warn":
				phase = "rush"
				remaining = cfg.rush
			"rush":
				phase = "hit" if _caught else "open"
				remaining = cfg[phase]
			_:
				_lock(player,cfg,center,can_walk)
