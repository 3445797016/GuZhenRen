extends "res://scenes/village/lesson_base.gd"
## 第45章 · 两千元石
var offer: int = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(311,409)

func goal(_s: Variant) -> Vector2:
	return Vector2(773,369) if phase==0 else Vector2(245,493)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["靠近贾金生，透露影壁的消息","转身离摊，不接受低价，等对方答应两千再带路"][phase]

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)
	if phase==1 and s.foot.x<550:
		offer = mini(2000,offer+25)

func use(s: Variant) -> void:
	if near(s):
		if phase==0:
			phase = 1
		elif offer==2000:
			s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("634b43"))
	house(s,904,292)
	person(s,Vector2(866,364),"贾金生")
	s.caption(Vector2(590,238),"出价 · %d 元石" % offer)
	ring(s,goal(s))
	hero(s)
