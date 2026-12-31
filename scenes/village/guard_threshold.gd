extends "res://scenes/village/lesson_base.gd"
## 第51章 · 闭关惊变
var guard: float = 986

func enter(s: Variant) -> void:
	s.foot = Vector2(296,432)

func goal(_s: Variant) -> Vector2:
	return Vector2(497,428) if phase<2 else Vector2(998,423)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "侍卫进入蓝线时按 E 迎击，之后从东门离开"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase<2:
		guard -= dt*190
		if guard<372:
			guard = 986

func use(s: Variant) -> void:
	if near(s):
		if phase==2:
			s.complete()
		elif guard<810 and guard>520:
			phase += 1
			guard = 986

func paint(s: Variant) -> void:
	floor_tiles(s,Color("63564a"))
	house(s,943,292)
	if phase<2:
		person(s,Vector2(guard,431),"侍卫")
		s.draw_line(Vector2(520,443),Vector2(810,443),Color("73dafa73"),12)
	for i in range(phase):
		s.draw_arc(Vector2(830+i*84,384),45,-1,1,32,Color("98eaff"),7)
	ring(s,goal(s))
	hero(s)
