extends "res://scenes/village/lesson_base.gd"
## 第54章 · 拦下班头
var mo: float = 212

func enter(s: Variant) -> void:
	s.foot = Vector2(730,518)

func goal(_s: Variant) -> Vector2:
	return Vector2(756,364) if phase==0 else Vector2(582,363)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["站在路口，漠北靠近时按 E 拦路","向西绕步，等他退回时按 E 出拳"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==0:
		mo += 164*dt
		if mo>1070:
			mo = 212
	else:
		mo = maxf(673,mo-97*dt)

func use(s: Variant) -> void:
	if near(s):
		if phase==0 and absf(mo-731)<67:
			phase = 1
			mo = 741
		elif phase==1 and mo<686:
			s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("9f624a"))
	s.draw_circle(Vector2(1008,169),80,Color("ff9951"))
	tree(s,246,315)
	person(s,Vector2(mo,370),"班头 · 漠北")
	if phase==1:
		s.draw_arc(Vector2(676,320),42,1.7,4.5,26,s.GOLD,6)
	ring(s,goal(s))
	hero(s)
