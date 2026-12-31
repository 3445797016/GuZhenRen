extends "res://scenes/village/lesson_base.gd"
## 第56章 · 第六石证词


func enter(s: Variant) -> void:
	s.foot = Vector2(592,551)

func goal(_s: Variant) -> Vector2:
	return [Vector2(921,411),Vector2(314,370),Vector2(622,296)][phase]

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["向贾富说明酒虫来自赌石","转向西席，请女蛊师确认","回到石案，指出未当众解开的第六块"][phase]

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)

func use(s: Variant) -> void:
	if near(s):
		if phase==2:
			s.complete()
		else:
			phase += 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("593e34"))
	person(s,Vector2(1005,382),"贾富")
	person(s,Vector2(220,366),"女蛊师")
	for i in range(6):
		s.draw_circle(Vector2(461+i*58,201),21,Color("875693") if i==5 else Color("817770"))
	if phase==2:
		s.caption(Vector2(621,161),"第五块之后，他带走了余石。")
	ring(s,goal(s))
	hero(s)
