class_name BattleProjectileNode
extends Node2D
## 对象池投射物节点：绘制月光蛊青白月刃、霜针冰棱与血月猩红月轮及穿透拖尾。

var gu_id: String = "lunar_blade_gu"
var direction: Vector2 = Vector2.RIGHT
var speed: float = 460.0
var damage: int = 22
var max_range: float = 340.0
var traveled: float = 0.0
var pierce_left: int = 1
var area_radius: float = 0.0
var slow_ratio: float = 0.0
var slow_duration: float = 0.0
var lifesteal_ratio: float = 0.0
var bleed_dps: float = 0.0
var knockback: float = 120.0
var hit_ids: Dictionary = {}
var alive: bool = false
var _spin: float = 0.0


func setup(stats: Dictionary, start_pos: Vector2, dir: Vector2) -> void:
	gu_id = str(stats.get("gu_id", "lunar_blade_gu"))
	position = start_pos
	direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	speed = float(stats.get("speed", 460.0))
	damage = int(stats.get("damage", 22))
	max_range = float(stats.get("range", 340.0))
	traveled = 0.0
	pierce_left = int(stats.get("pierce", 0))
	area_radius = float(stats.get("area_radius", 0.0))
	slow_ratio = float(stats.get("slow_ratio", 0.0))
	slow_duration = float(stats.get("slow_duration", 0.0))
	lifesteal_ratio = float(stats.get("lifesteal_ratio", 0.0))
	bleed_dps = float(stats.get("bleed_dps", 0.0))
	knockback = float(stats.get("knockback", 120.0))
	hit_ids.clear()
	rotation = direction.angle()
	_spin = 0.0
	alive = true
	queue_redraw()


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false
	hit_ids.clear()


func step(dt: float) -> bool:
	var move_d: float = speed * dt
	position += direction * move_d
	traveled += move_d
	if gu_id == "crimson_blood_moon":
		_spin += dt * 14.0
		rotation = direction.angle() + _spin
		queue_redraw()
	return traveled >= max_range


func get_hit_radius() -> float:
	if gu_id == "crimson_blood_moon":
		return 18.0
	if gu_id == "frost_needle":
		return 10.0
	return 15.0


func _draw() -> void:
	match gu_id:
		"frost_needle":
			# 霜针冰棱 + 淡蓝拖尾
			draw_line(Vector2(-26, 0), Vector2(4, 0), Color(0.55, 0.90, 1.0, 0.45), 4.0, true)
			var dart: PackedVector2Array = PackedVector2Array([
				Vector2(14, 0),
				Vector2(-4, -5.5),
				Vector2(-10, 0),
				Vector2(-4, 5.5),
			])
			draw_colored_polygon(dart, Color(0.76, 0.96, 1.0, 1.0))
			draw_polyline(PackedVector2Array([Vector2(14, 0), Vector2(-4, -5.5), Vector2(-10, 0), Vector2(-4, 5.5), Vector2(14, 0)]), Color(0.28, 0.68, 0.98, 1.0), 1.6, true)
		"crimson_blood_moon":
			# 血月猩红旋转月轮
			draw_circle(Vector2.ZERO, 16.0, Color(0.72, 0.08, 0.12, 0.30))
			draw_arc(Vector2.ZERO, 14.0, -PI * 0.65, PI * 0.65, 22, Color(0.98, 0.25, 0.24, 1.0), 5.5, true)
			draw_arc(Vector2.ZERO, 14.0, PI * 0.35, PI * 1.15, 18, Color(0.65, 0.05, 0.10, 0.85), 3.0, true)
			draw_arc(Vector2.ZERO, 11.5, -PI * 0.55, PI * 0.55, 18, Color(1.0, 0.72, 0.65, 0.90), 2.0, true)
		_:
			# 月光蛊：青白月刃 + 弧形穿透轨迹
			draw_arc(Vector2(-14, 0), 17.0, -PI * 0.45, PI * 0.45, 20, Color(0.55, 0.94, 0.98, 0.30), 6.0, true)
			draw_arc(Vector2(-6, 0), 16.0, -PI * 0.48, PI * 0.48, 22, Color(0.74, 0.96, 1.0, 0.98), 5.0, true)
			draw_arc(Vector2(-5, 0), 16.5, -PI * 0.38, PI * 0.38, 18, Color(1.0, 1.0, 1.0, 0.98), 2.2, true)
