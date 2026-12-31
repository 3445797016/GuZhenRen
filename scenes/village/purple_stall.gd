extends "res://scenes/village/lesson_base.gd"
## 第40章 · 石摊寻紫


func enter(s: Variant) -> void:
	s.foot = Vector2(143,458)

func goal(_s: Variant) -> Vector2:
	return Vector2(300+127*phase,385 if phase%2==0 else 514)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "沿错列货架挑出六块紫金石 · %d / 6" % phase

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)

func use(s: Variant) -> void:
	if near(s):
		if phase==5:
			s.complete()
		else:
			phase += 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("956d48"))
	house(s,624,233)
	for i in range(6):
		var p := Vector2(300+127*i,385 if i%2==0 else 514)
		s.draw_circle(p,38,Color("513459") if i>=phase else Color("af8c39"))
		s.draw_arc(p,31,0.3,2.7,20,s.GOLD,3)
		s.draw_circle(p+Vector2(0,-80),29,Color("898580"))
	ring(s,goal(s))
	hero(s)
