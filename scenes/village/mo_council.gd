extends "res://scenes/village/lesson_base.gd"
## 第37章 · 漠家闭门
var yan: float = 232

func enter(s: Variant) -> void:
	s.foot = Vector2(345,470)

func goal(_s: Variant) -> Vector2:
	return Vector2(755,414) if phase==0 else Vector2(416,333)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["回忆视角 · 在门槛等漠颜接近，按 E 拦住","随漠颜退回堂内，听漠尘裁决"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==0:
		yan += dt*142
		if yan>932:
			yan = 232
	elif yan>353:
		yan -= dt*210

func use(s: Variant) -> void:
	if phase==0 and near(s) and absf(yan-755)<97:
		phase = 1
	elif phase==1 and yan<=353 and near(s):
		s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("824f3c"))
	house(s,375,222)
	s.draw_line(Vector2(818,235),Vector2(818,596),s.GOLD,4)
	person(s,Vector2(yan,411),"漠颜")
	person(s,Vector2(317,317),"漠尘")
	ring(s,goal(s))
	hero(s)
