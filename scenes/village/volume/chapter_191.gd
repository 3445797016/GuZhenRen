extends "res://scenes/village/mist_field.gd"
## 鹤灾
const BO := Vector2(821,449)
const RALLY := Vector2(584,391)
const ROAD := Vector2(206,523)
const KING := Vector2(1010,267)
const CHIEFS := [Vector2(757,431),Vector2(860,389),Vector2(657,458)]

var beats := [["援",BO],["聚",RALLY],["退",ROAD]]

func enter(s: Variant) -> void:
	s.foot = EXIT

func goal(_s: Variant) -> Vector2:
	return [BO,RALLY,ROAD,Vector2(637,549)][phase]

func hint(_s: Variant) -> String:
	match phase:
		0: return "万鹤收翼俯冲 · 循月刃靠近古月博，按 E 求援"
		1:
			if elapsed<1.45: return "迷津雾散 · 中洲铁喙飞鹤截路，古月博负伤护送"
			return "赶到人群中央按 E · 告知一代复苏，召集三族突围"
		2:
			if elapsed<1.9: return "三道白圈锁住族长 · 趁三人断后，沿西路撤回山寨"
			return "族人护送，三位族长接连战死 · 到西侧按 E 入寨"
		_:
			if elapsed<1.5: return "药姬接应残部 · 白眉老者骑鹤临寨，逼师兄现身"
			return "血泉托起朱棺 · 到广场南侧按 E 看清血鬼尸"

func use(s: Variant) -> void:
	if elapsed<[1.25,1.45,3.2,3.1][phase] or s.foot.distance_to(goal(s))>54:
		return
	if phase==3:
		s.complete()
		return
	advance()
	if phase==3:
		s.foot = Vector2(278,525)
		s.aim = Vector2.INF

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	move(s,shift*(1.23 if phase==2 else 1.0))

func paint(s: Variant) -> void:
	if phase==3:
		yard(s)
		_coffin(s)
	else:
		surface(s,Color("506679"),"雪")
		_rescue(s)
	for i in range(32):
		var u := fmod(s.clock*0.57+i*0.37,1)
		var p := Vector2(139+i*83%1102-182*u,108+u*u*405)
		if phase>=2:
			p.y = 87+u*82
		_crane(s,p,0.47+0.36*u,i)
	if phase>=1:
		_crane(s,KING,1.85,0)
		s.actor(KING-Vector2(0,8),Vector2.LEFT,0,Color("ffeedc"),112)
		s.caption(KING-Vector2(0,133),"白眉老者",18)
	hero(s)
	if phase<2:
		mist(s,s.foot-Vector2(0,61),1.0 if phase==0 else 1-smoothstep(0,1.45,elapsed))
		pulse(s,goal(s))
	else:
		ring(s,goal(s))

func _crane(s: Variant, p: Vector2, k: float, i: int) -> void:
	var flap := 34*sin(s.clock*9+i)
	for side in [-1,1]:
		var elbow := p+Vector2(20*side,flap)*k
		var tip := elbow+Vector2(36*side,flap*0.44-9)*k
		s.draw_polyline(PackedVector2Array([p,elbow,tip]),Color("fff9ef"),8*k,true)
		s.draw_line(tip,tip+Vector2(side*15,6)*k,Color("273143"),5*k,true)
	var head := p+Vector2(-18,13)*k
	s.draw_line(p,head,Color.WHITE,6*k,true)
	s.draw_circle(head,4*k,BLOOD)
	s.draw_line(head,head+Vector2(-15,9)*k,Color("302534"),3*k,true)

func _rescue(s: Variant) -> void:
	if phase<2:
		var bo := BO.lerp(RALLY+Vector2(82,-12),smoothstep(0,1.5,elapsed) if phase==1 else 0.0)
		s.actor(bo,Vector2.LEFT,s.clock*55,Color("f2bcb3"),128)
		s.caption(bo-Vector2(0,146),"古月博",18)
		var cut := fmod(s.clock*1.6,1)
		s.draw_arc(bo.lerp(s.foot,cut)-Vector2(0,80),46,-1.4,1.4,25,ICE,6,true)
		for i in range(6):
			var pos := Vector2(229+i*115,357+94*sin(i))
			if phase==1:
				pos = pos.lerp(RALLY+Vector2.from_angle(i*TAU/6)*108,smoothstep(0,1.75,elapsed))
			s.actor(pos,pos.direction_to(RALLY),s.clock*43,Color("b7c6d3"),94)
		return
	for i in range(3):
		var p: Vector2 = CHIEFS[i]
		var age := elapsed-i*0.47
		if age>2.2:
			continue
		var hit := smoothstep(0,0.68,age)
		var fall := smoothstep(1.66,2.2,age)
		s.actor(p,Vector2.RIGHT,0,Color(1,0.8,0.7,1-fall),122-73*fall)
		s.caption(p-Vector2(0,135),["熊家族长","白家族长","古月博"][i],16)
		s.draw_arc(KING.lerp(p-Vector2(0,54),hit),54-17*hit,0,TAU,48,Color.WHITE,4,true)
		if age>0.7:
			s.draw_line(p-Vector2(0,64),KING-Vector2(0,44),Color(ICE,0.45),3,true)
	for side in [-1,1]:
		s.actor(s.foot+Vector2(69,side*55),Vector2.LEFT,s.walk,Color("a7dbcd"),102)
	s.draw_arc(s.foot,54,s.clock*5,s.clock*5+4,38,Color("80ffcf"),3,true)

func _coffin(s: Variant) -> void:
	person(s,Vector2(325,386),"古月药姬")
	var u := smoothstep(1.1,2.4,elapsed)
	if u<=0:
		return
	var ground := Vector2(510,461)
	var top := ground-Vector2(0,113*u)
	for i in range(27):
		var jet := ground+Vector2(58*sin(i),-u*(121+61*sin(i+s.clock*7)))
		s.draw_line(ground,jet,BLOOD,5,true)
	s.draw_rect(Rect2(top-Vector2(53,131*u),Vector2(106,167*u)),Color("831f28"))
	s.draw_rect(Rect2(top-Vector2(49,126*u),Vector2(98,157*u)),s.GOLD,false,3)
	if u>0.6:
		s.actor(top,Vector2.RIGHT,0,Color("ff9992"),136)
		s.draw_line(top-Vector2(56,119),top+Vector2(-55-118*smoothstep(2,2.8,elapsed),20),Color("b44435"),14)
