extends "res://scenes/village/lesson_base.gd"
## 第33章 · 一门之隔
var calm: float = 0
const MAT = Vector2(364,415)

func enter(s: Variant) -> void:
	s.foot = Vector2(605,342)

func goal(_s: Variant) -> Vector2:
	return MAT

func hint(_s: Variant) -> String:
	return ["回蒲团按 E 入定，别理会门外的挑衅","停步凝神，走出门口会打断修炼","天色渐明，按 E 收功"][phase]

func use(s: Variant) -> void:
	if MAT.distance_to(s.foot)<60:
		if phase==2:
			s.complete()
		else:
			phase = 1

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if s.foot.x>=744:
		calm = 0
		phase = 0
		s.foot.x = 677
	if phase==1 and MAT.distance_to(s.foot)<60 and shift.is_zero_approx():
		calm += dt
		if calm>=4.0:
			phase = 2

func paint(s: Variant) -> void:
	floor_tiles(s,Color("4c4350").lightened(calm*0.06))
	s.draw_rect(Rect2(747,105,533,518),Color("11253c"))
	for y in [112,478]:
		s.draw_rect(Rect2(718,y,34,262),Color("a07148"))
	s.draw_circle(Vector2(1068,157),49,Color("fff3ce"))
	if calm<1.5:
		s.actor(Vector2(1057+calm*170,329),Vector2.RIGHT,calm*170,Color("ed9194"))
	s.actor(Vector2(881,440),Vector2.LEFT,0,Color("c9b492"),158)
	s.caption(Vector2(916,245),"高碗 · 出来！" if int(s.clock*2)%3!=0 else "……")
	s.draw_circle(MAT,70,Color("ad8052"))
	s.draw_arc(MAT,78,0,TAU*calm/4,70,Color("79e7bc"),5)
	hero(s)
