extends "res://scenes/village/lesson_base.gd"
## 抛出一代，等待封印消解，两道封印同时失效。
var seal: float = 1.8
var rival: Vector2 = Vector2(695,380)
var grace: float = 0
var throw_time: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(266,542)

func goal(_s: Variant) -> Vector2:
	return [Vector2(601,395),Vector2(794,402),Vector2(508,287),Vector2(390,453),Vector2(689,510)][phase]

func hint(_s: Variant) -> String:
	return ["绕到一代身后，按 E 近身擒住","向东逼至血罩边缘，按 E 借双猪之力抛出","等黄光散尽，夺取血颅蛊","赶往第二处，抢下阴阳转身蛊","按 E 释放春秋蝉气息，同时压服三蛊"][phase]

func use(s: Variant) -> void:
	if goal(s).distance_to(s.foot)>57:
		return
	if phase==4:
		s.complete()
	elif phase==3:
		phase = 4
	elif phase==2:
		if seal<=0:
			phase = 3
	elif phase==1:
		throw_time = 0.57
		phase = 2
	else:
		phase = 1

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1:
		rival = s.foot+Vector2(70,0)
	elif phase>=2:
		throw_time = maxf(0,throw_time-dt)
		rival = Vector2(1105-400*throw_time,405-132*sin(throw_time*5.5))
		seal -= dt
		if phase<4 and seal<=0:
			grace += dt
			if grace>5.4:
				phase = 2
				grace = 0
				seal = 1.8
				s.foot = Vector2(794,402)
				s.aim = Vector2.INF

func paint(s: Variant) -> void:
	floor_tiles(s,Color("592a38"))
	s.draw_circle(Vector2(555,405),414,Color("ea243123"))
	s.draw_arc(Vector2(555,405),414,0,TAU,96,Color("ff655b"),9)
	person(s,rival,"古月一代")
	for i in [2,3]:
		if phase>i:
			continue
		var p: Vector2 = Vector2(508,287) if i==2 else Vector2(390,453)
		s.draw_circle(p,41,Color("fcd572b8") if seal>0 else Color("942a37"))
		if i==2:
			s.draw_rect(Rect2(p+Vector2(-12,4),Vector2(24,20)),Color("c68c6a"))
			s.draw_circle(p-Vector2(0,4),20,Color("eddccc"))
			for tooth in range(-2,3):
				s.draw_line(p+Vector2(tooth*5,14),p+Vector2(tooth*5,21),Color("802d32"),2)
			for k in [-1,1]:
				s.draw_circle(p+Vector2(k*8,0),5,Color("5b1822"))
		else:
			for k in [-1,1]:
				s.draw_circle(p+Vector2.from_angle(s.clock*4)*16*k,14,Color.WHITE if k>0 else Color.BLACK)
		if phase==2 and seal>0:
			var a := -PI/2
			s.draw_arc(p,46,a,a+TAU*seal/1.8,56,s.GOLD,5,true)
		elif phase>=2:
			for j in range(7):
				var v := Vector2.from_angle(j*TAU/7+s.clock)
				s.draw_line(p+v*44,p+v*(48+minf(19,grace*6)),Color("ffca8e"),2,true)
	if phase==2 and seal>0:
		s.caption(Vector2(640,116),"双印同解  %.1f" % seal)
	if seal<=0 and phase<4:
		s.caption(Vector2(640,116),"夺蛊  %.1f" % (5.4-grace))
	if phase==4:
		var center: Vector2 = s.foot-Vector2(0,68)
		var pulse := fmod(s.clock,0.9)/0.9
		s.draw_arc(center,150-105*pulse,0,TAU,64,Color(s.GOLD,pulse),4,true)
		for j in range(3):
			var p := center+Vector2.from_angle(j*TAU/3+s.clock*2)*(80-33*pulse)
			s.draw_circle(p,13,[Color("bf3548"),Color.WHITE,Color("141322")][j])
			s.draw_arc(p,14,0,TAU,28,s.GOLD,2,true)
	ring(s,goal(s))
	hero(s)
