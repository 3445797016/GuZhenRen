extends "res://scenes/village/lesson_base.gd"
## 第42章 · 活蛊出石
var toad := Vector2(229,369)
var leap: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(432,543)

func goal(_s: Variant) -> Vector2:
	return toad if phase==0 else Vector2(947,346)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["追上跃动的蟾蛊，按 E 接住","走到贾金生面前，以五百元石成交"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==0:
		leap += dt
		toad.x += dt*98
		if toad.x>981:
			toad.x = 229

func use(s: Variant) -> void:
	if near(s):
		if phase==0:
			phase = 1
		else:
			s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("806446"))
	person(s,Vector2(1042,339),"贾金生")
	if phase==0:
		s.draw_circle(toad-Vector2(0,absf(sin(leap*5))*64),26,Color("bf9c48"))
	else:
		for i in range(5):
			s.draw_circle(Vector2(712+i*46,452),19,Color("c8d8be"))
	ring(s,goal(s))
	hero(s)
