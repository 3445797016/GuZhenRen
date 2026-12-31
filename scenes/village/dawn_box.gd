extends "res://scenes/village/lesson_base.gd"
## 第36章 · 晨送木盒
var box := Vector2(190,527)

func enter(s: Variant) -> void:
	s.foot = Vector2(190,527)

func goal(_s: Variant) -> Vector2:
	return Vector2(893,327) if phase==0 else Vector2(260,536)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["持盒走向漠府，按 E 放下","不要等人应门，沿原路退回竹影下"][phase]

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)
	if phase==0:
		box = s.foot+Vector2(32,-49)
	elif s.foot.x<305 and s.foot.y>468:
		s.complete()

func use(s: Variant) -> void:
	if near(s) and phase==0:
		phase = 1
		box = Vector2(912,316)

func paint(s: Variant) -> void:
	floor_tiles(s,Color("69544b"))
	house(s,909,303)
	tree(s,275,401)
	s.draw_rect(Rect2(box.x-31,box.y-22,62,36),Color("81391f"))
	s.draw_line(box-Vector2(31,9),box+Vector2(31,-9),s.GOLD,3)
	ring(s,goal(s))
	hero(s)
