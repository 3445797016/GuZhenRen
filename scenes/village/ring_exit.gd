extends "res://scenes/village/lesson_base.gd"
## 第48章 · 主动下场
var called: bool = false

func enter(s: Variant) -> void:
	s.foot = Vector2(626,400)

func goal(_s: Variant) -> Vector2:
	return Vector2(335,413)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "不接挑战，从擂圈西侧主动下场，按 E 弃赛"

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)
	if s.foot.distance_to(Vector2(626,400))>246:
		called = true

func use(s: Variant) -> void:
	if called and near(s):
		s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("746454"))
	s.draw_arc(Vector2(626,400),246,0,TAU,96,s.GOLD,4)
	person(s,Vector2(647,295),"拳脚教头")
	for i in range(4):
		s.actor(Vector2(963,292+80*i),Vector2.LEFT,0,Color("93c1bf"),99)
	ring(s,goal(s))
	hero(s)
