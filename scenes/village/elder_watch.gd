extends "res://scenes/village/lesson_base.gd"
## 家老巡场时越过戒线会被喝退。
var elder := Vector2(904,378)
var stopped: bool = false
func enter(s: Variant) -> void:
	s.foot = Vector2(288,536)
func goal(_s: Variant) -> Vector2:
	return Vector2(860,311)
func hint(_s: Variant) -> String:
	if elder.x<160:
		return "家老已离场，走到木桩旁按 E 接下挑战"
	return "退回线外，等家老离场" if stopped else "留在白线以南，观察家老巡场"
func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	elder.x = maxf(90,elder.x-144*dt)
	if elder.x>=160 and s.foot.y<445:
		s.foot.y = 510
		elder.x = 904
		stopped = true
func use(s: Variant) -> void:
	if elder.x<160 and s.foot.distance_to(goal(s))<60:
		s.complete()
func paint(s: Variant) -> void:
	floor_tiles(s,Color("707664"))
	s.prop(1,Vector2(232,260),327,true)
	for x in range(540,1100,120):
		s.prop(12,Vector2(x,246),132)
	if elder.x>=160:
		s.draw_line(Vector2(85,445),Vector2(1180,445),Color.WHITE,3)
		s.actor(elder,Vector2.LEFT,s.clock*144,Color("f5d189"),145)
		s.caption(elder+Vector2.UP*158,"学堂家老")
	else:
		ring(s,goal(s))
	s.actor(Vector2(948,314),Vector2.LEFT,0,Color("aabad5"))
	hero(s)
