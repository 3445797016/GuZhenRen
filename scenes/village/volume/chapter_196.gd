extends "res://scenes/village/lesson_base.gd"
## 冰隙 → 石窍崩解 → 光阴长河。失速只重来逆流段。
var vitality: float = 10.0
var flash: float = 0
var extraction := 0.0
const END_OF_DRAIN := 3.2
const DROPS := [Vector2(508,287),Vector2(390,453),Vector2(647,429)]

func enter(s: Variant) -> void:
	s.foot = Vector2(183,539)

func goal(_s: Variant) -> Vector2:
	return [Vector2(559,390),Vector2(892,296),Vector2(623,503),Vector2(318,330),DROPS[2]][phase]

func hint(_s: Variant) -> String:
	if phase==4 and extraction<END_OF_DRAIN:
		if extraction<1.0:
			return "白眉缠身 · 符底抽薪蛊拘出血颅蛊"
		if extraction<2.0:
			return "第二团黄光 · 阴阳转身蛊仍在封中"
		return "第三道黄芒 · 族人正要击碎血幕天华蛊"
	return ["赶到冰隙，按 E 引爆石窍，送意志入蝉","逆流穿过第一道光涡","向左下折返，借第二道光涡续力","向上游冲出长河","白眉已断 · 走近血幕裂痕，按 E 确认出手时机"][phase]

func use(s: Variant) -> void:
	if flash>0 or goal(s).distance_to(s.foot)>55:
		return
	if phase==0:
		phase = 1
		s.foot = Vector2(1090,426)
		s.aim = Vector2.INF
		flash = 0.6
	elif phase==4 and extraction>=END_OF_DRAIN:
		s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	if flash>0:
		flash -= dt
		return
	if phase==4 and extraction<END_OF_DRAIN:
		extraction = minf(END_OF_DRAIN,extraction+dt)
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
			s.aim = Vector2.INF

func paint(s: Variant) -> void:
	if phase==0:
		floor_tiles(s,Color("718fa0"))
		for i in range(17):
			s.draw_line(Vector2(i*80,173),Vector2(680+i*36,575),Color("bbebffbb"),32)
		hero(s)
	elif phase==4:
		floor_tiles(s,Color("61313b"))
		_rewind(s)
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
	if phase!=4 or extraction>=END_OF_DRAIN:
		ring(s,goal(s))
	if flash>0:
		s.draw_rect(Rect2(0,0,1280,720),Color(1,0.96,0.76,flash))


func _rewind(s: Variant) -> void:
	var elder := Vector2(695,380)
	var crane := Vector2(1120,400)
	var split := smoothstep(2.7,END_OF_DRAIN,extraction)
	person(s,elder,"古月一代")
	person(s,crane,"天鹤上人")
	for i in range(4):
		var p := elder-Vector2(0,44+14*i)
		s.draw_line(p-Vector2(25,7),p+Vector2(25,7),Color("242c34"),8,true)
		s.draw_line(p-Vector2(25,8),p+Vector2(25,6),Color("adb8be"),2,true)
	var brow := crane-Vector2(0,106)
	var seal := elder-Vector2(0,111)
	s.draw_rect(Rect2(seal-Vector2(8,6),Vector2(16,36)),s.GOLD)
	if split<1:
		for target: Vector2 in [s.foot-Vector2(0,56),elder-Vector2(0,72)]:
			var strand := PackedVector2Array()
			for j in range(25):
				var t := j/24.0
				strand.append(brow.lerp(target,t*(1-split))+Vector2(0,sin(t*PI)*(47+11*sin(j+s.clock*6))))
			s.draw_polyline(strand,Color("fff4dc"),4,true)
	for i in range(3):
		if extraction<i or (i==2 and split>0):
			continue
		var u := smoothstep(0,0.74,extraction-i)
		var pos := seal.lerp(DROPS[i],u)-Vector2(0,86*sin(u*PI))
		s.draw_circle(pos,32,Color("ffc451aa"))
		s.draw_arc(pos,33,0,TAU,40,s.GOLD,2,true)
		if i==1:
			for side in [-1,1]:
				s.draw_circle(pos+Vector2.from_angle(s.clock*4)*12*side,12,Color.WHITE if side>0 else Color.BLACK)
		else:
			s.draw_circle(pos,16,Color("ecd6b2") if i==0 else Color("d32342"))
			if i==0:
				for side in [-1,1]:
					s.draw_circle(pos+Vector2(7*side,0),4,Color("652129"))
		if u>=1:
			s.caption(pos+Vector2(0,57),["血颅蛊","阴阳转身蛊","血幕天华蛊"][i],17)
	if split>0:
		var center: Vector2 = DROPS[2].lerp(Vector2(555,405),split)
		s.draw_circle(center,414*split,Color("ea243123"))
		s.draw_arc(center,414*split,0,TAU,96,Color("ff655b"),9,true)
