extends "res://scenes/village/lesson_base.gd"
## 第44章 · 杯中酒虫
var wine: float = 44

func enter(s: Variant) -> void:
	s.foot = Vector2(258,368)

func goal(_s: Variant) -> Vector2:
	return Vector2(614,420) if phase==0 else Vector2(260,558)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["在蘑菇桌前放出酒虫","退到树后，观察买家的反应"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1:
		wine = maxf(0,wine-dt*20)
		if wine<=0 and near(s):
			s.complete()

func use(s: Variant) -> void:
	if near(s):
		phase = 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("75553d"))
	tree(s,180,474)
	person(s,Vector2(946,326),"贾金生")
	s.draw_circle(Vector2(616,318),70,Color("a44d41"))
	s.draw_circle(Vector2(616,318),wine,Color("fcc152"))
	if phase==1:
		for i in range(6):
			s.draw_circle(Vector2(598+i*7,318+8*sin(s.clock*6+i)),7,Color.WHITE)
	ring(s,goal(s))
	hero(s)
