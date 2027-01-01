extends "res://scenes/village/lesson_base.gd"
## 血泉冲刷石窍，冰潮淹没寨门。
# 原著明确首两次为五成三、六成三，后续按收益递减插值到九成。
const WASH := [43,53,63,71,77,82,85,87,89,90]
const PULSE := 0.55
var washes := 0
var steady := 0.0
var aptitude: float = 43
var front: float = 0
var shelter: float = 0
var retries: int = 0
const PURSUIT := 3.6
const ICE_CORE := Vector2(385,383)
const SAFE := Vector2(313,390)
const BAI_START := Vector2(1022,315)
var pursuit := 0.0

func enter(s: Variant) -> void:
	s.foot = Vector2(179,523)

func goal(_s: Variant) -> Vector2:
	return [Vector2(342,356),Vector2(642,419),Vector2(916,316),Vector2(690,527),SAFE][phase]

func hint(_s: Variant) -> String:
	if phase==2 and pursuit<PURSUIT:
		if pursuit<1.4:
			return "古月一代败走，天鹤上人追出山外"
		if pursuit<2.5:
			return "血幕天华尚未散尽，退路被封"
		return "天鹤折返 · 古月一代已死"
	if shelter>0:
		return "北冥冰魄体爆发 · 冰川封山"
	return ["按 E 引血泉入窍","在泉心站稳洗窍 · 离开只中断本次冲刷","一转初阶 · 甲等九成，按 E 与白凝冰约定护身","避开右侧冰锋，沿南坡疾行","赶到白凝冰身旁，按 E 借冰潮掩护"][phase]

func use(s: Variant) -> void:
	if goal(s).distance_to(s.foot)>58:
		return
	if phase==0 or (phase==2 and pursuit>=PURSUIT):
		phase += 1
	elif phase==4 and shelter==0:
		shelter = 1.3
		s.aim = Vector2.INF

func step(s: Variant, shift: Vector2, dt: float) -> void:
	if shelter>0:
		front = minf(1280,front+dt*1050)
		s.foot = s.foot.move_toward(SAFE,dt*120)
		shelter -= dt
		if shelter<=0:
			s.complete()
		return
	move(s,shift)
	if phase==2:
		pursuit = minf(PURSUIT,pursuit+dt)
	elif phase==1:
		if goal(s).distance_to(s.foot)>=58 or not shift.is_zero_approx():
			steady = 0.0
			return
		steady += dt
		if steady>=PULSE:
			steady -= PULSE
			washes += 1
			aptitude = WASH[washes]
			if washes==WASH.size()-1:
				phase = 2
	elif phase>=3:
		front += dt*146
		if s.foot.x>1280-front:
			retries += 1
			s.foot = Vector2(916,316)
			front = 0
			phase = 2
			s.aim = Vector2.INF
		elif phase==3 and goal(s).distance_to(s.foot)<57:
			phase = 4

func paint(s: Variant) -> void:
	floor_tiles(s,Color("59343b"))
	for i in range(3):
		house(s,211+i*399,234)
	if phase<3:
		var veil := 1.0-smoothstep(2.7,PURSUIT,pursuit)
		s.draw_arc(Vector2(639,418),492,0,TAU*veil,112,Color(1,0.33,0.36,veil*0.6),6,true)
		if phase==2:
			_chase(s)
	if phase==1:
		var head := Vector2(642,226)
		s.draw_circle(head,29,Color("efcda5"))
		for side in [-1,1]:
			s.draw_circle(head+Vector2(side*11,0),7,Color("561324"))
		s.draw_rect(Rect2(head+Vector2(-14,17),Vector2(28,18)),Color("dbb892"))
		var flow := steady/PULSE
		for k in range(13):
			var u := fmod(flow+float(k)/13.0,1.0)
			var point := head.lerp(Vector2(642,397),u)
			point.x += sin(u*PI)*sin(k*8.4+s.clock)*33
			s.draw_line(point,point+Vector2(0,14),Color("ee4a50"),4,true)
		s.draw_arc(goal(s),51,-PI/2,-PI/2+TAU*flow,48,s.GOLD,5,true)
		s.caption(Vector2(640,171),"血泉洗窍  %d / %d" % [washes,WASH.size()-1],19)
	if phase<2:
		for i in range(16):
			var a: float = i*0.39+s.clock*3
			s.draw_arc(Vector2(642,418),60+i*9,a,a+1.9,24,Color("fe596773"),7)
	var grade := "甲" if aptitude>=80 else ("乙" if aptitude>=60 else "丙")
	s.caption(Vector2(638,127),"%s等 %.0f%% · %s" % [grade,aptitude,"石窍" if aptitude<90 else "光膜 · 一转初阶"])
	if phase<=2:
		person(s,BAI_START,"白凝冰")
	else:
		for i in range(26):
			var p := Vector2(1280-front+21*sin(i),129+i*21)
			s.draw_line(p,Vector2(1320,p.y),Color("a3dcf4db"),24)
			s.draw_line(p+Vector2(14,11),p-Vector2(32,19),Color("edffff"),6)
		var ice := BAI_START.lerp(ICE_CORE,smoothstep(0,180,front))
		s.actor(ice,Vector2.LEFT,front if front<180 else 0.0,Color("a1d7ff"),128)
		var elder := Vector2(1144,234).lerp(Vector2(869,365),smoothstep(0,145,front))
		s.actor(elder,Vector2.LEFT,0,Color("e1faff"),131)
		if front>360:
			s.draw_circle(elder-Vector2(0,64),83,Color("84dbfc77"))
		s.caption(ice-Vector2(0,153),"白凝冰",18)
		if retries>0:
			s.caption(Vector2(631,180),"沿南侧绕向冰心")
	if shelter<=0:
		ring(s,goal(s))
	hero(s)
	if shelter>0:
		s.draw_circle(s.foot-Vector2(0,55),97,Color("dbf8ff9b"))
		s.draw_arc(s.foot-Vector2(0,55),97,0,TAU,64,Color.WHITE,5)


func _chase(s: Variant) -> void:
	var launch := Vector2(920,227)
	var sky := Vector2(1350,92)
	if pursuit<1.4:
		var foe := launch.lerp(sky,smoothstep(0,1.2,pursuit))
		for side in [-1,1]:
			var root := foe-Vector2(0,74)
			var tip := root+Vector2(side*79,31*sin(pursuit*19)-27)
			s.draw_colored_polygon(PackedVector2Array([root,tip,root+Vector2(side*49,38)]),Color("9d304a"))
		s.actor(foe,Vector2.RIGHT,0,Color("d88076"),115)
		var light := Vector2(612,225).lerp(sky,smoothstep(0.26,1.4,pursuit))
		s.draw_line(light-Vector2(148,-26),light,Color("fff5cda9"),9,true)
		s.draw_circle(light,15,Color.WHITE)
	elif pursuit>=2.5:
		var back := sky.lerp(Vector2(1144,234),smoothstep(2.5,3.35,pursuit))
		s.actor(back,Vector2.LEFT,0,Color("e1faff"),131)
		s.caption(back-Vector2(0,139),"天鹤上人",18)
