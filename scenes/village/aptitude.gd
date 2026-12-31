extends RefCounted
## 岸边观典。离开水道让弟弟入场，记录他的步数与兄长的差距。
const BANK = Vector2(390,540)
const BACK = Vector2(1100,552)
var steps: float = 0
var called: bool = false


func enter(s: Variant) -> void:
	s.foot = Vector2(718,403)


func goal(_s: Variant) -> Vector2:
	return BACK if steps>=43 else BANK


func use(s: Variant) -> void:
	if steps>=43 and BACK.distance_to(s.foot)<70:
		s.complete()
	elif BANK.distance_to(s.foot)<70:
		called = true


func hint(s: Variant) -> String:
	if steps>=43:
		return s.words.result[2]
	return s.words.result[1] % floori(steps) if called else s.words.result[0]


func step(s: Variant, shift: Vector2, dt: float) -> void:
	var p: Vector2 = s.foot
	s.foot = (p+shift).clamp(Vector2(210,459 if called else 382),Vector2(1155,605))
	if called:
		steps = minf(43,steps+dt*s.rules.ceremony)


func paint(s: Variant) -> void:
	s.paving(Rect2(0,0,1280,720),Color("387392"),3)
	s.draw_rect(Rect2(0,0,1280,720),Color("0d4a67a0"))
	for i in range(14):
		var p := Vector2(i*96,185+29*cos(i))
		s.prop(6,p,62+18*sin(i),false,Color("bafaff"))
	for i: int in range(12):
		s.prop(3,Vector2(i*128,222),175+28*cos(i),false,Color("67939b"))
	s.paving(Rect2(0,438,1280,282),Color("9bada0"))
	for x in [76,1187]:
		s.prop(6,Vector2(x,501),96)
	var rival: Vector2 = Vector2(178+20*steps,366)
	for i: int in range(44):
		s.draw_circle(Vector2(178+i*20,386),5 if i==27 else 3,Color("fcd791") if i<=steps else Color("649aa4"))
	s.draw_line(Vector2(718,282),Vector2(718,408),Color("fbcd8d"),2)
	s.caption(Vector2(718,270),s.words.mark)
	s.actor(rival,Vector2.RIGHT,steps*20,Color("acd4ed"),110)
	for i: int in range(5):
		var x: float = lerpf(262+i*94,680+i*81,clampf((steps-27)/16,0,1))
		s.prop(12+i%4,Vector2(x,467),98)
	s.actor(s.foot,s.face,s.walk)
	s.draw_arc(goal(s),31,0,TAU,48,Color("f9d188"),2)
	s.draw_circle(Vector2(105,466),67,Color("192e30"))
	for i: int in range(-60,61,2):
		var h: float = sqrt(3600.0-i*i)
		if h>6:
			s.draw_line(Vector2(105+i,472+sin(i*0.11+s.clock*2)),Vector2(105+i,466+h),Color("52c6a8"),2)
	s.caption(Vector2(105,465),"44%")
