extends "res://scenes/village/lesson_base.gd"
## 冰隙 → 石窍崩解 → 光阴长河。失速只重来逆流段。
var vitality: float = 10.0
var flash: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(183,539)

func goal(_s: Variant) -> Vector2:
	return [Vector2(559,390),Vector2(892,296),Vector2(623,503),Vector2(318,330),Vector2(647,429)][phase]

func hint(_s: Variant) -> String:
	return ["赶到冰隙，按 E 引爆石窍，送意志入蝉","逆流穿过第一道光涡","向左下折返，借第二道光涡续力","向上游冲出长河","回到血罩落下前，按 E 记住封印位置"][phase]

func use(s: Variant) -> void:
	if flash>0 or goal(s).distance_to(s.foot)>55:
		return
	if phase==0:
		phase = 1
		s.foot = Vector2(1090,426)
		s.aim = Vector2.INF
		flash = 0.6
	elif phase==4:
		s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	if flash>0:
		flash -= dt
		return
	if phase==0 or phase==4:
		move(s,shift)
		return
	vitality -= dt
	move(s,shift+Vector2(66*dt,0))
	if vitality<=0:
		s.foot = Vector2(1090,426)
		phase = 1
		vitality = 10
		s.aim = Vector2.INF
	elif goal(s).distance_to(s.foot)<50:
		phase += 1
		vitality += 0.9
		if phase==4:
			flash = 0.52
			s.foot = Vector2(282,496)

func paint(s: Variant) -> void:
	if phase==0:
		floor_tiles(s,Color("718fa0"))
		for i in range(17):
			s.draw_line(Vector2(i*80,173),Vector2(680+i*36,575),Color("bbebffbb"),32)
		hero(s)
	elif phase==4:
		floor_tiles(s,Color("61313b"))
		person(s,Vector2(905,361),"古月一代")
		for x in [582,741]:
			s.draw_circle(Vector2(x,268),37,Color("ffdc78"))
		hero(s)
	else:
		s.draw_rect(Rect2(0,0,1280,720),Color("102535"))
		for strand in range(16):
			var ribbon := PackedVector2Array()
			for x in range(-20,1321,16):
				var y: float = 154+strand*29+34*sin(x*0.006+s.clock+strand*0.24)+11*cos(x*0.015-s.clock)
				ribbon.append(Vector2(x,y))
			s.draw_polyline(ribbon,Color("80d8ff12"),9,true)
			s.draw_polyline(ribbon,Color("ffe6b440") if strand%4==0 else Color("99e6ff35"),1.5,true)
		for i in range(165):
			var p := Vector2(fmod(i*139+s.clock*280,1440)-160,164+i*73%431)
			s.draw_line(p,p+Vector2(98,7*sin(i)),Color("adf5ff55"),2)
		var vortex := goal(s)
		for i in range(7):
			var angle: float = s.clock*2+i*TAU/7
			for j in range(12):
				var radius: float = 24+j*6
				var start: float = angle+j*0.13
				s.draw_arc(vortex,radius,start,start+0.16,5,Color(0.45,0.94,1,0.75-j*0.05),4)
		var body: Vector2 = s.foot
		for k in [-1,1]:
			var a: float = k*(0.74+0.24*sin(s.clock*31))
			var wing := PackedVector2Array([body,body+Vector2(29,-k*8).rotated(a),body+Vector2(64,0).rotated(a),body+Vector2(44,k*13).rotated(a),body])
			s.draw_colored_polygon(wing,Color("ffefc888"))
			s.draw_polyline(wing,s.GOLD,2)
			s.draw_line(body,wing[2],s.GOLD,1)
		for i in range(7):
			s.draw_circle(body+Vector2(i*6-13,0),11-i,Color("68462b"))
			s.draw_arc(body+Vector2(i*6-13,0),11-i,-1.4,1.4,12,s.GOLD,2)
		s.draw_circle(body-Vector2(16,0),9,Color("dfb25d"))
		s.caption(Vector2(640,129),"蝉力  %.1f" % vitality)
	ring(s,goal(s))
	if flash>0:
		s.draw_rect(Rect2(0,0,1280,720),Color(1,0.96,0.76,flash))
