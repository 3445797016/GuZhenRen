extends "res://scenes/village/lesson_base.gd"
## 第29章 · 酒雾凝元
var mist: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(202,524)

func goal(_s: Variant) -> Vector2:
	return [Vector2(409,346),Vector2(682,415),Vector2(921,415)][mini(phase,2)]

func hint(_s: Variant) -> String:
	if phase==3:
		return "酒雾散尽，真元凝成半成"
	return ["把青竹酒放到床下","在元海中央按 E 让酒虫吐雾","赶在雾散前走到右岸，按 E 引一成青铜真元入雾"][phase]

func use(s: Variant) -> void:
	if phase==3 or goal(s).distance_to(s.foot)>58:
		return
	if phase==2:
		phase = 3
		mist = 1.6
	elif phase==1:
		phase = 2
		mist = 3.8
	else:
		phase = 1

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	mist -= dt
	if phase==2 and mist<=0:
		phase = 1
	elif phase==3 and mist<=0:
		s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("875f42"))
	s.prop(1,Vector2(349,297),363,true)
	for x in [346,389,432]:
		s.draw_circle(Vector2(x,321),19,Color("703521"))
		s.draw_rect(Rect2(x-12,295,24,9),Color("d5ac68"))
	if phase>0:
		for i in range(19):
			s.draw_circle(Vector2(770,416),305-i*10,Color("116b6730"))
		for i in range(6):
			s.draw_circle(Vector2(661+i*9,383+5*sin(i+s.clock)),9,Color("ffefd3"))
		for i in range(30):
			var a: float = i*2.4+s.clock
			if phase==2:
				s.draw_circle(Vector2(682,404)+Vector2.from_angle(a)*i*4,22,Color("edf9dc23"))
		s.caption(Vector2(790,260),"半成 · 苍绿中阶" if phase==3 else "一成 · 翠绿初阶")
		s.draw_rect(Rect2(695,276,95 if phase==3 else 190,14),Color("48b292") if phase==3 else Color("92ecc1"))
	if phase<3:
		ring(s,goal(s))
	hero(s)
