extends "res://scenes/village/lesson_base.gd"
## 第50章 · 光膜化水
var ripple: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(641,407)

func goal(_s: Variant) -> Vector2:
	return [Vector2(417,407),Vector2(640,267),Vector2(863,407),Vector2(640,551)][mini(phase,3)]

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "沿元海四方按 E 引潮冲壁 · %d / 4" % phase

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	ripple = maxf(0,ripple-dt)
	if phase==4 and ripple<=0:
		s.complete()

func use(s: Variant) -> void:
	if near(s) and ripple<=0 and phase<4:
		phase += 1
		ripple = 0.85

func paint(s: Variant) -> void:
	floor_tiles(s,Color("13383c"))
	for i in range(21):
		s.draw_circle(Vector2(640,407),259-i*9,Color("14786924"))
	s.draw_arc(Vector2(640,407),230+sin(s.clock*6)*phase,0,TAU,90,Color("b4eced"),2+phase)
	s.draw_arc(Vector2(640,407),234-220*ripple,0,TAU,90,Color("d8fff5"),4)
	ring(s,goal(s))
	hero(s)
