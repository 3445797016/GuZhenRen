extends "res://scenes/village/blood_cave.gd"
## 春秋不出
const CAVE := Vector2(592,403)
const TURN := Vector2(784,506)
const GIANT := Vector2(273,375)
var beats := [["伏",CAVE],["退",TURN],["逃",DEN]]

func enter(s: Variant) -> void:
	s.foot = CAVE

func goal(s: Variant) -> Vector2:
	return [TURN,DEN,s.foot,s.foot,s.foot][phase]

func hint(_s: Variant) -> String:
	match phase:
		0: return "一代声称派蝠护送 · 撤至弯道，按 E 避开第二拨追兵"
		1:
			if elapsed<1.55: return "铁血冷催天地宏音 · 第二拨尽灭，第一拨短暂失序"
			return "雷翼助跑 · 赶到洞深处按 E 试放春秋蝉震慑血蝠"
		2: return "春秋蝉纹丝不动 · 按 E 再催本命蛊"
		3: return "山外三族预选开场 · 古月博在人群中找不到方源"
		_: return "本命蝉已定居空窍，无法外放 · 按 E 另寻生路"

func use(s: Variant) -> void:
	if phase==3 or s.foot.distance_to(goal(s))>45 or elapsed<[1.2,2.4,1.6,0,1.4][phase]:
		return
	if phase==4:
		s.complete()
	else:
		advance()
		s.aim = Vector2.INF

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase<2:
		move(s,shift)
		s.foot.x = clampf(s.foot.x,CAVE.x,TURN.x if phase==0 else DEN.x)
	elif phase==3 and elapsed>=2.45:
		advance()

func paint(s: Variant) -> void:
	if phase==3:
		surface(s,Color("897153"),"院")
		s.caption(Vector2(640,111),"日落前集齐三十块铭牌，方可晋级",20)
		for j in range(3):
			var p := Vector2(326+j*310,264)
			person(s,p,["熊家族长","古月博","白家族长"][j])
			for i in range(12 if j==0 else 8):
				var q := p+Vector2(i%4*55-82,154+floori(i/4.0)*67)
				q.x += (j-1)*smoothstep(1,2.45,elapsed)*92
				s.actor(q,Vector2.DOWN,elapsed*42,[Color("c59061"),Color("b6c8a6"),ICE][j],92)
		return
	surface(s,Color("61273a"),"洞")
	if phase>=2:
		aperture(s,0)
		s.draw_arc(CORE,156+18*sin(elapsed*6),0,TAU,64,Color("f1dc8577"),3,true)
		return
	for i in range(8):
		s.draw_arc(GIANT,132+i*23,0,TAU,64,Color("ae243e77"),21)
	s.actor(GIANT+Vector2(0,78),Vector2.RIGHT,0,Color("9e897b"),285)
	s.caption(GIANT-Vector2(0,220),"铁血冷 · 山丘巨傀",19)
	s.actor(Vector2(498,318),Vector2.LEFT,0,BLOOD,137)
	s.caption(Vector2(498,165),"古月一代",18)
	var t := elapsed if phase==1 else 0.0
	if phase==1:
		for i in range(4):
			var u := clampf((t-i*0.18)/1.35,0,1)
			s.draw_arc(GIANT,44+914*u,0,TAU,96,Color(ICE,1-u),7,true)
		var back: Vector2 = s.foot-Vector2(0,68)
		s.draw_arc(back,68,0,TAU,48,Color(ICE,0.65+0.32*sin(t*27)),4,true)
		for side in [-1,1]:
			s.draw_line(back,back+Vector2(58*side,-44+24*sin(t*22)),ICE,5,true)
	for i in range(36):
		var second := i>=18
		if second and t>0.56:
			continue
		var d := Vector2.from_angle(i*2.4+s.clock*3)
		var chase: Vector2 = s.foot-Vector2(110,74)
		var start := GIANT if second else Vector2(493,275)
		var u := smoothstep(0.55 if second else 0,1.4,elapsed) if phase==0 else 1.0
		var p := start.lerp(chase,u)+d*(34+i%9*5)
		if phase==1:
			p = (TURN-Vector2(115,77)+d*97).lerp(p,smoothstep(1.3,2.7,t))
			if second: p.y += t*t*501
		bat(s,p,0.76,i)
	hero(s)
	ring(s,goal(s))
