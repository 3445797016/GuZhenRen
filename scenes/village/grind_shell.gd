extends "res://scenes/village/lesson_base.gd"
## 第41章 · 月光磨石
var shell: float = 97

func enter(s: Variant) -> void:
	s.foot = Vector2(245,426)

func goal(_s: Variant) -> Vector2:
	return Vector2(540,436)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "站在石案左侧按 E 催动月光，待黄泥露出再按 E 收手"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if near(s) and phase==1:
		shell = maxf(30,shell-dt*24)

func use(s: Variant) -> void:
	if near(s):
		if shell<=30:
			s.complete()
		else:
			phase = 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("674947"))
	person(s,Vector2(924,351),"解石师")
	s.draw_circle(Vector2(703,370),shell,Color("744f74"))
	s.draw_circle(Vector2(703,370),30,Color("e1aa4f"))
	if phase==1:
		s.draw_arc(Vector2(703,370),shell+6,s.clock*4,s.clock*4+3,36,Color("7fd8ff"),7)
	ring(s,goal(s))
	hero(s)
