extends "res://scenes/village/lesson_base.gd"
## 第35章 · 月刃追袭
var runner := Vector2(516,398)
var blade := Vector2.ZERO
var flying: bool = false
var flash: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(165,494)

func goal(_s: Variant) -> Vector2:
	return runner-Vector2(155,0)

func hint(_s: Variant) -> String:
	return ["对齐高碗，靠近后按 E 催动月刃","追上高碗，沿同一条横线再次按 E","侍卫赶到，按 E 收手"][phase]

func use(s: Variant) -> void:
	if phase==2:
		s.complete()
	elif not flying and s.foot.distance_to(runner)<300 and s.foot.x<runner.x:
		flying = true
		blade = s.foot

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	flash = maxf(0,flash-dt)
	if phase==1:
		runner.x += 117*dt
		if runner.x>=1140:
			enter(s)
			runner = Vector2(516,398)
			phase = 0
			flying = false
	if flying:
		blade.x += 650*dt
		if blade.x>=runner.x:
			flying = false
			if absf(blade.y-runner.y)<43:
				phase += 1
				flash = 0.35

func paint(s: Variant) -> void:
	floor_tiles(s,Color("536267"))
	for x in [225,625,1025]:
		s.prop(0,Vector2(x,246),322,true)
	if phase<2:
		s.actor(runner,Vector2.RIGHT,s.clock*117 if phase==1 else 0,Color("d2b28e"),156)
	else:
		for x in [825,973]:
			s.actor(Vector2(x,351),Vector2.LEFT,0,Color("91c1bd"))
		s.caption(Vector2(903,206),"学堂侍卫")
		s.draw_line(runner-Vector2(56,0),runner+Vector2(56,0),Color("443535"),31)
	hero(s)
	if flying:
		s.draw_arc(blade-Vector2(0,71),46,-1.42,1.42,36,Color("95ebff"),10)
	if flash>0:
		s.draw_circle(runner-Vector2(0,71),47,Color(0.6,0.9,1.0,flash*2))
