extends RefCounted
## 庭院。方正从兄长身后走出，玩家需要停下给他让路，再并肩赴典。
const FORK = Vector2(585,458)
const ARCH = Vector2(986,267)
var brother: Vector2 = Vector2(128,565)
var stride: float = 0
var phase: int = 0
var wait: float = 0


func enter(s: Variant) -> void:
	s.foot = Vector2(243,553)


func goal(_s: Variant) -> Vector2:
	match phase:
		0: return FORK
		1: return FORK+Vector2(0,94)
		_: return ARCH


func hint(s: Variant) -> String:
	return s.words.walk[phase]


func use(s: Variant) -> void:
	if phase==3 and ARCH.distance_to(s.foot)<75:
		s.complete()


func step(s: Variant, shift: Vector2, dt: float) -> void:
	var p: Vector2 = s.foot
	p = (p+shift).clamp(Vector2(126,226),Vector2(1092,586))
	if phase<2:
		p.x = minf(p.x,656)
		p.y = maxf(p.y,403)
	elif p.x<734:
		p.y = maxf(p.y,403)
	s.foot = p
	if phase==0 and p.distance_to(FORK)<61:
		phase = 1
	var dest: Vector2 = p-Vector2(90,0)
	if phase==1:
		dest = FORK+Vector2(77,0) if p.y>510 else FORK-Vector2(75,0)
	elif phase>=2:
		dest = ARCH+Vector2(77,15) if brother.x>=745 else Vector2(749,458)
	var old: Vector2 = brother
	brother = brother.move_toward(dest,s.rules.brother*dt)
	stride = stride+old.distance_to(brother) if old!=brother else 0
	if phase==1 and p.y>510 and brother.x>650:
		wait += dt
		if wait>0.45:
			phase = 2
	if phase==2 and brother.distance_to(ARCH)<82 and p.distance_to(ARCH)<75:
		phase = 3


func paint(s: Variant) -> void:
	s.draw_rect(Rect2(0,0,1280,720),Color("223d32"))
	for y: int in range(9):
		for x: int in range(18):
			if y<5 and x<10:
				continue
			s.draw_rect(Rect2(x*79-40*(y%2),159+y*49,77,47),Color("677368").darkened(0.03*((x*7+y*3)%5)))
	s.prop(1,Vector2(401,382),428,true)
	s.prop(0,Vector2(975,245),360,true)
	s.prop(1,Vector2(29,428),316)
	s.prop(0,Vector2(713,375),268)
	for i: int in range(5):
		s.prop(12+i%4,Vector2(164+i*102,391+8*sin(i)),112)
	s.draw_arc(goal(s),23,0,TAU,48,Color("f4de97"),2)
	if phase==1:
		s.draw_line(FORK-Vector2(92,0),FORK+Vector2(87,0),Color("eedca980"),6)
	if brother.y>s.foot.y:
		s.actor(s.foot,s.face,s.walk)
	s.actor(brother,Vector2.RIGHT if phase<2 else Vector2.UP,stride,Color("a5c6ef"),113)
	if brother.y<=s.foot.y:
		s.actor(s.foot,s.face,s.walk)
	s.caption(brother+Vector2.UP*124,s.words.brother,17)
	s.prop(0,Vector2(65,840),331)
	s.prop(1,Vector2(1241,810),338)
	for i: int in range(38):
		var petal: Vector2 = Vector2(fmod(i*229+37*s.clock,1280),fmod(i*71+29*s.clock,735))
		s.draw_line(petal,petal+Vector2(4,2),Color("eca9b9bc"),2)
