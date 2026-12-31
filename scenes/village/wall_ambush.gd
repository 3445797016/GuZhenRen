extends "res://scenes/village/lesson_base.gd"
## 第46章 · 影壁双刃
var blade: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(194,510)

func goal(_s: Variant) -> Vector2:
	return Vector2(610,359)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["抵近石壁，按 E 显影","趁对方转身按 E 催出月刃","再按 E 追出第二刃"][mini(phase,2)]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if blade>0:
		blade += dt*610
		if blade>=972:
			blade = 0
			phase += 1
			if phase==3:
				s.complete()

func use(s: Variant) -> void:
	if near(s) and blade==0:
		if phase==0:
			phase = 1
		else:
			blade = 610

func paint(s: Variant) -> void:
	floor_tiles(s,Color("2e3137"))
	s.draw_rect(Rect2(481,122,549,176),Color("653745"))
	for i in range(8):
		s.draw_line(Vector2(502+i*67,147),Vector2(559+i*65,278),Color("b9726877"),5)
	person(s,Vector2(976,360),"贾金生")
	if blade>0:
		s.draw_arc(Vector2(blade,288+phase*19),41,-1.4,1.4,24,Color("8ddfff"),8)
	ring(s,goal(s))
	hero(s)
