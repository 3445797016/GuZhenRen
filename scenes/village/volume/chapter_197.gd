extends "res://scenes/village/lesson_base.gd"
## 黄光未消先取蛊。说服白凝冰后，双印同时解除。
const DELAY := 3.6
const WINDOW := 2.4
const BAI := Vector2(776,534)
var seal := DELAY
var attempts := 0
var refining := 0.0
var rival: Vector2 = Vector2(695,380)
var grace: float = 0
var throw_time: float = 0
var launch := Vector2.ZERO

func enter(s: Variant) -> void:
	s.foot = Vector2(647,429)

func goal(_s: Variant) -> Vector2:
	return [Vector2(610,342),Vector2(794,402),Vector2(508,287),Vector2(390,453),Vector2(689,510)][phase]

func hint(s: Variant) -> String:
	if phase==4:
		if refining>0:
			return "春秋蝉震慑三蛊 · 灌入真元炼化"
		if seal<=0:
			return "双印已散！按 E 扣住三蛊，放出春秋蝉气息"
		if goal(s).distance_to(s.foot)>57:
			return "带两团封印靠近白凝冰"
		if attempts>0 and seal>2.4:
			return "错过解封 · 重试时等黄光消散再按 E"
		if seal>2.4:
			return "靠近白凝冰 · 告知十绝大限尚有一线生机"
		if seal>1.2:
			return "起死回生并无把握，成败难料"
		return "白凝冰应允冒险 · 等黄光散尽再按 E"
	return ["以献天元宝莲为名，靠近一代按 E 擒住他","向东逼近血罩，按 E 借双猪之力抛出","按 E 托起血颅蛊，保留封印","按 E 拾起阴阳转身蛊，勿破黄光"][phase]

func use(s: Variant) -> void:
	if goal(s).distance_to(s.foot)>57:
		return
	if phase==4:
		if seal<=0 and refining<=0:
			refining = 0.85
			s.aim = Vector2.INF
	elif phase==3 or phase==2:
		phase += 1
	elif phase==1:
		launch = rival
		throw_time = 0.57
		phase = 2
	else:
		phase = 1

func step(s: Variant, shift: Vector2, dt: float) -> void:
	if refining>0:
		refining -= dt
		if refining<=0:
			s.complete()
		return
	move(s,shift)
	if phase==1:
		rival = s.foot+Vector2(70,0)
	elif phase>=2:
		throw_time = maxf(0,throw_time-dt)
		var t := 1.0-throw_time/0.57
		rival = launch.lerp(Vector2(1105,405),t)-Vector2(0,132*sin(PI*t))
		if phase==4 and seal<=1.2:
			var rush := clampf((1.2-seal+grace)/0.78,0,1)
			rival.x -= 107*sin(PI*rush)
		if phase!=4:
			return
		if seal>0:
			if s.foot.distance_to(goal(s))<=57:
				seal = maxf(0,seal-dt)
			return
		grace += dt
		if grace>=WINDOW:
			# Replay just the simultaneous release, without repeating the throw.
			attempts += 1
			grace = 0
			seal = DELAY
			s.foot = goal(s)
			s.aim = Vector2.INF

func paint(s: Variant) -> void:
	floor_tiles(s,Color("592a38"))
	s.draw_circle(Vector2(555,405),414,Color("ea243123"))
	s.draw_arc(Vector2(555,405),414,0,TAU,96,Color("ff655b"),9)
	person(s,rival,"古月一代")
	person(s,BAI,"白凝冰")
	if phase<4 or seal>1.2:
		for i in range(4):
			var point := rival-Vector2(0,39+15*i)
			s.draw_line(point-Vector2(24,8),point+Vector2(24,8),Color("27313b"),7,true)
			s.draw_line(point-Vector2(24,9),point+Vector2(24,7),Color("adbdc2"),2,true)
	if phase==4 and seal<=0.92 and seal>=0.46:
		var hit := Vector2(969,405)
		s.draw_arc(hit,24+9*sin(s.clock*8),1.8,4.5,32,Color("ffaca7"),3,true)
	for i in [2,3]:
		if refining>0:
			break
		var p: Vector2 = Vector2(508,287) if i==2 else Vector2(390,453)
		if phase>i:
			p = s.foot+Vector2(-56 if i==2 else 56,-77)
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
		if phase==4 and seal>0:
			var a := -PI/2
			s.draw_arc(p,46,a,a+TAU*seal/DELAY,56,s.GOLD,5,true)
		elif seal<=0:
			for j in range(7):
				var v := Vector2.from_angle(j*TAU/7+s.clock)
				s.draw_line(p+v*44,p+v*(48+minf(19,grace*6)),Color("ffca8e"),2,true)
	if phase==4 and seal>0 and goal(s).distance_to(s.foot)<=57:
		s.caption(Vector2(640,116),"双印同解  %.1f" % seal)
	if seal<=0 and refining<=0:
		s.caption(Vector2(640,116),"夺蛊  %.1f" % (WINDOW-grace))
	if refining>0:
		var center: Vector2 = s.foot-Vector2(0,68)
		var pulse := 1.0-refining/0.85
		s.draw_arc(center,150-105*pulse,0,TAU,64,Color(s.GOLD,pulse),4,true)
		for j in range(3):
			var p := center+Vector2.from_angle(j*TAU/3+s.clock*2)*(80-33*pulse)
			s.draw_circle(p,13,[Color("bf3548"),Color.WHITE,Color("141322")][j])
			s.draw_arc(p,14,0,TAU,28,s.GOLD,2,true)
	if refining<=0:
		ring(s,goal(s))
	hero(s)
