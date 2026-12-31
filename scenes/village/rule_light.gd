extends "res://scenes/village/lesson_base.gd"
## 第38章 · 暗中辨规矩


func enter(s: Variant) -> void:
	s.foot = Vector2(603,537)

func goal(_s: Variant) -> Vector2:
	return [Vector2(281,382),Vector2(955,382),Vector2(603,277)][phase]

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["黑暗中寻找圆规","再辨方矩","走向二蛊之间的光"][phase]

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)
	if phase==2 and near(s):
		s.complete()

func use(s: Variant) -> void:
	if phase<2 and near(s):
		phase += 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("242236"))
	s.draw_circle(Vector2(281,382),71,Color("cbcd8c"),false,4)
	s.draw_rect(Rect2(888,315,134,134),s.GOLD,false,4)
	if phase==2:
		for r in range(175,15,-12):
			s.draw_circle(Vector2(603,277),r,Color("ffe6ad14"))
	ring(s,goal(s))
	hero(s)
