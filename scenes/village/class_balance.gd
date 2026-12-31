extends "res://scenes/village/lesson_base.gd"
## 第49章 · 家老布局
var bouts: int = 0
var beat: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(187,516)

func goal(_s: Variant) -> Vector2:
	return Vector2(492,472) if phase==0 else Vector2(962,295)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "在场边观察三轮对练，再到家老席旁听 · %d / 3" % bouts

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==0 and near(s):
		beat += dt
		if beat>=0.85:
			beat = 0
			bouts += 1
			if bouts==3:
				phase = 1

func use(s: Variant) -> void:
	if phase==1 and near(s):
		s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("6e7058"))
	house(s,997,215)
	for sign_x in [-1,1]:
		s.actor(Vector2(498+sign_x*(134-85*sin(beat*3.65)),351),Vector2(-sign_x,0),beat*178)
	person(s,Vector2(1056,298),"家老")
	ring(s,goal(s))
	hero(s)
