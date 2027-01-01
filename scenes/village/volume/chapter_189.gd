extends "res://scenes/village/wolf_spider.gd"
## 惊变。地上围攻与地下失控交替，破土留到下一章。
const LOW := Vector2(218,529)
const HIGH := Vector2(1028,256)
const BAI_POS := Vector2(813,372)
const FANG := Vector2(274,419)
var beats := [["钻",LOW],["升",HIGH]]
var drift := 0.0

func enter(s: Variant) -> void:
	s.foot = LOW

func goal(s: Variant) -> Vector2:
	return HIGH if phase==1 else s.foot

func hint(_s: Variant) -> String:
	match phase:
		0:
			if elapsed<1.48: return "残阳下，古月与熊家围住白凝冰 · 熊骄嫚吹哨"
			return "两百余头黑熊随百兽王出林 · 按 E 切回地下"
		1: return "血狂蛊复发 · 逆着狼蛛偏移向右上钻行，到达浅层按 E"
		2:
			if elapsed<1.1: return "冰霜吞没熊群 · 熊骄嫚死于刀下"
			if elapsed<2.55: return "冰锥贯穿熊林，赤城被冻封 · 方正身后只剩不到三十人"
			return "白凝冰逼近方正 · 按 E 观察跃斩"
		_:
			if elapsed<1.55: return "白家族长拦下古月博 · 白凝冰身具北冥冰魄体"
			return "急报：山寨地震，竹楼倒塌，地面渗血 · 按 E 继续"

func use(s: Variant) -> void:
	if elapsed<[2.4,2.0,3.1,2.8][phase]:
		return
	if phase==1 and s.foot.distance_to(HIGH)>56:
		return
	if phase==3:
		s.complete()
	else:
		advance()
		s.aim = Vector2.INF

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase==1:
		var wobble := 42*sin(elapsed*4.2)*smoothstep(0,1,elapsed)
		move(s,shift+Vector2(0,wobble-drift))
		drift = wobble

func paint(s: Variant) -> void:
	if phase==1:
		surface(s,Color("453041"),"洞")
		_spider(s,s.foot+Vector2(0,37))
		hero(s)
		s.draw_arc(s.foot,69,0,TAU,48,Color(BLOOD,absf(drift)/42),5,true)
		ring(s,HIGH)
		return
	surface(s,Color("a96756"),"雪")
	s.draw_rect(Rect2(0,0,1280,630),Color("db64292e"))
	s.draw_circle(Vector2(614,135),46,Color("ffad73"))
	for i in range(12):
		var p := FANG+Vector2(-91+i%4*46,50+floori(i/4.0)*38)
		s.actor(p,Vector2.RIGHT,0,Color("a3a1ab"),80)
	s.actor(FANG,Vector2.RIGHT,0,ICE,110)
	s.caption(FANG-Vector2(0,128),"方正",18)
	var t := elapsed if phase==2 else (3.2 if phase==3 else 0.0)
	if phase==0 or t<0.91:
		_bears(s,elapsed if phase==0 else 2.4,t)
	if phase>=2:
		s.draw_circle(BAI_POS,360*smoothstep(0,2,t),Color("abedff44"))
	_allies(s,t)
	var leap := smoothstep(0,1.42,elapsed) if phase==3 else 0.0
	var bai := BAI_POS-Vector2(222*smoothstep(1.6,3.1,t),0)
	bai += Vector2(102*leap,-133*sin(PI*leap)-10*leap)
	s.actor(bai,Vector2.LEFT,86*t,ICE,128)
	s.caption(bai-Vector2(0,145),"白凝冰",18)
	var hand := bai-Vector2(24,72)
	var tip := hand+Vector2.from_angle(-2.3-1.1*leap)*(52+188*leap)
	s.draw_colored_polygon(PackedVector2Array([hand,hand+Vector2(0,11+27*leap),tip]),ICE)
	s.draw_line(hand,tip,Color.WHITE,3,true)
	if phase==3:
		var stop := smoothstep(0,0.8,elapsed)
		person(s,Vector2(1110-86*stop,479),"古月博")
		person(s,Vector2(895,456),"白家族长")
		if elapsed>1.5:
			s.actor(Vector2(1230-156*smoothstep(1.5,2.4,elapsed),566),Vector2.LEFT,elapsed*99,Color("dcb79b"),104)

func _bears(s: Variant, time: float, t: float) -> void:
	for i in range(22):
		var u := smoothstep(0.42+i*0.035,2.38,time)
		var p := Vector2(43+u*643-i%6*77,421+floori(i/6.0)*43+6*sin(time*18+i))
		var r := (34 if i==0 else 21)*(1-smoothstep(0.12,0.91,t))
		var fur := Color("302732")
		s.draw_circle(p,r,fur)
		s.draw_circle(p+Vector2(r,-r*0.4),r*0.68,fur)
		for side in [-1,1]:
			s.draw_circle(p+Vector2(r+side*r*0.48,-r),r*0.22,fur)
			var paw := p+Vector2(side*r*0.5,r*0.4)
			s.draw_line(paw,paw+Vector2(6*sin(i+time*19*side),r),fur,r*0.37)
		s.draw_circle(p+Vector2(r*1.44,-r*0.26),r*0.24,Color("a78063"))

func _allies(s: Variant, t: float) -> void:
	var xiong := Vector2(585,353)
	var lin := Vector2(453,363)
	var chi := Vector2(506,537)
	if t<0.9:
		person(s,xiong,"熊骄嫚")
		if t>0:
			s.draw_arc(xiong,100,-1.8,0.3,32,ICE,8,true)
	if t<1.72:
		person(s,lin,"熊林")
		if t>0.84:
			for i in range(4):
				var p := (BAI_POS-Vector2(0,78)).lerp(lin-Vector2(0,37+i*18),smoothstep(0.84,1.5,t))
				s.draw_line(p,p+Vector2(51,-8),ICE,7,true)
	s.actor(chi,Vector2.LEFT,21,Color.WHITE,112)
	var frost := smoothstep(1.2,1.95,t)
	if frost>0:
		s.draw_rect(Rect2(chi.x-43,chi.y-144*frost,86,144*frost),Color("a5eeffc0"))
		s.caption(chi+Vector2(0,25),"赤城",17)
