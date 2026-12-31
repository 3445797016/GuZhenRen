extends "res://scenes/village/lesson_base.gd"
## 第53章 · 辞让班头
var mo: float = 1032

func enter(s: Variant) -> void:
	s.foot = Vector2(311,471)

func goal(_s: Variant) -> Vector2:
	return Vector2(639,321) if phase==0 else Vector2(243,553)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["走到班头席前，按 E 辞任","向西南退席，让漠北上前"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1:
		mo = maxf(639,mo-219*dt)
		if mo==639 and near(s):
			s.complete()

func use(s: Variant) -> void:
	if phase==0 and near(s):
		phase = 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("765c42"))
	s.draw_rect(Rect2(563,214,149,91),Color("855227"))
	s.caption(Vector2(638,192),"班头 · 十块元石")
	person(s,Vector2(mo,322),"漠北")
	person(s,Vector2(971,495),"方正")
	person(s,Vector2(799,514),"赤城")
	ring(s,goal(s))
	hero(s)
