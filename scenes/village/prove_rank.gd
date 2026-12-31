extends "res://scenes/village/lesson_base.gd"
## 第52章 · 当堂验窍
var proof: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(178,561)

func goal(_s: Variant) -> Vector2:
	return Vector2(693,327)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "走到家老面前按 E 展示空窍，停步至水膜显现"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1:
		if near(s) and shift.is_zero_approx():
			proof += dt
		else:
			proof = 0
		if proof>2.3:
			s.complete()

func use(s: Variant) -> void:
	if near(s):
		phase = 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("845e48"))
	person(s,Vector2(835,308),"学堂家老")
	for x in range(289,1088,128):
		s.actor(Vector2(x,551),Vector2.UP,0,Color("acbec9"),100)
	s.draw_arc(Vector2(693,273),70,0,proof*2.73,64,Color("8cf2ec"),5)
	ring(s,goal(s))
	hero(s)
