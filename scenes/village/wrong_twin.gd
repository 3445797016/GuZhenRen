extends "res://scenes/village/lesson_base.gd"
## 第32章 · 双生疑云
var escort := Vector2(155,516)
const DOOR = Vector2(1052,293)

func enter(s: Variant) -> void:
	s.foot = Vector2(323,501)

func goal(s: Variant) -> Vector2:
	if escort.distance_to(s.foot)>220:
		return escort
	if s.foot.x<756:
		return Vector2(793,497)
	return DOOR

func hint(s: Variant) -> String:
	if s.foot.distance_to(escort)>240:
		return "漠颜跟丢了，回头接应"
	return "漠颜误认你是方正 · 沿南巷向东绕过院墙，在宿舍门口按 E 表明身份"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if s.foot.x<743:
		s.foot.y = maxf(445,s.foot.y)
	var gap: float = escort.distance_to(s.foot)
	if gap>88 and gap<=240:
		var waypoint: Vector2 = s.foot
		if (escort.x<743 and s.foot.y<445) or (s.foot.x<743 and escort.y<445):
			waypoint = Vector2(755,457)
		escort = escort.move_toward(waypoint,310*dt)

func use(s: Variant) -> void:
	if DOOR.distance_to(s.foot)<65 and DOOR.distance_to(escort)<166:
		s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("666b62"))
	s.prop(0,Vector2(1034,262),384,true)
	for x in [185,505]:
		s.prop(1,Vector2(x,423),392,true)
	s.actor(escort,escort.direction_to(s.foot),escort.x+escort.y,Color("f88f9d"),131)
	s.caption(escort+Vector2.UP*144,"漠颜")
	ring(s,DOOR)
	hero(s)
