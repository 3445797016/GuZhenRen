extends "res://scenes/village/blood_veil.gd"
## 第一条时间线，方源没有夺蛊。血幕由听命的族人击碎蛊虫而触发。
const DROP := Vector2(647,429)
const WATCH := Vector2(843,453)
const CLAN := [Vector2(764,379),Vector2(574,486),Vector2(458,298)]
const RELEASE := 2.6
var withdrawn := false
var harvest := 0.0

func enter(s: Variant) -> void:
	s.foot = Vector2(282,496)

func goal(s: Variant) -> Vector2:
	return [s.foot,WATCH,Vector2(614,419),REST,REST][phase]

func hint(_s: Variant) -> String:
	if phase==1 and elapsed<1.65:
		return "天鹤上人驱鹤试探 · 血幕隔绝内外"
	if phase==2 and elapsed<2.2:
		return "族人献上元石 · 镇魔铁索正在化血"
	if phase==3 and withdrawn:
		return "一代收回血颅蛊 · 古月血脉汇入晶颅"
	match phase:
		0: return "符底抽薪 · 白眉缠身，观察第三道黄光" if elapsed<1.5 else "族人击碎血幕天华蛊 · 白眉将断"
		1: return "靠近东侧血幕，按 E 查探飞鹤为何受阻"
		2: return "鹤群退去 · 前往元石堆，按 E 察看铁索"
		3: return "铁索化血，先祖反噬 · 退到西南人群外"
		_: return "血颅蛊只吸取古月血脉 · 按 E 看清血泉归属"

func use(s: Variant) -> void:
	if s.foot.distance_to(goal(s))>53:
		return
	if phase==1 and elapsed>=1.65:
		advance()
	elif phase==2 and elapsed>=2.2:
		advance()
	elif phase==4:
		s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase==0:
		if elapsed>=RELEASE:
			advance()
			s.aim = Vector2.INF
		return
	inside(s,shift)
	if phase==3:
		if s.foot.distance_to(REST)<50:
			withdrawn = true
		if withdrawn:
			harvest += dt
			if harvest>=3.7:
				advance()

func paint(s: Variant) -> void:
	yard(s)
	var rise := smoothstep(1.65,RELEASE,elapsed) if phase==0 else 1.0
	var free := smoothstep(1.1,2.2,elapsed) if phase==2 else (1.0 if phase>=3 else 0.0)
	var boss := ANCESTOR
	if phase==3 and withdrawn and harvest<2.4:
		var cycle := fmod(harvest,0.8)/0.8
		boss = ANCESTOR.lerp(CLAN[mini(2,int(harvest/0.8))],0.82*sin(PI*cycle))
	s.actor(boss,boss.direction_to(s.foot),boss.distance_to(ANCESTOR),Color("ef8968"),136)
	s.caption(boss-Vector2(0,152),"古月一代",18)
	person(s,CRANE,"天鹤上人")
	s.actor(BAI,Vector2.RIGHT,0,ICE,129)
	for i in range(3):
		var p: Vector2 = CLAN[i]
		if harvest<0.8*i+0.45:
			s.actor(p,p.direction_to(ANCESTOR),0,Color("beb999"),104)
		if free<1:
			var chain := ANCESTOR-Vector2(0,45+18*i)
			s.draw_line(chain-Vector2(26,9),chain+Vector2(26,9),Color("29292a").lerp(BLOOD,free),8)
			s.draw_line(chain,chain+Vector2(0,free*64),Color(BLOOD,free),4)
	if phase==0:
		_trigger(s,rise)
	if phase==1:
		_cranes(s)
	if phase==2:
		for j in range(15):
			var start := Vector2(613+14*cos(j),419+11*sin(j*4))
			var u := clampf((elapsed-j*0.06)/1.1,0,1)
			s.draw_circle(start.lerp(ANCESTOR-Vector2(0,99),u),6*(1-u),Color("c9f4cb"))
	if phase<3:
		skull(s,Vector2(508,287),0.0)
		for side in [-1,1]:
			s.draw_circle(Vector2(390,453)+Vector2.from_angle(s.clock*3)*13*side,12,Color.WHITE if side>0 else Color.BLACK)
	else:
		_feed(s)
	veil(s,rise,1.0 if phase==1 else 0.0)
	if phase>0 and not (phase==3 and withdrawn):
		ring(s,goal(s))
	hero(s)

func _trigger(s: Variant, rise: float) -> void:
	var source := ANCESTOR-Vector2(0,111)
	s.draw_rect(Rect2(source-Vector2(7,8),Vector2(14,31)),s.GOLD)
	var orb := source.lerp(DROP,smoothstep(0,1,elapsed))
	s.draw_circle(orb,26*(1-rise),Color("ffce5d"))
	s.draw_circle(orb,16*(1-rise),BLOOD)
	for target: Vector2 in [s.foot,ANCESTOR,BAI]:
		var start := CRANE-Vector2(0,105)
		s.draw_line(start,start.lerp(target-Vector2(0,65),1-rise),Color("f7f9ea"),3,true)
	for i in range(3):
		var u := clampf((elapsed-1.05-i*0.17)/0.32,0,1)
		var from: Vector2 = CLAN[i]-Vector2(0,65)
		if u>0 and u<1:
			s.draw_line(from.lerp(DROP,maxf(0,u-0.4)),from.lerp(DROP,u),ICE,6,true)

func _cranes(s: Variant) -> void:
	for i in range(8):
		var t := clampf((elapsed-i*0.09)/0.88,0,1)
		var hit := CENTER+Vector2.from_angle(-0.68+0.17*i)*RADII
		var wing := CRANE.lerp(hit,t)-Vector2(0,86*sin(PI*t))
		if t<1:
			for side in [-1,1]:
				s.draw_line(wing,wing+Vector2(14,side*(19+10*sin(elapsed*24+i))),Color.WHITE,4,true)
			s.draw_line(wing,wing-Vector2(13,0),s.GOLD,3)
		else:
			s.draw_arc(hit,21+9*sin(elapsed*16+i),0,TAU,28,Color("ffb89d99"),3)

func _feed(s: Variant) -> void:
	var head := ANCESTOR-Vector2(0,192)
	var pos := Vector2(508,287).lerp(head,smoothstep(0,0.55,harvest))
	for i in range(3):
		var u := clampf((harvest-i*0.8-0.4)/0.76,0,1)
		if u>0 and u<1:
			var victim: Vector2 = CLAN[i]-Vector2(0,64)
			for k in range(9):
				var t := maxf(0,u-k*0.04)
				s.draw_circle(victim.lerp(head,t)-Vector2(0,94*sin(PI*t)),6-k*0.5,BLOOD)
	skull(s,pos,minf(1,harvest/2.6))
	if harvest>=2.6:
		for i in range(17):
			var v := fmod(i/17.0+s.clock,1)
			s.draw_circle(head+Vector2(14*sin(i+v*6),24+v*102),4,BLOOD)
