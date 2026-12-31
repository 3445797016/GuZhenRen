extends "res://scenes/village/lesson_base.gd"
## 第57章 · 竹君子验谎
var pressure: float = 0
var orbit: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(180,472)

func goal(_s: Variant) -> Vector2:
	return Vector2(622,418)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "站在堂心反复按 E 维持春秋蝉威压，直到竹君子绕行一周"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1:
		pressure = maxf(0,pressure-dt)
		if pressure<=0 or not near(s):
			orbit = 0
			phase = 0
		else:
			orbit += 2*dt
			if orbit>=6.29:
				s.complete()

func use(s: Variant) -> void:
	if near(s):
		phase = 1
		pressure = 1.18

func paint(s: Variant) -> void:
	floor_tiles(s,Color("444043"))
	person(s,Vector2(947,360),"贾富")
	var p := Vector2(622,352)+Vector2.from_angle(orbit)*128
	s.draw_line(p,p-Vector2(0,58),Color("8bd878"),15)
	for i in range(4):
		s.draw_line(p-Vector2(10,i*15),p+Vector2(10,-i*15),Color("3c8256"),3)
	s.draw_arc(Vector2(622,352),128,0,orbit,72,Color("8ceec0"),4)
	ring(s,goal(s))
	hero(s)
