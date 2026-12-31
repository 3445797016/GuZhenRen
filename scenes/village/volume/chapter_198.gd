extends "res://scenes/village/lesson_base.gd"
## 血泉冲刷石窍，冰潮淹没寨门。
var aptitude: float = 43
var front: float = 0
var shelter: float = 0
var retries: int = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(179,523)

func goal(_s: Variant) -> Vector2:
	return [Vector2(342,356),Vector2(642,419),Vector2(916,316),Vector2(690,527),Vector2(426,368)][phase]

func hint(_s: Variant) -> String:
	return ["按 E 引血泉入窍","站稳不动，让血泉洗去石窍","一转初阶 · 甲等九成，按 E 与白凝冰约定护身","避开右侧冰锋，沿南坡疾行","赶到冰心，按 E 凝成护层"][phase]

func use(s: Variant) -> void:
	if goal(s).distance_to(s.foot)>58:
		return
	if phase==0 or phase==2:
		phase += 1
	elif phase==4 and shelter==0:
		shelter = 1.3

func step(s: Variant, shift: Vector2, dt: float) -> void:
	if shelter>0:
		front += dt*720
		shelter -= dt
		if shelter<=0:
			s.complete()
		return
	move(s,shift)
	if phase==1 and goal(s).distance_to(s.foot)<58 and shift.is_zero_approx():
		aptitude = minf(90,aptitude+21*dt)
		if aptitude>=90:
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
	if phase<2:
		for i in range(16):
			var a: float = i*0.39+s.clock*3
			s.draw_arc(Vector2(642,418),60+i*9,a,a+1.9,24,Color("fe596773"),7)
	s.caption(Vector2(638,127),"资质 %.0f%% · %s" % [aptitude,"石窍" if aptitude<90 else "光膜 · 一转初阶"])
	if phase<=2:
		person(s,Vector2(1022,315),"白凝冰")
	else:
		for i in range(26):
			var p := Vector2(1280-front+21*sin(i),129+i*21)
			s.draw_line(p,Vector2(1320,p.y),Color("a3dcf4db"),24)
			s.draw_line(p+Vector2(14,11),p-Vector2(32,19),Color("edffff"),6)
		if retries>0:
			s.caption(Vector2(631,180),"沿南侧绕向冰心")
	ring(s,goal(s))
	hero(s)
	if shelter>0:
		s.draw_circle(s.foot-Vector2(0,55),97,Color("dbf8ff9b"))
		s.draw_arc(s.foot-Vector2(0,55),97,0,TAU,64,Color.WHITE,5)
